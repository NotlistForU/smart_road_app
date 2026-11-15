import 'package:dio/dio.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';

class VehicleApiService {
  final Dio dio;

  VehicleApiService(this.dio);

  // Busca todos os veículos do usuário logado na API
  Future<List<VehicleModel>> getVehicles() async {
    try {
      final response = await dio.get(
        '/vehicles',
        queryParameters: {'page': 0, 'size': 100},
      );

      // O Spring Boot retorna Page<ResponseVehicle>, então a lista fica em 'content'
      final List<dynamic> data = response.data['content'] as List<dynamic>;

      return data.map((json) => VehicleModel.fromJson(json)).toList();
    } on DioException catch (e) {
      throw Exception(
        'Erro ao carregar veículos da API: ${e.response?.data ?? e.message}',
      );
    }
  }

  // Registra um novo veículo na API enviando apenas o versionId
  Future<VehicleModel> createVehicle(
    int versionId, {
    String? nickName,
    double? mileage,
  }) async {
    try {
      final response = await dio.post(
        '/vehicles',
        data: {
          'versionId': versionId,
          'vehicleNickName': nickName == '' ? null : nickName,
          'mileage': mileage ?? 0.0,
        },
      );
      return VehicleModel.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(
        'Erro ao registrar veículo na API: ${e.response?.data ?? e.message}',
      );
    }
  }

  Future<void> updateVehicle(
    int vehicleApiId,
    int versionId, {
    String? nickName,
    double? mileage,
  }) async {
    try {
      await dio.put(
        '/vehicles',
        data: {
          'vehicleId': vehicleApiId,
          'versionId': versionId,
          'vehicleNickName': nickName == '' ? null : nickName,
          'mileage': ?mileage,
        },
      );
    } on DioException catch (e) {
      throw Exception(
        'Erro ao atualizar veículo na API: ${e.response?.data ?? e.message}',
      );
    }
  }

  // (soft-delete) Remove  um veículo na API
  Future<void> deleteVehicle(int vehicleApiId) async {
    try {
      await dio.delete('/vehicles/$vehicleApiId');
    } on DioException catch (e) {
      throw Exception(
        'Erro ao remover veículo na API: ${e.response?.data ?? e.message}',
      );
    }
  }
}
