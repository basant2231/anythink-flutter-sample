import 'package:bloc/bloc.dart';

import '../../domain/failure.dart';
import '../../domain/notes_repository.dart';
import 'notes_state.dart';

/// Owns the list screen's state. No widget formats, filters or fetches.
class NotesCubit extends Cubit<NotesState> {
  NotesCubit(this._repository) : super(const NotesInitial());

  final NotesRepository _repository;

  Future<void> load() async {
    emit(const NotesLoading());
    try {
      final page = await _repository.fetchNotes();
      if (isClosed) return;
      emit(page.notes.isEmpty ? const NotesEmpty() : NotesLoaded(page.notes));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(NotesError(failure));
    }
  }
}
