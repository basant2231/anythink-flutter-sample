import 'package:anythink_notes/domain/failure.dart';
import 'package:anythink_notes/domain/note.dart';
import 'package:anythink_notes/domain/notes_repository.dart'
    show NotesRepository, NotesResult;
import 'package:anythink_notes/presentation/notes/notes_cubit.dart';
import 'package:anythink_notes/presentation/notes/notes_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Note note(int id) => Note(
      id: id,
      title: 'Note $id',
      body: 'Body $id',
      topic: 'dio',
      updatedAt: DateTime.utc(2026, 12, 18),
    );

/// Answers with whatever the test queues up, in order.
class QueueRepository implements NotesRepository {
  QueueRepository(this._answers);

  final List<Object> _answers;
  int calls = 0;

  @override
  Future<NotesResult> fetchNotes({int page = 1, int pageSize = 25}) async {
    final answer = _answers[calls.clamp(0, _answers.length - 1)];
    calls++;
    if (answer is Failure) throw answer;
    return answer as NotesResult;
  }
}

Widget wrap(NotesRepository repository) {
  return MaterialApp(
    home: NotesPage(createCubit: () => NotesCubit(repository)),
  );
}

void main() {
  testWidgets('renders the notes it loads', (tester) async {
    await tester.pumpWidget(
      wrap(
        QueueRepository(<Object>[
          pageOf(<Note>[note(1), note(2)]),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Note 1'), findsOneWidget);
    expect(find.text('Note 2'), findsOneWidget);
    expect(find.text('Body 1'), findsOneWidget);
  });

  testWidgets('shows the failure and recovers when Try again is tapped',
      (tester) async {
    final repository = QueueRepository(<Object>[
      const ServerFailure(),
      pageOf(<Note>[note(3)]),
    ]);

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    expect(find.text('Could not load notes'), findsOneWidget);
    expect(find.textContaining('Anythink returned an error'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load notes'), findsNothing);
    expect(find.text('Note 3'), findsOneWidget);
    expect(repository.calls, 2);
  });

  testWidgets('an empty project says so instead of offering a retry',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        QueueRepository(<Object>[
          pageOf(const <Note>[]),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No notes yet'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });
}

NotesResult pageOf(List<Note> notes) => NotesResult(
      notes: notes,
      totalItems: notes.length,
      hasNextPage: false,
    );
