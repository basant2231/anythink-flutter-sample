import 'package:dio/dio.dart';

import '../domain/failure.dart';

/// Turns anything Dio can throw into one case of the app's [Failure].
///
/// This is the boundary: above it nothing imports Dio.
Failure mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const TimeoutFailure();
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
      return const NetworkFailure();
    case DioExceptionType.transformTimeout:
    case DioExceptionType.cancel:
      return const UnknownFailure();
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode ?? 0;
      if (status == 401) return const UnauthorizedFailure();
      if (status == 403) return const ForbiddenFailure();
      if (status >= 500) return const ServerFailure();
      return const UnknownFailure();
    case DioExceptionType.unknown:
      return const NetworkFailure();
  }
}
