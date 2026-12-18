import '../../domain/failure.dart';
import '../../domain/note.dart';

/// Every state the list screen can be in. Sealed, so a switch over it is
/// exhaustive and a forgotten state is a compile error.
sealed class NotesState {
  const NotesState();
}

final class NotesInitial extends NotesState {
  const NotesInitial();
}

final class NotesLoading extends NotesState {
  const NotesLoading();
}

final class NotesLoaded extends NotesState {
  const NotesLoaded(this.notes);
  final List<Note> notes;
}

/// A 200 with nothing in it. Deliberately not an error: there is nothing to
/// retry and the screen should say so.
final class NotesEmpty extends NotesState {
  const NotesEmpty();
}

final class NotesError extends NotesState {
  const NotesError(this.failure);
  final Failure failure;
}
