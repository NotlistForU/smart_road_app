import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:smart_road_app/data/database_app.dart';
import 'package:smart_road_app/data/models/supply_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/services/supply_api_service.dart';
import 'vehicle_repository.dart';

class SupplyRepository with ChangeNotifier {
  final SupplyApiService apiService;
  final VehicleRepository vehicleRepository;
  final SharedPreferences sharedPreferences;
  final Set<int> _syncingIds = {};
  final Set<int> _syncingVehicleIds = {};

  SupplyRepository({
    required this.apiService,
    required this.vehicleRepository,
    required this.sharedPreferences,
  });

  bool get isUserLoggedIn {
    final token = sharedPreferences.getString('jwt_token');
    return token != null && token.isNotEmpty;
  }

  Future<void> clearSyncedData() async {
    final db = await DatabaseApp.instance.database;
    await db.delete('supplies', where: 'synced = 1');
    // limpa órfãos já existentes (de logouts anteriores)
    await db.delete(
      'supplies',
      where: 'vehicle_id NOT IN (SELECT id FROM vehicles)',
    );
  }

  Future<List<SupplyModel>> findAllByVehicleId(int vehicleId) async {
    final Database db = await DatabaseApp.instance.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'supplies',
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'supply_date DESC, id DESC',
    );

    return maps.map((map) => SupplyModel.fromMap(map)).toList();
  }

  Future<int> insert(SupplyModel supply) async {
    final Database db = await DatabaseApp.instance.database;

    // 1. Salva no SQLite local primeiro (Offline-First)
    final localId = await db.insert('supplies', supply.toMap());

    // 2. Atualiza a quilometragem do veículo local somando os KM rodados
    final vehicle = await vehicleRepository.findById(supply.vehicleId);
    if (vehicle != null) {
      final updatedMileage = vehicle.mileage + supply.kilometersTraveled;
      await vehicleRepository.update(vehicle.copyWith(mileage: updatedMileage));
    }

    // 3. Se estiver logado e o veículo já tiver ID na API, sincroniza em segundo plano
    if (isUserLoggedIn && vehicle?.vehicleApiId != null) {
      _syncingIds.add(localId);
      apiService
          .createSupply(supply: supply, vehicleApiId: vehicle!.vehicleApiId!)
          .then((apiSupply) async {
            await update(
              supply.copyWith(
                id: localId,
                supplyApiId: apiSupply.supplyApiId,
                synced: true,
              ),
            );

            notifyListeners();
          })
          .catchError((e) {
            debugPrint('Abastecimento salvo offline (sincronizará depois): $e');
          })
          .whenComplete(() => _syncingIds.remove(localId));
    }

    return localId;
  }

  Future<int> update(SupplyModel supply) async {
    if (supply.id == null) {
      throw ArgumentError('Não é possível atualizar abastecimento sem ID');
    }
    final Database db = await DatabaseApp.instance.database;

    return await db.update(
      'supplies',
      supply.toMap(),
      where: 'id = ?',
      whereArgs: [supply.id],
    );
  }

  Future<int> delete(int id) async {
    final Database db = await DatabaseApp.instance.database;

    final maps = await db.query(
      'supplies',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    // 1. Apaga do SQLite imediatamente
    final rows = await db.delete('supplies', where: 'id = ?', whereArgs: [id]);

    // 2. Avisa a API em segundo plano
    if (maps.isNotEmpty) {
      final supply = SupplyModel.fromMap(maps.first);
      if (isUserLoggedIn && supply.supplyApiId != null) {
        apiService.deleteSupply(supply.supplyApiId!).catchError((e) {
          debugPrint('Erro ao deletar abastecimento na API: $e');
        });
      }
    }

    return rows;
  }

  // Sincroniza abastecimentos de um veículo (Sobe locais pendentes e Baixa da nuvem)
  Future<void> syncSuppliesForVehicle(VehicleModel vehicle) async {
    if (!isUserLoggedIn || vehicle.id == null || vehicle.vehicleApiId == null) {
      return;
    }

    if (_syncingVehicleIds.contains(vehicle.id)) return;
    _syncingVehicleIds.add(vehicle.id!);

    final Database db = await DatabaseApp.instance.database;

    try {
      // PASSO A: Subir abastecimentos offline (synced = 0) deste veículo
      final unsyncedMaps = await db.query(
        'supplies',
        where: 'vehicle_id = ? AND synced = 0',
        whereArgs: [vehicle.id],
      );

      for (final map in unsyncedMaps) {
        final localSupply = SupplyModel.fromMap(map);
        if (localSupply.id == null || _syncingIds.contains(localSupply.id)) {
          continue; // Já está sendo enviado pelo insert!
        }
        _syncingIds.add(localSupply.id!);
        try {
          final apiSupply = await apiService.createSupply(
            supply: localSupply,
            vehicleApiId: vehicle.vehicleApiId!,
          );
          await update(
            localSupply.copyWith(
              supplyApiId: apiSupply.supplyApiId,
              synced: true,
            ),
          );
        } catch (e) {
          debugPrint('Falha ao subir abastecimento #${localSupply.id}: $e');
        } finally {
          _syncingIds.remove(localSupply.id!);
        }
      }

      if (_syncingIds.isNotEmpty) return;

      // PASSO B: Baixar abastecimentos da API que não estão no SQLite
      final remoteSupplies = await apiService.getSuppliesByVehicle(
        vehicleApiId: vehicle.vehicleApiId!,
        localVehicleId: vehicle.id!,
      );

      for (final remote in remoteSupplies) {
        if (remote.supplyApiId == null) continue;

        final existing = await db.query(
          'supplies',
          where: 'supply_api_id = ?',
          whereArgs: [remote.supplyApiId],
          limit: 1,
        );

        if (existing.isEmpty) {
          await db.insert('supplies', remote.toMap());
        }
      }
    } catch (e) {
      debugPrint('Erro durante syncSuppliesForVehicle: $e');
    } finally {
      _syncingVehicleIds.remove(vehicle.id!);
    }
  }
}
