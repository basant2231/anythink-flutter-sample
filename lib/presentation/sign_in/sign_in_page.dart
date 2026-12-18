import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'sign_in_cubit.dart';
import 'sign_in_state.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({required this.cubit, required this.onSignedIn, super.key});

  final SignInCubit cubit;
  final VoidCallback onSignedIn;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignInCubit>(
      create: (_) => cubit,
      child: _SignInView(onSignedIn: onSignedIn),
    );
  }
}

class _SignInView extends StatefulWidget {
  const _SignInView({required this.onSignedIn});

  final VoidCallback onSignedIn;

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in to Anythink')),
      body: BlocConsumer<SignInCubit, SignInState>(
        listener: (context, state) {
          if (state is SignInSucceeded) widget.onSignedIn();
        },
        builder: (context, state) {
          final busy = state is SignInSubmitting;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'This sample signs in to a real Anythink project and reads the notes entity over its REST API.',
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                enabled: !busy,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              if (state is SignInFailed) ...[
                const SizedBox(height: 12),
                Text(
                  state.failure.message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: busy
                    ? null
                    : () => context.read<SignInCubit>().signIn(
                          email: _email.text,
                          password: _password.text,
                        ),
                child: busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Sign in'),
              ),
            ],
          );
        },
      ),
    );
  }
}
