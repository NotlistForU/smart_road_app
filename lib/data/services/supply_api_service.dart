import 'package:dio/dio.dart';
import 'package:smart_road_app/data/models/supply_model.dart';

class SupplyApiService {
  final Dio dio;

  SupplyApiService(this.dio);

  // Busca os abastecimentos de um veículo na API (GET /api/supply-records?vehicle-id=X)
  Future<List<SupplyModel>> getSuppliesByVehicle({
    required int vehicleApiId,
    required int localVehicleId,
  }) async {
    try {
      final response = await dio.get(
        '/supply-records',
        queryParameters: {'vehicle-id': vehicleApiId, 'page': 0, 'size': 200},
      );

      final List<dynamic> data = response.data['content'] as List<dynamic>;

      return data
          .map(
            (json) =>
                SupplyModel.fromJson(json, localVehicleId: localVehicleId),
          )
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Erro ao buscar abastecimentos da API: ${e.response?.data ?? e.message}',
      );
    }
  }

  // Registra um abastecimento na API (POST /api/supply-records)
  Future<SupplyModel> createSupply({
    required SupplyModel supply,
    required int vehicleApiId,
  }) async {
    try {
      final response = await dio.post(
        '/supply-records',
        data: supply.toJson(vehicleApiId: vehicleApiId),
      );
      return SupplyModel.fromJson(
        response.data,
        localVehicleId: supply.vehicleId,
      );
    } on DioException catch (e) {
      throw Exception(
        'Erro ao registrar abastecimento na API: ${e.response?.data ?? e.message}',
      );
    }
  }

  // Deleta um abastecimento na API (DELETE /api/supply-records/{id})
  Future<void> deleteSupply(int supplyApiId) async {
    try {
      await dio.delete('/supply-records/$supplyApiId');
    } on DioException catch (e) {
      throw Exception(
        'Erro ao deletar abastecimento na API: ${e.response?.data ?? e.message}',
      );
    }
  }
}
