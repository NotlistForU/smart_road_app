import 'package:dio/dio.dart';

class VehiclesCatalogApiService {
  final Dio dio;
  VehiclesCatalogApiService(this.dio);
  final catalogPath = '/catalog';

  Future<List<String>> getBrands() async {
    final response = await dio.get('$catalogPath/brands');
    return List<String>.from(response.data);
  }

  Future<List<String>> getModels(String brand) async {
    final response = await dio.get(
      '$catalogPath/models',
      queryParameters: {'brand': brand},
    );
    return List<String>.from(response.data);
  }

  Future<List<String>> getVersions(String brand, String model) async {
    final response = await dio.get(
      '$catalogPath/versions',
      queryParameters: {'brand': brand, 'model': model},
    );
    return List<String>.from(response.data);
  }

  Future<List<int>> getYears(String brand, String model, String version) async {
    final response = await dio.get(
      '$catalogPath/years',
      queryParameters: {'brand': brand, 'model': model, 'version': version},
    );
    return List<int>.from(response.data);
  }

  Future<int> getTankCapacity(
    String brand,
    String model,
    String version,
    int year,
  ) async {
    final response = await dio.get(
      '$catalogPath/tank-capacity',
      queryParameters: {
        'brand': brand,
        'model': model,
        'version': version,
        'year': year,
      },
    );
    return response.data as int;
  }
}
