import 'note.dart';

/// One page of notes plus the paging facts the list screen needs.
class NotesResult {
  const NotesResult({
    required this.notes,
    required this.totalItems,
    required this.hasNextPage,
  });

  final List<Note> notes;
  final int totalItems;
  final bool hasNextPage;
}

/// The presentation layer depends on this, never on Dio or on a URL.
///
/// Implementations throw [Failure] for anything that goes wrong, so callers
/// only ever handle typed failures.
abstract interface class NotesRepository {
  Future<NotesResult> fetchNotes({int page, int pageSize});
}
