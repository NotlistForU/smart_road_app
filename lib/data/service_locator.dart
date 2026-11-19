import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_road_app/core/auth_interceptor.dart';
import 'package:smart_road_app/data/repositories/maintenance_repository.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/services/auth_api_service.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/services/maintenance_api_service.dart';
import 'package:smart_road_app/data/services/maintenance_catalog_api_service.dart';
import 'package:smart_road_app/data/services/supply_api_service.dart';
import 'package:smart_road_app/data/services/vehicle_api_service.dart';
import 'package:smart_road_app/data/services/public_dashboard_service.dart';
import 'package:smart_road_app/controllers/auth_controller.dart';
import 'package:smart_road_app/data/repositories/auth_repository.dart';
import 'package:smart_road_app/data/services/vehicles_catalog_api_service.dart';

// The sl (Service Locator) is our global variable that will store all instances of the App.
final sl = GetIt.instance;

Future<void> initDependencies() async {
  // 1. Local Storage (SharedPreferences)
  // Since reading from the hard drive is asynchronous, we wait for it to load before injecting.
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton(() => sharedPreferences);

  // 2. HTTP Client (Dio)
  // Here we inject the pure Dio. In the future, we will add our JWT Interceptor here.
  sl.registerLazySingleton(() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://smart-road-api.onrender.com/api',

        // ========  IP DO COMPUTADOR ================ //
        // 'http://192.168.1.13:8082/api', // For smartphone
        // 'http://localhost:8082/api', // For chrome test.
        //'http://10.0.2.2:8082/api', // Special IP address for the Android emulator to access the PC's localhost
        connectTimeout: const Duration(seconds: 100),
        receiveTimeout: const Duration(seconds: 100),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
    dio.interceptors.add(AuthInterceptor(sharedPreferences: sharedPreferences));
    return dio;
  });
  // 3. Features (Auth, Vehicle, Fuel...)
  // We will soon be adding the Repositories and Blocks down here!

  // -------- Authentication --------
  // API Service
  sl.registerLazySingleton<AuthApiService>(
    () => AuthApiService(dio: sl<Dio>()),
  );

  // Repository
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepository(
      apiService: sl<AuthApiService>(),
      sharedPreferences: sl<SharedPreferences>(),
    ),
  );

  // +++++++  Supplies  ++++++++++
  sl.registerLazySingleton(() => SupplyApiService(sl()));
  sl.registerLazySingleton(
    () => SupplyRepository(
      apiService: sl(),
      vehicleRepository: sl(),
      sharedPreferences: sl(),
    ),
  );

  sl.registerLazySingleton(() => PublicDashboardService(sl()));

  // +++++++  Maintenances   ++++++++++
  // +++++++  Maintenances   ++++++++++
  sl.registerLazySingleton(() => MaintenanceCatalogApiService(sl<Dio>()));
  sl.registerLazySingleton(() => MaintenanceApiService(sl<Dio>()));
  sl.registerLazySingleton(
    () => MaintenanceRepository(
      apiService: sl<MaintenanceApiService>(),
      vehicleRepository: sl<VehicleRepository>(),
      sharedPreferences: sl<SharedPreferences>(),
    ),
  );

  // +++++++  Vehicles   ++++++++++
  sl.registerLazySingleton(() => VehiclesCatalogApiService(sl()));
  sl.registerLazySingleton(() => VehicleApiService(sl()));
  sl.registerLazySingleton(
    () => VehicleRepository(apiService: sl(), sharedPreferences: sl()),
  );

  // Controllers
  sl.registerLazySingleton<AuthController>(
    () => AuthController(
      authRepository: sl<AuthRepository>(),
      vehicleRepository: sl<VehicleRepository>(),
      supplyRepository: sl<SupplyRepository>(),
      maintenanceRepository: sl<MaintenanceRepository>(),
    ),
  );
}
