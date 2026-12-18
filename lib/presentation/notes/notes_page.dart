import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/note.dart';
import '../format.dart';
import 'note_detail_page.dart';
import 'notes_cubit.dart';
import 'notes_state.dart';

/// The list screen.
///
/// It takes a factory rather than a cubit so the provider below owns the
/// cubit's lifetime, and every lookup of it happens from a context underneath
/// the provider. Reading the cubit from this widget's own context would look
/// above the provider and fail at runtime.
class NotesPage extends StatelessWidget {
  const NotesPage({required this.createCubit, super.key});

  final NotesCubit Function() createCubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<NotesCubit>(
      create: (_) => createCubit()..load(),
      child: const _NotesView(),
    );
  }
}

class _NotesView extends StatelessWidget {
  const _NotesView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          IconButton(
            tooltip: 'Reload',
            onPressed: () => context.read<NotesCubit>().load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: BlocBuilder<NotesCubit, NotesState>(
        builder: (context, state) {
          return switch (state) {
            NotesInitial() || NotesLoading() =>
              const Center(child: CircularProgressIndicator()),
            NotesEmpty() => const _Message(
                icon: Icons.inbox_outlined,
                title: 'No notes yet',
                body:
                    'The project has no notes records for this account. Add one in the Anythink dashboard and pull to refresh.',
              ),
            NotesError(:final failure) => _Message(
                icon: Icons.cloud_off_outlined,
                title: 'Could not load notes',
                body: failure.message,
                onRetry: () => context.read<NotesCubit>().load(),
              ),
            NotesLoaded(:final notes) => _NotesList(notes: notes),
          };
        },
      ),
    );
  }
}

class _NotesList extends StatelessWidget {
  const _NotesList({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => context.read<NotesCubit>().load(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: notes.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final note = notes[index];
          return ListTile(
            title: Text(note.title),
            subtitle: Text(
              noteSubtitle(note),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: note.topic == null ? null : Chip(label: Text(note.topic!)),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NoteDetailPage(note: note),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String body;
  /// Null when there is nothing to retry, which is the empty case: the request
  /// worked, the project simply has no records.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
