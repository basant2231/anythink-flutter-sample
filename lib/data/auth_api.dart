import 'package:dio/dio.dart';

import '../core/config.dart';
import '../domain/failure.dart';
import 'failure_mapper.dart';
import 'session.dart';

/// Sign-in and refresh, on a Dio instance with no auth interceptor.
///
/// Kept separate so the interceptor can call [refresh] without the risk of
/// refreshing the refresh call itself.
class AuthApi {
  AuthApi({required Dio dio, required AnythinkConfig config})
      : _dio = dio,
        _config = config;

  final Dio _dio;
  final AnythinkConfig _config;

  Future<Session> signIn({
    required String email,
    required String password,
  }) async {
    return _post('/auth/v1/token', {
      'email': email,
      'password': password,
    });
  }

  /// Exchanges a refresh token for a new pair. The token sent is revoked, so
  /// the caller must store the returned one.
  Future<Session> refresh(String refreshToken) {
    return _post('/auth/v1/refresh', {'token': refreshToken});
  }

  Future<Session> _post(String path, Map<String, Object?> body) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '${_config.orgUrl}$path',
        data: body,
      );
      final data = response.data ?? const <String, dynamic>{};
      final expiresIn = data['expires_in'] as int? ?? 1800;
      return Session(
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
        expiresAt: DateTime.now().add(Duration(seconds: expiresIn)),
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    } on TypeError {
      throw const UnknownFailure('The sign-in response was not in the shape the app expects.');
    }
  }
}
