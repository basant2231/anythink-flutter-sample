import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../domain/failure.dart';
import 'session.dart';

/// Attaches the access token and repairs a single expired one.
///
/// The refresh is single flight: when several requests 401 at the same moment,
/// the first starts a refresh and the rest await that same future, then each
/// retries once. The refresh call itself never goes through this interceptor,
/// and a request is retried at most once, so a rejected refresh cannot loop.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.tokenStore,
    required this.refresh,
    required this.dio,
  });

  final TokenStore tokenStore;

  /// Swaps the refresh token for a new session. Injected so tests can supply one.
  final Future<Session> Function(String refreshToken) refresh;

  final Dio dio;

  Future<Session>? _inFlight;

  static const String _retriedKey = 'anythink_retried';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = tokenStore.session?.accessToken;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final isAuthCall = err.requestOptions.path.contains('/auth/v1/');
    final alreadyRetried = err.requestOptions.extra[_retriedKey] == true;

    // 401 on a data call, once, is worth repairing. Everything else is final:
    // a 403 means the account lacks the permission and retrying cannot help.
    if (status != 401 || isAuthCall || alreadyRetried) {
      handler.next(err);
      return;
    }

    try {
      final session = await _refreshOnce();
      final retry = err.requestOptions
        ..headers['Authorization'] = 'Bearer ${session.accessToken}'
        ..extra[_retriedKey] = true;
      handler.resolve(await dio.fetch<dynamic>(retry));
    } on Failure {
      tokenStore.clear();
      handler.next(err);
    }
  }

  Future<Session> _refreshOnce() {
    final existing = _inFlight;
    if (existing != null) return existing;
    final future = _runRefresh();
    _inFlight = future;
    return future;
  }

  Future<Session> _runRefresh() async {
    try {
      final current = tokenStore.session;
      if (current == null) throw const UnauthorizedFailure();
      final session = await refresh(current.refreshToken);
      tokenStore.save(session);
      return session;
    } finally {
      _inFlight = null;
    }
  }
}

/// Logs requests in debug builds only, so release builds stay quiet and no
/// token ends up in a production log.
class DebugLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('→ ${options.method} ${options.uri}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('← ${response.statusCode} ${response.requestOptions.uri}');
    }
    handler.next(response);
  }
}
