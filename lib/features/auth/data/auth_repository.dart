import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_road_app/features/auth/data/auth_api_service.dart';
import 'package:smart_road_app/features/auth/dtos/login_dto.dart';
import 'package:smart_road_app/features/auth/dtos/register_dto.dart';

class AuthRepository {
  final AuthApiService apiService;
  final SharedPreferences sharedPreferences;

  AuthRepository({required this.apiService, required this.sharedPreferences});

  Future<void> authenticateUser(String email, String password) async {
    final dto = LoginDTO(email: email, password: password);
    // Make a request to the API
    final token = await apiService.login(dto);

    // Save token
    await sharedPreferences.setString('jwt_token', token);
  }

  Future<void> logout() async {
    await sharedPreferences.remove('jwt_token');
  }

  Future<void> registerUser(String name, String email, String password) async {
    final dto = RegisterDTO(name: name, email: email, password: password);
    await apiService.register(dto);
    await authenticateUser(email, password);
  }
}
