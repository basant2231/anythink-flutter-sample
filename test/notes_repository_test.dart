import 'package:anythink_notes/core/config.dart';
import 'package:anythink_notes/data/notes_repository_impl.dart';
import 'package:anythink_notes/domain/failure.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_adapter.dart';

const config = AnythinkConfig(baseUrl: 'https://api.test', projectId: '42');

Dio dioWith(FakeAdapter adapter) {
  return Dio(
    BaseOptions(
      baseUrl: config.orgUrl,
      validateStatus: (status) => status != null && status < 400,
    ),
  )..httpClientAdapter = adapter;
}

void main() {
  test('maps a page of records to notes and strips the editor HTML', () async {
    final adapter = FakeAdapter((options) async {
      return json(<String, Object?>{
        'items': <Object?>[
          <String, Object?>{
            'id': 7,
            'title': 'Single flight refresh',
            'body': '<p>One refresh, then retry once.</p>',
            'topic': 'dio',
            'updated_at': '2026-12-18T10:16:08.581139Z',
            'locked': false,
            '__name': 'Single flight refresh',
          },
          <String, Object?>{
            'id': 8,
            'title': 'No topic here',
            'body': '',
            'topic': '',
            'updated_at': '2026-12-18T10:16:09.000000Z',
          },
        ],
        'page': 1,
        'page_size': 25,
        'total_items': 2,
        'total_pages': 1,
        'has_next_page': false,
      }, 200);
    });

    final repository = AnythinkNotesRepository(
      dio: dioWith(adapter),
      config: config,
    );

    final page = await repository.fetchNotes();

    expect(adapter.requests.single.path, endsWith('/org/42/entities/notes/items'));
    expect(adapter.requests.single.queryParameters['sortBy'], 'updated_at');
    expect(adapter.requests.single.headers['Authorization'], isNull);
    expect(page.notes, hasLength(2));
    expect(page.totalItems, 2);
    expect(page.hasNextPage, isFalse);
    expect(page.notes.first.title, 'Single flight refresh');
    expect(page.notes.first.body, 'One refresh, then retry once.');
    expect(page.notes.first.topic, 'dio');
    expect(page.notes.last.topic, isNull);
    expect(page.notes.last.body, isEmpty);
  });

  test('a 500 becomes a ServerFailure, not a DioException', () async {
    final adapter = FakeAdapter((options) async => json({'title': 'boom'}, 500));
    final repository = AnythinkNotesRepository(
      dio: dioWith(adapter),
      config: config,
    );

    expect(repository.fetchNotes(), throwsA(isA<ServerFailure>()));
  });

  test('a timeout becomes a TimeoutFailure', () async {
    final adapter = FakeAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
    });
    final repository = AnythinkNotesRepository(
      dio: dioWith(adapter),
      config: config,
    );

    expect(repository.fetchNotes(), throwsA(isA<TimeoutFailure>()));
  });

  test('a 403 is final and never retried', () async {
    final adapter = FakeAdapter((options) async => json({}, 403));
    final repository = AnythinkNotesRepository(
      dio: dioWith(adapter),
      config: config,
    );

    await expectLater(
      repository.fetchNotes(),
      throwsA(isA<ForbiddenFailure>()),
    );
    expect(adapter.callsTo('/entities/notes/items'), 1);
  });
}
