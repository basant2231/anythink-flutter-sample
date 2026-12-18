import 'package:dio/dio.dart';

import '../core/config.dart';
import 'auth_api.dart';
import 'auth_interceptor.dart';
import 'session.dart';

/// Builds the app's two Dio instances.
///
/// `authDio` talks only to /auth/v1 and has no interceptor, so a refresh can
/// never trigger a refresh. `dataDio` is the one the repository uses: it
/// attaches the bearer token and repairs a single 401.
class AnythinkClient {
  AnythinkClient({required AnythinkConfig config, required this.tokenStore}) {
    authDio = Dio(_options(config))..interceptors.add(DebugLogInterceptor());
    authApi = AuthApi(dio: authDio, config: config);

    // Built first, then given the interceptor that replays a request through
    // it, so the interceptor can hold the instance without a late-init cycle.
    final data = Dio(_options(config));
    data.interceptors.addAll([
      AuthInterceptor(
        tokenStore: tokenStore,
        refresh: authApi.refresh,
        dio: data,
      ),
      DebugLogInterceptor(),
    ]);
    dataDio = data;
  }

  final TokenStore tokenStore;

  late final Dio authDio;
  late final Dio dataDio;
  late final AuthApi authApi;

  static BaseOptions _options(AnythinkConfig config) {
    return BaseOptions(
      baseUrl: config.orgUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: const {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
      // Let the app map every status itself rather than throwing on 4xx.
      validateStatus: (status) => status != null && status < 400,
    );
  }
}
