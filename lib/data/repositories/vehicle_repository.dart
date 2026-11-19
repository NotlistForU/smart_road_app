import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:smart_road_app/data/database_app.dart';
import '../models/vehicle_model.dart';
import '../services/vehicle_api_service.dart';

class VehicleRepository with ChangeNotifier {
  final VehicleApiService apiService;
  final SharedPreferences sharedPreferences;

  VehicleRepository({
    required this.apiService,
    required this.sharedPreferences,
  });

  // Só sincroniza se o usuário estiver autenticado (tiver token JWT)
  bool get isUserLoggedIn {
    final token = sharedPreferences.getString('jwt_token');
    return token != null && token.isNotEmpty;
  }

  static const _pendingNickKey = 'pending_nick_ids';
  // IDs locais cujo apelido mudou mas ainda não chegou na API
  Set<int> get _pendingNicks {
    final list = sharedPreferences.getStringList(_pendingNickKey) ?? [];
    return list.map(int.parse).toSet();
  }

  Future<void> _savePendingNicks(Set<int> ids) {
    return sharedPreferences.setStringList(
      _pendingNickKey,
      ids.map((e) => e.toString()).toList(),
    );
  }

  Future<void> _markNickPending(int id) async {
    await _savePendingNicks(_pendingNicks..add(id));
  }

  Future<void> _unmarkNickPending(int id) async {
    await _savePendingNicks(_pendingNicks..remove(id));
  }

  // Envia o apelido atual do veículo e, se der certo, tira o "pendente"
  Future<void> _pushNickName(VehicleModel vehicle) async {
    await apiService.updateVehicle(
      vehicle.vehicleApiId!,
      vehicle.versionId!,
      nickName: vehicle.vehicleNickName,
      mileage: vehicle.mileage,
    );
    await _unmarkNickPending(vehicle.id!);
  }

  final Set<int> _uploading = {};
  Future<void> _uploadVehicle(VehicleModel vehicle) async {
    final id = vehicle.id;
    if (id == null || vehicle.versionId == null) return;
    if (!_uploading.add(id)) return; // já está subindo, ignora
    final sentNick = vehicle.vehicleNickName;
    try {
      final api = await apiService.createVehicle(
        vehicle.versionId!,
        nickName: vehicle.vehicleNickName,
        mileage: vehicle.mileage,
      );
      final fresh = await findById(id) ?? vehicle;
      await update(
        fresh.copyWith(
          vehicleApiId: api.vehicleApiId,
          brandName: api.brandName ?? fresh.brandName,
          modelName: api.modelName ?? fresh.modelName,
          versionName: api.versionName ?? fresh.versionName,
          modelYear: api.modelYear ?? fresh.modelYear,
          vehicleType: api.vehicleType,
          tankCapacity: api.tankCapacity ?? fresh.tankCapacity,
          batteryCapacity: api.batteryCapacity ?? fresh.batteryCapacity,
          synced: true,
        ),
      );
      notifyListeners();

      final saved = await findById(id);
      if (saved != null && saved.vehicleNickName != sentNick) {
        await _markNickPending(id);
        try {
          await _pushNickName(saved);
        } catch (e) {
          debugPrint('Apelido pendente, vai subir no próximo sync: $e');
        }
      }
    } finally {
      _uploading.remove(id);
    }
  }

  Future<void> _setNickName(int id, String? nickName) async {
    final Database db = await DatabaseApp.instance.database;
    await db.update(
      'vehicles',
      {'vehicle_name': nickName},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> rename(VehicleModel vehicle, String nickName) async {
    await update(vehicle.copyWith(vehicleNickName: nickName.trim()));

    if (!isUserLoggedIn ||
        vehicle.vehicleApiId == null ||
        vehicle.versionId == null) {
      return;
    }

    await _markNickPending(vehicle.id!);
    try {
      final fresh = await findById(vehicle.id!);
      if (fresh != null) await _pushNickName(fresh);
    } catch (e) {
      debugPrint('Apelido pendente, vai subir no próximo sync: $e');
    }
  }

  Future<void> clearSyncedData() async {
    final Database db = await DatabaseApp.instance.database;
    await db.delete('vehicles', where: 'synced = 1');
    await sharedPreferences.remove(_pendingNickKey);
  }

  Future<List<VehicleModel>> findAll() async {
    final Database db = await DatabaseApp.instance.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'vehicles',
      where: 'active = 1',
      orderBy: 'id DESC',
    );
    return maps.map((map) => VehicleModel.fromMap(map)).toList();
  }

  Future<VehicleModel?> findById(int id) async {
    final Database db = await DatabaseApp.instance.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'vehicles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;

    return VehicleModel.fromMap(maps.first);
  }

  Future<int> insert(VehicleModel vehicle) async {
    final Database db = await DatabaseApp.instance.database;

    // 1. Salva sempre primeiro no SQLite local e já retorna na hora!
    final localId = await db.insert('vehicles', vehicle.toMap());

    // 2. Se estiver logado, sincroniza com a API em segundo plano
    if (isUserLoggedIn && vehicle.versionId != null) {
      _uploadVehicle(vehicle.copyWith(id: localId)).catchError((e) {
        debugPrint('Veículo salvo offline (sincronizará depois): $e');
      });
    }

    return localId;
  }

  Future<int> update(VehicleModel vehicle) async {
    if (vehicle.id == null) {
      throw ArgumentError('Não é possível atualizar o veículo sem ID');
    }
    final Database db = await DatabaseApp.instance.database;

    final rows = await db.update(
      'vehicles',
      vehicle.toMap(),
      where: 'id = ?',
      whereArgs: [vehicle.id],
    );

    notifyListeners();

    return rows;
  }

  Future<int> delete(int id) async {
    final Database db = await DatabaseApp.instance.database;
    final vehicle = await findById(id);

    // 1. Remove imediatamente do SQLite local e libera a tela!
    final rows = await db.delete('vehicles', where: 'id = ?', whereArgs: [id]);

    // 2. Se estiver logado, avisa a API em segundo plano
    if (isUserLoggedIn && vehicle?.vehicleApiId != null) {
      apiService.deleteVehicle(vehicle!.vehicleApiId!).catchError((e) {
        debugPrint('Erro ao deletar veículo na API: $e');
      });
    }

    await _unmarkNickPending(id);

    return rows;
  }

  // Sincroniza mão-dupla (Sobe locais pendentes e Baixa da nuvem) — APENAS se logado
  Future<bool> syncVehicles() async {
    if (!isUserLoggedIn) return false;

    final Database db = await DatabaseApp.instance.database;

    try {
      final unsyncedMaps = await db.query(
        'vehicles',
        where: 'synced = 0 AND active = 1',
      );

      for (final map in unsyncedMaps) {
        try {
          await _uploadVehicle(VehicleModel.fromMap(map));
        } catch (e) {
          debugPrint('Falha ao subir veículo: $e');
        }
      }

      for (final id in _pendingNicks) {
        final v = await findById(id);
        if (v == null || v.vehicleApiId == null || v.versionId == null) {
          await _unmarkNickPending(id);
          continue;
        }
        try {
          await _pushNickName(v);
        } catch (e) {
          debugPrint('Apelido ainda pendente (#$id): $e');
        }
      }

      final remoteVehicles = await apiService.getVehicles();
      for (final remote in remoteVehicles) {
        if (remote.vehicleApiId == null) continue;

        final existing = await db.query(
          'vehicles',
          where: 'vehicle_api_id = ?',
          whereArgs: [remote.vehicleApiId],
          limit: 1,
        );

        if (existing.isEmpty) {
          await db.insert('vehicles', remote.toMap());
        } else {
          final local = VehicleModel.fromMap(existing.first);
          final updatedMileage = remote.mileage > local.mileage
              ? remote.mileage
              : local.mileage;
          if (local.tankCapacity == null && remote.tankCapacity != null ||
              local.batteryCapacity == null && remote.batteryCapacity != null ||
              local.mileage != updatedMileage) {
            await update(
              local.copyWith(
                tankCapacity: remote.tankCapacity ?? local.tankCapacity,
                batteryCapacity:
                    remote.batteryCapacity ?? local.batteryCapacity,
                mileage: updatedMileage,
              ),
            );
          }
          final nickPending = _pendingNicks.contains(local.id);
          if (!nickPending && remote.vehicleNickName != local.vehicleNickName) {
            await _setNickName(local.id!, remote.vehicleNickName);
          }
        }
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Erro durante syncVehicles: $e');
      return false;
    }
  }
}
