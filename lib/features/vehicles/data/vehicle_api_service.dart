import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:smart_road_app/features/vehicles/data/vehicle_model.dart';

class VehicleApiService {
  final Dio dio;

  VehicleApiService(this.dio);

  // Search for all of the user's vehicles
  Future<List<VehicleModel>> getVehicles() async {
    try {
      final response = await dio.get('/vehicles');
      print('STATUS: ${response.statusCode}');
      print('DATA: ${response.data}');

      // Spring Boot returns a Page (Page<ResponseDTO>), so the actual list is inside the 'content' key
      final List<dynamic> data = response.data['content'];

      return data.map((json) => VehicleModel.fromJson(json)).toList();
    } on DioException catch (e) {
      throw Exception(
        'Error loading vehicles: ${e.response?.data['message'] ?? e.message}',
      );
    }
  }

  // Register a new Vehicle
  Future<VehicleModel> createVehicle(VehicleModel vehicle) async {
    try {
      final response = await dio.post('/vehicles', data: vehicle.toJson());
      return VehicleModel.fromJson(response.data);
    } on DioException catch (e) {
      print("====================================");
      print('STATUS');
      print(e.response?.statusCode);

      print('BODY');
      print(e.response?.data);
      throw Exception(
        'Error register vehicle: ${e.response?.data['message'] ?? e.message}',
      );
    }
  }
}
