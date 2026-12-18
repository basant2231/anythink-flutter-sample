import 'package:flutter/material.dart';

import '../../domain/note.dart';
import '../format.dart';

class NoteDetailPage extends StatelessWidget {
  const NoteDetailPage({required this.note, super.key});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(note.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(formatUpdatedAt(note.updatedAt), style: text.bodySmall),
          if (note.topic != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text(note.topic!)),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            note.body.isEmpty ? 'This note has no body yet.' : note.body,
            style: text.bodyLarge,
          ),
        ],
      ),
    );
  }
}
