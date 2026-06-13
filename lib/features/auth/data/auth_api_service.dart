import 'package:dio/dio.dart';
import 'package:smart_road_app/features/auth/dtos/login_dto.dart';
import 'package:smart_road_app/features/auth/dtos/register_dto.dart';

class AuthApiService {
  final Dio dio;
  AuthApiService({required this.dio});

  Future<String> login(LoginDTO dto) async {
    try {
      final response = await dio.post('/auth/login', data: dto.toJson());

      // Agora a API devolve um JSON: {"token": "eyJhb..."}
      return response.data['token'].toString();
    } on DioException catch (e) {
      // Checks if the error came from the API (if the API responded with status 400, 401, etc.)s
      if (e.response != null && e.response?.data != null) {
        // Throws the exception using the exact message that Spring Boot sent.
        throw Exception(e.response?.data.toString());
      } else {
        // If e.response is null, it means the request never reached the API.
        // (example: server down, emulator without internet, timeout)
        throw Exception('Connection error while trying to login.');
      }
    } catch (e) {
      // Unexpected error appears here
      throw Exception('Unexpected error: $e');
    }
  }

  Future<String> register(RegisterDTO dto) async {
    try {
      final response = await dio.post('/auth/register', data: dto.toJson());

      // Agora a API devolve um JSON: {"message": "Registration completed..."}
      return response.data['message'].toString();
    } on DioException catch (e) {
      if (e.response != null && e.response?.data != null) {
        // Example: if Spring sends {"message": "Email already exists"}, you get this here.
        throw Exception(e.response?.data.toString());
      } else {
        throw Exception('Dio Erro Raio-X: ${e.error} | Tipo: ${e.type}');
      }
    } catch (e) {
      // Unexpected error appears here
      throw Exception('Unexpected error: $e');
    }
  }
}
