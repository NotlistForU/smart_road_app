import 'package:dio/dio.dart';
import 'package:smart_road_app/data/dto/login_dto.dart';
import 'package:smart_road_app/data/dto/register_dto.dart';
import 'package:smart_road_app/data/models/user_model.dart';

class AuthApiService {
  final Dio dio;
  AuthApiService({required this.dio});

  Future<({String token, UserModel user})> login(LoginDTO dto) async {
    try {
      final response = await dio.post(
        '/authentication/login',
        data: dto.toJson(),
      );

      return (
        token: response.data['token'].toString(),
        user: UserModel.fromJson(response.data),
      );
    } on DioException catch (e) {
      throw _extractError(e, 'Erro de conexão ao tentar fazer login.');
    }
  }

  Future<String> register(RegisterDTO dto) async {
    try {
      final response = await dio.post(
        '/authentication/register',
        data: dto.toJson(),
      );

      // Agora a API devolve um JSON: {"message": "Registration completed..."}
      return response.data['message'].toString();
    } on DioException catch (e) {
      throw _extractError(e, 'Erro de conexão ao tentar cadastrar.');
    }
  }

  Future<String> forgotPassword(String email) async {
    try {
      final response = await dio.post(
        '/authentication/forgot-password',
        data: {'email': email},
      );
      return response.data['message']?.toString() ??
          'Token enviado para o seu e-mail!';
    } on DioException catch (e) {
      throw _extractError(e, 'Erro ao solicitar recuperação de senha.');
    }
  }

  Future<String> resetPassword(String token, String newPassword) async {
    try {
      final response = await dio.post(
        '/authentication/reset-password',
        data: {'token': token, 'newPassword': newPassword},
      );
      return response.data['message']?.toString() ??
          'Senha alterada com sucesso!';
    } on DioException catch (e) {
      throw _extractError(e, 'Erro ao redefinir a senha.');
    }
  }

  Future<bool> updateCommunitySharing(bool enabled) async {
    try {
      final response = await dio.patch(
        '/users/community-sharing',
        data: {'enabled': enabled},
      );
      return response.data['communitySharingEnabled'] == true;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw 'Sem conexão com o servidor. Não foi possível alterar a configuração agora.';
      }
      throw _extractError(
        e,
        'Erro ao atualizar preferência de compartilhamento.',
      );
    }
  }
}

String _extractError(DioException e, String fallback) {
  final data = e.response?.data;
  if (data is Map) {
    final details = data['details'];
    if (details is List && details.isNotEmpty) {
      return details.join(', ');
    }
    if (details is Map && details.isNotEmpty) {
      return details.values.join(', ');
    }
    if (details != null && details.toString().isNotEmpty) {
      return '$details';
    }
    if (data['message'] != null && data['message'].toString().isNotEmpty) {
      return '${data['message']}';
    }
  }
  return fallback;
}
