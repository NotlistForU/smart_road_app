import 'package:flutter/material.dart';
import 'package:smart_road_app/data/repositories/maintenance_repository.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/repositories/auth_repository.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthController extends ChangeNotifier {
  final AuthRepository authRepository;
  final VehicleRepository vehicleRepository;
  final SupplyRepository supplyRepository;
  final MaintenanceRepository maintenanceRepository;

  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;

  AuthController({
    required this.authRepository,
    required this.vehicleRepository,
    required this.supplyRepository,
    required this.maintenanceRepository,
  });

  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == AuthStatus.loading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<bool> syncAll() async {
    final ok = await vehicleRepository.syncVehicles();
    if (!ok) return false;
    final vehicles = await vehicleRepository.findAll();
    for (final v in vehicles) {
      await supplyRepository.syncSuppliesForVehicle(v);
      await maintenanceRepository.syncMaintenancesForVehicle(v);
    }
    return true;
  }

  void checkAuthStatus() {
    final token = authRepository.sharedPreferences.getString('jwt_token');
    if (token != null && token.isNotEmpty) {
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      await authRepository.authenticateUser(email, password);
      await syncAll();
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(
    String name,
    String email,
    String password,
    bool communitySharingEnabled,
  ) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      await authRepository.registerUser(
        name,
        email,
        password,
        communitySharingEnabled,
      );
      await syncAll();
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _status = AuthStatus.loading;
    notifyListeners();

    await authRepository.logout();
    await supplyRepository.clearSyncedData();
    await maintenanceRepository.clearSyncedData();
    await vehicleRepository.clearSyncedData();
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> toggleCommunitySharing(bool enabled) async {
    _errorMessage = null;
    try {
      await authRepository.updateCommunitySharing(enabled);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
