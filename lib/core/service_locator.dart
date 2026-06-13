import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_road_app/core/network/auth_interceptor.dart';
import 'package:smart_road_app/features/auth/data/auth_api_service.dart';
import 'package:smart_road_app/features/vehicles/data/vehicle_repository.dart';
import 'package:smart_road_app/features/vehicles/data/vehicle_api_service.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/vehicles/bloc/vehicle_bloc.dart';
import '../features/vehicles_catalog/data/vehicles_catalog_api_service.dart';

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
        baseUrl:
            // ================================== //
            'http://192.168.100.54:8080/api', // For smartphone
        // 'http://localhost:8080/api', // For chrome test.
        //'http://10.0.2.2:8080/api', // Special IP address for the Android emulator to access the PC's localhost
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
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

  // Blocs
  sl.registerFactory<AuthBloc>(
    () => AuthBloc(authRepository: sl<AuthRepository>()),
  );
  // +++++++  Vehicles   ++++++++++
  // API Service
  sl.registerLazySingleton(() => VehicleApiService(sl()));
  // Repository
  sl.registerLazySingleton(() => VehicleRepository(sl()));
  // Blocs
  sl.registerFactory(() => VehicleBloc(repository: sl()));

  // +++++++ Vehicles Catalog +++++++
  sl.registerLazySingleton<VehiclesCatalogApiService>(
    () => VehiclesCatalogApiService(sl()),
  );
}
