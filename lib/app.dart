import 'package:flutter/material.dart';

import 'di.dart';
import 'presentation/notes/notes_cubit.dart';
import 'presentation/notes/notes_page.dart';
import 'presentation/sign_in/sign_in_cubit.dart';
import 'presentation/sign_in/sign_in_page.dart';

class AnythinkNotesApp extends StatelessWidget {
  const AnythinkNotesApp({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Anythink notes',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF6B4EFF),
        useMaterial3: true,
      ),
      home: _Root(dependencies: dependencies),
    );
  }
}

/// Swaps the sign-in screen for the list once a session exists.
///
/// The transition is a state change here rather than a Navigator push, so
/// there is no route back to a sign-in form for a session that is already
/// open, and no context juggling between the two.
class _Root extends StatefulWidget {
  const _Root({required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  bool _signedIn = false;

  @override
  Widget build(BuildContext context) {
    if (!_signedIn) {
      return SignInPage(
        cubit: SignInCubit(
          authApi: widget.dependencies.authApi,
          tokenStore: widget.dependencies.tokenStore,
        ),
        onSignedIn: () => setState(() => _signedIn = true),
      );
    }
    return NotesPage(
      createCubit: () => NotesCubit(widget.dependencies.notesRepository),
    );
  }
}
