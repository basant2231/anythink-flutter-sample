import '../../domain/failure.dart';

sealed class SignInState {
  const SignInState();
}

final class SignInIdle extends SignInState {
  const SignInIdle();
}

final class SignInSubmitting extends SignInState {
  const SignInSubmitting();
}

final class SignInFailed extends SignInState {
  const SignInFailed(this.failure);
  final Failure failure;
}

final class SignInSucceeded extends SignInState {
  const SignInSucceeded();
}
