import 'package:bloc/bloc.dart';

import '../../data/auth_api.dart';
import '../../data/session.dart';
import '../../domain/failure.dart';
import 'sign_in_state.dart';

class SignInCubit extends Cubit<SignInState> {
  SignInCubit({required AuthApi authApi, required TokenStore tokenStore})
      : _authApi = authApi,
        _tokenStore = tokenStore,
        super(const SignInIdle());

  final AuthApi _authApi;
  final TokenStore _tokenStore;

  Future<void> signIn({required String email, required String password}) async {
    if (email.trim().isEmpty || password.isEmpty) {
      emit(const SignInFailed(
        UnknownFailure('Enter the account email and password.'),
      ));
      return;
    }

    emit(const SignInSubmitting());
    try {
      final session = await _authApi.signIn(
        email: email.trim(),
        password: password,
      );
      _tokenStore.save(session);
      if (isClosed) return;
      emit(const SignInSucceeded());
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(SignInFailed(failure));
    }
  }
}
