/// The only error type the rest of the app sees.
///
/// Every [DioException] is mapped to one of these in the data layer, so no
/// widget or cubit ever has to know what Dio is or read a status code.
sealed class Failure implements Exception {
  const Failure(this.message);

  /// Written for a person, not a log.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No connection. Check your network and pull to retry.',
  ]);
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'The server took too long to answer.']);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Your session has expired. Sign in again.',
  ]);
}

final class ForbiddenFailure extends Failure {
  const ForbiddenFailure([
    super.message = 'This account is not allowed to read notes.',
  ]);
}

final class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Anythink returned an error. Try again in a moment.',
  ]);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong.']);
}
