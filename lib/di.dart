import 'core/config.dart';
import 'data/anythink_client.dart';
import 'data/auth_api.dart';
import 'data/notes_repository_impl.dart';
import 'data/session.dart';
import 'domain/notes_repository.dart';

/// Explicit dependency graph. One place builds the objects, everything else
/// receives them through a constructor, which keeps tests free of a container.
class AppDependencies {
  AppDependencies({required this.config, required this.client})
      : tokenStore = client.tokenStore,
        authApi = client.authApi,
        notesRepository = AnythinkNotesRepository(
          dio: client.dataDio,
          config: config,
        );

  factory AppDependencies.production() {
    const config = AnythinkConfig.fromEnvironment;
    final tokenStore = TokenStore();
    final client = AnythinkClient(config: config, tokenStore: tokenStore);
    return AppDependencies(config: config, client: client);
  }

  final AnythinkConfig config;
  final AnythinkClient client;
  final TokenStore tokenStore;
  final AuthApi authApi;
  final NotesRepository notesRepository;
}
