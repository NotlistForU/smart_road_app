import 'package:dio/dio.dart';

class CatalogBrand {
  final int id;
  final String name;

  CatalogBrand({required this.id, required this.name});

  factory CatalogBrand.fromJson(Map<String, dynamic> json) {
    return CatalogBrand(id: json['id'] as int, name: json['name'] as String);
  }
}

class CatalogModel {
  final int id;
  final String name;
  final int modelYear;

  CatalogModel({required this.id, required this.name, required this.modelYear});

  factory CatalogModel.fromJson(Map<String, dynamic> json) {
    return CatalogModel(
      id: json['id'] as int,
      name: json['name'] as String,
      modelYear: json['modelYear'] as int,
    );
  }
}

class CatalogVersion {
  final int id;
  final String name;
  final String vehicleType; // COMBUSTION, ELECTRIC, PLUGIN_HYBRID
  final String? fuelCategory; // FLEX, GASOLINE, ETHANOL, DIESEL
  final double? tankCapacity;
  final double? batteryCapacity;

  CatalogVersion({
    required this.id,
    required this.name,
    required this.vehicleType,
    this.fuelCategory,
    this.tankCapacity,
    this.batteryCapacity,
  });

  factory CatalogVersion.fromJson(Map<String, dynamic> json) {
    return CatalogVersion(
      id: json['id'] as int,
      name: json['name'] as String,
      vehicleType: (json['vehicleType'] as String?) ?? 'COMBUSTION',
      fuelCategory: json['fuelCategory'] as String?,
      tankCapacity: (json['tankCapacity'] as num?)?.toDouble(),
      batteryCapacity: (json['batteryCapacity'] as num?)?.toDouble(),
    );
  }
}

class VehiclesCatalogApiService {
  final Dio dio;
  VehiclesCatalogApiService(this.dio);

  static const String _catalogPath = '/public/catalog';

  Future<List<CatalogBrand>> getBrands() async {
    final response = await dio.get('$_catalogPath/brands');
    final List<dynamic> data = response.data as List<dynamic>;
    return data.map((json) => CatalogBrand.fromJson(json)).toList();
  }

  Future<List<CatalogModel>> getModels(int brandId) async {
    final response = await dio.get(
      '$_catalogPath/models',
      queryParameters: {'brand-id': brandId},
    );
    final List<dynamic> data = response.data as List<dynamic>;
    return data.map((json) => CatalogModel.fromJson(json)).toList();
  }

  Future<List<CatalogVersion>> getVersions(int modelId) async {
    final response = await dio.get(
      '$_catalogPath/versions',
      queryParameters: {'model-id': modelId},
    );
    final List<dynamic> data = response.data as List<dynamic>;
    return data.map((json) => CatalogVersion.fromJson(json)).toList();
  }
}
