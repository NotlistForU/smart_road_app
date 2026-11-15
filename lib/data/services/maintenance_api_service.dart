import 'package:dio/dio.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';

class MaintenanceApiService {
  final Dio dio;

  MaintenanceApiService(this.dio);

  // Busca as manutenções de um veículo na API (GET /api/maintenances?vehicle-id=X)
  Future<List<MaintenanceModel>> getMaintenancesByVehicle({
    required int vehicleApiId,
    required int localVehicleId,
  }) async {
    try {
      final response = await dio.get(
        '/maintenances',
        queryParameters: {'vehicle-id': vehicleApiId, 'page': 0, 'size': 100},
      );

      final List<dynamic> data = response.data['content'] as List<dynamic>;

      return data
          .map(
            (json) =>
                MaintenanceModel.fromJson(json, localVehicleId: localVehicleId),
          )
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Erro ao buscar manutenções da API: ${e.response?.data ?? e.message}',
      );
    }
  }

  // Registra uma manutenção na API (POST /api/maintenances)
  Future<MaintenanceModel> createMaintenance({
    required MaintenanceModel maintenanceRecord,
    required int vehicleApiId,
  }) async {
    try {
      final response = await dio.post(
        '/maintenances',
        data: maintenanceRecord.toJson(vehicleApiId: vehicleApiId),
      );
      return MaintenanceModel.fromJson(
        response.data,
        localVehicleId: maintenanceRecord.vehicleId,
      );
    } on DioException catch (e) {
      throw Exception(
        'Erro ao registrar manutenção na API: ${e.response?.data ?? e.message}',
      );
    }
  }

  // Deleta uma manutenção na API (DELETE /api/maintenances/{id})
  Future<void> deleteMaintenance(int maintenanceApiId) async {
    try {
      await dio.delete('/maintenances/$maintenanceApiId');
    } on DioException catch (e) {
      throw Exception(
        'Erro ao deletar manutenção na API: ${e.response?.data ?? e.message}',
      );
    }
  }

  // --- AGENDAMENTOS DE MANUTENÇÃO (/api/maintenance-schedules) ---

  Future<List<MaintenanceScheduleModel>> getSchedulesByVehicle({
    required int vehicleApiId,
    required int localVehicleId,
  }) async {
    try {
      final response = await dio.get(
        '/maintenance-schedules',
        queryParameters: {'vehicle-id': vehicleApiId},
      );

      final List<dynamic> data = response.data as List<dynamic>;

      return data
          .map(
            (json) => MaintenanceScheduleModel.fromJson(
              json as Map<String, dynamic>,
              localVehicleId: localVehicleId,
            ),
          )
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Erro ao buscar agendamentos da API: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<MaintenanceScheduleModel> createSchedule({
    required MaintenanceScheduleModel schedule,
    required int vehicleApiId,
  }) async {
    try {
      final response = await dio.post(
        '/maintenance-schedules',
        data: schedule.toJson(vehicleApiId: vehicleApiId),
      );
      return MaintenanceScheduleModel.fromJson(
        response.data as Map<String, dynamic>,
        localVehicleId: schedule.vehicleId,
        localMaintenanceId: schedule.maintenanceId,
      );
    } on DioException catch (e) {
      throw Exception(
        'Erro ao criar agendamento na API: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<MaintenanceScheduleModel> updateSchedule({
    required MaintenanceScheduleModel schedule,
    required int vehicleApiId,
  }) async {
    try {
      final response = await dio.put(
        '/maintenance-schedules',
        data: schedule.toJson(vehicleApiId: vehicleApiId),
      );
      return MaintenanceScheduleModel.fromJson(
        response.data as Map<String, dynamic>,
        localVehicleId: schedule.vehicleId,
        localMaintenanceId: schedule.maintenanceId,
      );
    } on DioException catch (e) {
      throw Exception(
        'Erro ao atualizar agendamento na API: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<void> deleteSchedule(int scheduleApiId) async {
    try {
      await dio.delete('/maintenance-schedules/$scheduleApiId');
    } on DioException catch (e) {
      throw Exception(
        'Erro ao deletar agendamento na API: ${e.response?.data ?? e.message}',
      );
    }
  }
}
