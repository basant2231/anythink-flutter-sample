import 'package:anythink_notes/core/config.dart';
import 'package:anythink_notes/data/anythink_client.dart';
import 'package:anythink_notes/data/notes_repository_impl.dart';
import 'package:anythink_notes/data/session.dart';
import 'package:anythink_notes/domain/failure.dart';
import 'package:anythink_notes/domain/note.dart';
import 'package:anythink_notes/domain/notes_repository.dart';
import 'package:anythink_notes/presentation/notes/notes_cubit.dart';
import 'package:anythink_notes/presentation/notes/notes_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_adapter.dart';

const config = AnythinkConfig(baseUrl: 'https://api.test', projectId: '42');

Note note(int id) => Note(
      id: id,
      title: 'Note $id',
      body: 'Body $id',
      topic: 'dio',
      updatedAt: DateTime.utc(2026, 12, 18),
    );

/// Repository stub: the cubit never needs Dio to be tested.
class StubRepository implements NotesRepository {
  StubRepository(this._result);

  final Future<NotesResult> Function() _result;

  @override
  Future<NotesResult> fetchNotes({int page = 1, int pageSize = 25}) => _result();
}

Map<String, Object?> pageOf(List<Map<String, Object?>> items) {
  return <String, Object?>{
    'items': items,
    'page': 1,
    'page_size': 25,
    'total_items': items.length,
    'total_pages': 1,
    'has_next_page': false,
  };
}

Map<String, Object?> record(int id) => <String, Object?>{
      'id': id,
      'title': 'Note $id',
      'body': '<p>Body $id</p>',
      'topic': 'dio',
      'updated_at': '2026-12-18T10:16:08.581139Z',
    };

void main() {
  group('NotesCubit', () {
    test('goes Loading then Loaded', () async {
      final cubit = NotesCubit(
        StubRepository(
          () async => NotesResult(
            notes: <Note>[note(1), note(2)],
            totalItems: 2,
            hasNextPage: false,
          ),
        ),
      );

      final states = <NotesState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states.first, isA<NotesLoading>());
      expect(states.last, isA<NotesLoaded>());
      expect((states.last as NotesLoaded).notes, hasLength(2));
    });

    test('an empty page is Empty, not Error', () async {
      final cubit = NotesCubit(
        StubRepository(
          () async => const NotesResult(
            notes: <Note>[],
            totalItems: 0,
            hasNextPage: false,
          ),
        ),
      );

      final states = <NotesState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states.last, isA<NotesEmpty>());
    });

    test('a failure becomes NotesError carrying the typed failure', () async {
      final cubit = NotesCubit(
        StubRepository(() async => throw const ServerFailure()),
      );

      final states = <NotesState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states.last, isA<NotesError>());
      expect((states.last as NotesError).failure, isA<ServerFailure>());
    });
  });

  group('401 repair', () {
    test('one refresh serves two concurrent 401s, then both retry once',
        () async {
      final adapter = FakeAdapter((options) async {
        if (options.path.contains('/auth/v1/refresh')) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return json(<String, Object?>{
            'access_token': 'new-access',
            'refresh_token': 'new-refresh',
            'expires_in': 1800,
          }, 200);
        }
        final isFirstAttempt = options.headers['Authorization'] == 'Bearer old';
        if (isFirstAttempt) {
          return json(<String, Object?>{'title': 'Unauthorized'}, 401);
        }
        return json(pageOf(<Map<String, Object?>>[record(1), record(2)]), 200);
      });

      final tokenStore = TokenStore()
        ..save(Session(
          accessToken: 'old',
          refreshToken: 'old-refresh',
          expiresAt: DateTime.now().add(const Duration(minutes: 30)),
        ));

      final client = AnythinkClient(config: config, tokenStore: tokenStore);
      client.dataDio.httpClientAdapter = adapter;
      client.authDio.httpClientAdapter = adapter;

      final repository = AnythinkNotesRepository(
        dio: client.dataDio,
        config: config,
      );

      final results = await Future.wait(<Future<NotesResult>>[
        repository.fetchNotes(),
        repository.fetchNotes(),
      ]);

      expect(results.every((page) => page.notes.length == 2), isTrue);
      expect(adapter.callsTo('/auth/v1/refresh'), 1);
      expect(tokenStore.session?.accessToken, 'new-access');
      expect(tokenStore.session?.refreshToken, 'new-refresh');
    });

    test('a rejected refresh clears the session and surfaces Unauthorized',
        () async {
      final adapter = FakeAdapter((options) async {
        if (options.path.contains('/auth/v1/refresh')) {
          return json({'title': 'Invalid refresh token'}, 401);
        }
        return json(<String, Object?>{'title': 'Unauthorized'}, 401);
      });

      final tokenStore = TokenStore()
        ..save(Session(
          accessToken: 'old',
          refreshToken: 'revoked',
          expiresAt: DateTime.now().add(const Duration(minutes: 30)),
        ));

      final client = AnythinkClient(config: config, tokenStore: tokenStore);
      client.dataDio.httpClientAdapter = adapter;
      client.authDio.httpClientAdapter = adapter;

      final repository = AnythinkNotesRepository(
        dio: client.dataDio,
        config: config,
      );

      await expectLater(
        repository.fetchNotes(),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(tokenStore.isSignedIn, isFalse);
      expect(adapter.callsTo('/entities/notes/items'), 1);
      expect(adapter.callsTo('/auth/v1/refresh'), 1);
    });
  });
}
