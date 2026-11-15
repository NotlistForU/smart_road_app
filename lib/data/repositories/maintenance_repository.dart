import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:smart_road_app/data/database_app.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';
import 'package:smart_road_app/data/services/maintenance_api_service.dart';
import 'vehicle_repository.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';

class MaintenanceRepository with ChangeNotifier {
  final MaintenanceApiService apiService;
  final VehicleRepository vehicleRepository;
  final SharedPreferences sharedPreferences;
  final Set<int> _syncingIds = {};
  final Set<int> _syncingScheduleIds = {};

  MaintenanceRepository({
    required this.apiService,
    required this.vehicleRepository,
    required this.sharedPreferences,
  });

  bool get isUserLoggedIn {
    final token = sharedPreferences.getString('jwt_token');
    return token != null && token.isNotEmpty;
  }

  Future<List<MaintenanceRecordItemModel>> _findItemsByMaintenanceId(
    Database db,
    int maintenanceId,
  ) async {
    final itemMaps = await db.query(
      'maintenance_record_items',
      where: 'maintenance_id = ?',
      whereArgs: [maintenanceId],
      orderBy: 'id ASC',
    );
    return itemMaps.map((m) => MaintenanceRecordItemModel.fromMap(m)).toList();
  }

  Future<void> _replaceItems(
    DatabaseExecutor txn,
    int maintenanceId,
    List<MaintenanceRecordItemModel> items,
  ) async {
    await txn.delete(
      'maintenance_record_items',
      where: 'maintenance_id = ?',
      whereArgs: [maintenanceId],
    );
    for (final item in items) {
      await txn.insert('maintenance_record_items', item.toMap(maintenanceId));
    }
  }

  // Busca todas as manutenções de um veículo no SQLite local com seus itens
  Future<List<MaintenanceModel>> findAllByVehicleId(int vehicleId) async {
    final Database db = await DatabaseApp.instance.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'maintenances',
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'maintenance_date DESC, id DESC',
    );

    final List<MaintenanceModel> result = [];
    for (final map in maps) {
      final id = map['id'] as int;
      final items = await _findItemsByMaintenanceId(db, id);
      result.add(MaintenanceModel.fromMap(map, items: items));
    }
    return result;
  }

  Future<int> insert(MaintenanceModel maintenance) async {
    final Database db = await DatabaseApp.instance.database;

    final localId = await db.transaction((txn) async {
      final id = await txn.insert('maintenances', maintenance.toMap());
      await _replaceItems(txn, id, maintenance.items);
      return id;
    });

    // Se o KM da manutenção for maior que o KM atual do veículo, atualiza o veículo
    final vehicle = await vehicleRepository.findById(maintenance.vehicleId);
    if (vehicle != null && maintenance.maintenanceMileage > vehicle.mileage) {
      await vehicleRepository.update(
        vehicle.copyWith(mileage: maintenance.maintenanceMileage),
      );
    }

    // Tenta sincronizar com a nuvem se logado
    if (isUserLoggedIn && vehicle?.vehicleApiId != null) {
      _syncingIds.add(localId);
      apiService
          .createMaintenance(
            maintenanceRecord: maintenance,
            vehicleApiId: vehicle!.vehicleApiId!,
          )
          .then((apiMaintenance) async {
            await update(
              maintenance.copyWith(
                id: localId,
                maintenanceApiId: apiMaintenance.maintenanceApiId,
                items: apiMaintenance.items.isNotEmpty
                    ? apiMaintenance.items
                    : maintenance.items,
                synced: true,
              ),
            );

            final linkedSchedules = await db.query(
              'maintenance_schedules',
              where: 'maintenance_id = ?',
              whereArgs: [localId],
            );
            if (linkedSchedules.isNotEmpty &&
                apiMaintenance.maintenanceApiId != null) {
              for (final sMap in linkedSchedules) {
                final s = MaintenanceScheduleModel.fromMap(sMap);
                await updateSchedule(
                  s.copyWith(
                    maintenanceRecordApiId: apiMaintenance.maintenanceApiId,
                  ),
                );
              }
            }
            notifyListeners();
          })
          .catchError((e) {
            debugPrint('Manutenção salva offline (sincronizará depois): $e');
          })
          .whenComplete(() => _syncingIds.remove(localId));
    }

    return localId;
  }

  // Atualiza um registro localmente e seus itens
  Future<int> update(MaintenanceModel maintenance) async {
    if (maintenance.id == null) {
      throw ArgumentError('Não é possível atualizar manutenção sem ID');
    }
    final Database db = await DatabaseApp.instance.database;

    return await db.transaction((txn) async {
      final count = await txn.update(
        'maintenances',
        maintenance.toMap(),
        where: 'id = ?',
        whereArgs: [maintenance.id],
      );
      await _replaceItems(txn, maintenance.id!, maintenance.items);
      return count;
    });
  }

  // Exclui localmente (ON DELETE CASCADE apaga os itens) e notifica a API
  Future<int> delete(int id) async {
    final Database db = await DatabaseApp.instance.database;

    final maps = await db.query(
      'maintenances',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    final rows = await db.delete(
      'maintenances',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      final maintenance = MaintenanceModel.fromMap(maps.first);
      if (isUserLoggedIn && maintenance.maintenanceApiId != null) {
        apiService.deleteMaintenance(maintenance.maintenanceApiId!).catchError((
          e,
        ) {
          debugPrint('Erro ao deletar manutenção na API: $e');
        });
      }
    }

    return rows;
  }

  // Limpa manutenções sincronizadas ao deslogar
  Future<void> clearSyncedData() async {
    final db = await DatabaseApp.instance.database;
    await db.delete('maintenance_schedules', where: 'synced = 1');
    await db.delete('maintenances', where: 'synced = 1');
  }

  // Sincroniza manutenções de um veículo (Sobe locais pendentes e Baixa da nuvem)
  Future<void> syncMaintenancesForVehicle(VehicleModel vehicle) async {
    if (!isUserLoggedIn || vehicle.id == null || vehicle.vehicleApiId == null) {
      return;
    }

    final Database db = await DatabaseApp.instance.database;

    try {
      final unsyncedMaps = await db.query(
        'maintenances',
        where: 'vehicle_id = ? AND synced = 0',
        whereArgs: [vehicle.id],
      );

      for (final map in unsyncedMaps) {
        final localId = map['id'] as int?;
        if (localId == null || _syncingIds.contains(localId)) {
          continue;
        }
        final items = await _findItemsByMaintenanceId(db, localId);
        final localMaintenance = MaintenanceModel.fromMap(map, items: items);

        _syncingIds.add(localId);
        try {
          final apiMaintenance = await apiService.createMaintenance(
            maintenanceRecord: localMaintenance,
            vehicleApiId: vehicle.vehicleApiId!,
          );
          await update(
            localMaintenance.copyWith(
              maintenanceApiId: apiMaintenance.maintenanceApiId,
              items: apiMaintenance.items.isNotEmpty
                  ? apiMaintenance.items
                  : localMaintenance.items,
              synced: true,
            ),
          );
        } catch (e) {
          debugPrint('Falha ao subir manutenção #$localId: $e');
        } finally {
          _syncingIds.remove(localId);
        }
      }

      final remoteMaintenances = await apiService.getMaintenancesByVehicle(
        vehicleApiId: vehicle.vehicleApiId!,
        localVehicleId: vehicle.id!,
      );

      for (final remote in remoteMaintenances) {
        if (remote.maintenanceApiId == null) continue;

        final existing = await db.query(
          'maintenances',
          where: 'maintenance_api_id = ?',
          whereArgs: [remote.maintenanceApiId],
          limit: 1,
        );

        if (existing.isEmpty) {
          await db.transaction((txn) async {
            final newId = await txn.insert('maintenances', remote.toMap());
            await _replaceItems(txn, newId, remote.items);
          });
        }
      }

      await syncSchedulesForVehicle(vehicle);
      notifyListeners();
    } catch (e) {
      debugPrint('Erro durante syncMaintenancesForVehicle: $e');
    }
  }

  // --- AGENDAMENTOS DE MANUTENÇÃO (maintenance_schedules) ---

  Future<List<MaintenanceScheduleModel>> findSchedulesByVehicleId(
    int vehicleId,
  ) async {
    final Database db = await DatabaseApp.instance.database;
    final maps = await db.query(
      'maintenance_schedules',
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'scheduled_date ASC, scheduled_odometer ASC, id DESC',
    );
    return maps.map((m) => MaintenanceScheduleModel.fromMap(m)).toList();
  }

  Future<int> insertSchedule(MaintenanceScheduleModel schedule) async {
    final Database db = await DatabaseApp.instance.database;
    final localId = await db.insert('maintenance_schedules', schedule.toMap());
    notifyListeners();

    final vehicle = await vehicleRepository.findById(schedule.vehicleId);
    if (isUserLoggedIn && vehicle?.vehicleApiId != null) {
      _syncingScheduleIds.add(localId);
      apiService
          .createSchedule(
            schedule: schedule.copyWith(id: localId),
            vehicleApiId: vehicle!.vehicleApiId!,
          )
          .then((apiSchedule) async {
            await db.update(
              'maintenance_schedules',
              schedule
                  .copyWith(
                    id: localId,
                    scheduleApiId: apiSchedule.scheduleApiId,
                    synced: true,
                  )
                  .toMap(),
              where: 'id = ?',
              whereArgs: [localId],
            );
            notifyListeners();
          })
          .catchError((e) {
            debugPrint('Agendamento salvo offline (sincronizará depois): $e');
          })
          .whenComplete(() => _syncingScheduleIds.remove(localId));
    }

    return localId;
  }

  Future<int> updateSchedule(MaintenanceScheduleModel schedule) async {
    if (schedule.id == null) {
      throw ArgumentError('Não é possível atualizar agendamento sem ID');
    }
    final Database db = await DatabaseApp.instance.database;

    final unsyncedSchedule = schedule.copyWith(synced: false);
    final rows = await db.update(
      'maintenance_schedules',
      unsyncedSchedule.toMap(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );
    notifyListeners();

    final vehicle = await vehicleRepository.findById(schedule.vehicleId);
    if (isUserLoggedIn && vehicle?.vehicleApiId != null) {
      final localId = schedule.id!;
      _syncingScheduleIds.add(localId);
      final future = schedule.scheduleApiId != null
          ? apiService.updateSchedule(
              schedule: unsyncedSchedule,
              vehicleApiId: vehicle!.vehicleApiId!,
            )
          : apiService.createSchedule(
              schedule: unsyncedSchedule,
              vehicleApiId: vehicle!.vehicleApiId!,
            );

      future
          .then((apiSchedule) async {
            await db.update(
              'maintenance_schedules',
              unsyncedSchedule
                  .copyWith(
                    scheduleApiId: apiSchedule.scheduleApiId,
                    synced: true,
                  )
                  .toMap(),
              where: 'id = ?',
              whereArgs: [localId],
            );
            notifyListeners();
          })
          .catchError((e) {
            debugPrint('Atualização de agendamento salva offline: $e');
          })
          .whenComplete(() => _syncingScheduleIds.remove(localId));
    }

    return rows;
  }

  // Conclui um agendamento vinculando-o a uma manutenção recém-registrada
  Future<void> completeScheduleWithMaintenance({
    required MaintenanceScheduleModel schedule,
    required int localMaintenanceId,
  }) async {
    final Database db = await DatabaseApp.instance.database;
    int? maintenanceApiId;

    final maintMaps = await db.query(
      'maintenances',
      columns: ['maintenance_api_id'],
      where: 'id = ?',
      whereArgs: [localMaintenanceId],
      limit: 1,
    );
    if (maintMaps.isNotEmpty) {
      maintenanceApiId = maintMaps.first['maintenance_api_id'] as int?;
    }

    final completed = schedule.copyWith(
      maintenanceId: localMaintenanceId,
      maintenanceRecordApiId: maintenanceApiId,
      status: MaintenanceScheduleStatus.completed,
      synced: false,
    );

    await updateSchedule(completed);
  }

  Future<int> deleteSchedule(int id) async {
    final Database db = await DatabaseApp.instance.database;
    final maps = await db.query(
      'maintenance_schedules',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    final rows = await db.delete(
      'maintenance_schedules',
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();

    if (maps.isNotEmpty) {
      final schedule = MaintenanceScheduleModel.fromMap(maps.first);
      if (isUserLoggedIn && schedule.scheduleApiId != null) {
        apiService.deleteSchedule(schedule.scheduleApiId!).catchError((e) {
          debugPrint('Erro ao deletar agendamento na API: $e');
        });
      }
    }

    return rows;
  }

  Future<void> syncSchedulesForVehicle(VehicleModel vehicle) async {
    if (!isUserLoggedIn || vehicle.id == null || vehicle.vehicleApiId == null) {
      return;
    }

    final Database db = await DatabaseApp.instance.database;

    try {
      final unsyncedMaps = await db.query(
        'maintenance_schedules',
        where: 'vehicle_id = ? AND synced = 0',
        whereArgs: [vehicle.id],
      );

      for (final map in unsyncedMaps) {
        final localId = map['id'] as int?;
        if (localId == null || _syncingScheduleIds.contains(localId)) continue;

        var localSchedule = MaintenanceScheduleModel.fromMap(map);

        // Se está vinculado a uma manutenção local mas ainda não tinha o maintenance_record_api_id, busca atualizado
        if (localSchedule.maintenanceId != null &&
            localSchedule.maintenanceRecordApiId == null) {
          final mMaps = await db.query(
            'maintenances',
            columns: ['maintenance_api_id'],
            where: 'id = ?',
            whereArgs: [localSchedule.maintenanceId],
            limit: 1,
          );
          if (mMaps.isNotEmpty && mMaps.first['maintenance_api_id'] != null) {
            localSchedule = localSchedule.copyWith(
              maintenanceRecordApiId: mMaps.first['maintenance_api_id'] as int,
            );
          }
        }

        _syncingScheduleIds.add(localId);
        try {
          final apiSchedule = localSchedule.scheduleApiId == null
              ? await apiService.createSchedule(
                  schedule: localSchedule,
                  vehicleApiId: vehicle.vehicleApiId!,
                )
              : await apiService.updateSchedule(
                  schedule: localSchedule,
                  vehicleApiId: vehicle.vehicleApiId!,
                );

          await db.update(
            'maintenance_schedules',
            localSchedule
                .copyWith(
                  scheduleApiId: apiSchedule.scheduleApiId,
                  synced: true,
                )
                .toMap(),
            where: 'id = ?',
            whereArgs: [localId],
          );
        } catch (e) {
          debugPrint('Falha ao sincronizar agendamento #$localId: $e');
        } finally {
          _syncingScheduleIds.remove(localId);
        }
      }

      final remoteSchedules = await apiService.getSchedulesByVehicle(
        vehicleApiId: vehicle.vehicleApiId!,
        localVehicleId: vehicle.id!,
      );

      for (final remote in remoteSchedules) {
        if (remote.scheduleApiId == null) continue;

        int? localMaintenanceId;
        if (remote.maintenanceRecordApiId != null) {
          final mMaps = await db.query(
            'maintenances',
            columns: ['id'],
            where: 'maintenance_api_id = ?',
            whereArgs: [remote.maintenanceRecordApiId],
            limit: 1,
          );
          if (mMaps.isNotEmpty) {
            localMaintenanceId = mMaps.first['id'] as int?;
          }
        }

        final existing = await db.query(
          'maintenance_schedules',
          where: 'schedule_api_id = ?',
          whereArgs: [remote.scheduleApiId],
          limit: 1,
        );

        final scheduleToSave = remote.copyWith(
          maintenanceId: localMaintenanceId,
          synced: true,
        );

        if (existing.isEmpty) {
          await db.insert('maintenance_schedules', scheduleToSave.toMap());
        } else {
          final existingLocal = MaintenanceScheduleModel.fromMap(
            existing.first,
          );
          if (existingLocal.synced) {
            await db.update(
              'maintenance_schedules',
              scheduleToSave.copyWith(id: existingLocal.id).toMap(),
              where: 'id = ?',
              whereArgs: [existingLocal.id],
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Erro durante syncSchedulesForVehicle: $e');
    }
  }
}
