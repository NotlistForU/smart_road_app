import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthInterceptor extends Interceptor {
  final SharedPreferences sharedPreferences;

  AuthInterceptor({required this.sharedPreferences});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = sharedPreferences.getString('jwt_token');
    print('TOKEN: $token');

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    print('HEADERS: ${options.headers}');

    super.onRequest(options, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    print('STATUS: ${err.response?.statusCode}');
    print('DATA: ${err.response?.data}');

    if (err.response?.statusCode == 401) {
      sharedPreferences.remove('jwt_token');
    }
    super.onError(err, handler);
  }
}
