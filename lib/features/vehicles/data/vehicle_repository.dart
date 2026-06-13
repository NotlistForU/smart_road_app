import 'vehicle_model.dart';
import 'vehicle_api_service.dart';

class VehicleRepository {
  final VehicleApiService apiService;

  VehicleRepository(this.apiService);

  Future<List<VehicleModel>> getVehicles() async {
    return await apiService.getVehicles();
  }

  Future<VehicleModel> addVehicle(VehicleModel vehicle) async {
    return await apiService.createVehicle(vehicle);
  }
}
