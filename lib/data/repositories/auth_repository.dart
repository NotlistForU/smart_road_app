import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_api_service.dart';
import '../dto/login_dto.dart';
import '../dto/register_dto.dart';
import 'package:smart_road_app/data/models/user_model.dart';

class AuthRepository {
  final AuthApiService apiService;
  final SharedPreferences sharedPreferences;

  AuthRepository({required this.apiService, required this.sharedPreferences});

  Future<void> authenticateUser(String email, String password) async {
    final dto = LoginDTO(email: email, password: password);
    // Make a request to the API
    final result = await apiService.login(dto);

    await sharedPreferences.setString('jwt_token', result.token);
    await sharedPreferences.setString('user', jsonEncode(result.user.toJson()));
  }

  Future<void> logout() async {
    await sharedPreferences.remove('jwt_token');
    await sharedPreferences.remove('user');
  }

  UserModel get user {
    final raw = sharedPreferences.getString('user');
    if (raw == null) {
      return UserModel(name: 'Motorista', email: '');
    }
    return UserModel.fromJson(jsonDecode(raw));
  }

  Future<void> registerUser(
    String name,
    String email,
    String password,
    bool communitySharingEnabled,
  ) async {
    final dto = RegisterDTO(
      name: name,
      email: email,
      password: password,
      communitySharingEnabled: communitySharingEnabled,
    );
    await apiService.register(dto);
    await authenticateUser(email, password);
  }

  Future<void> updateCommunitySharing(bool enabled) async {
    final confirmed = await apiService.updateCommunitySharing(enabled);
    final current = user;
    final updated = UserModel(
      name: current.name,
      email: current.email,
      communitySharingEnabled: confirmed,
    );
    await sharedPreferences.setString('user', jsonEncode(updated.toJson()));
  }
}
