import '../domain/note.dart';

/// Presentation formatting lives here, not inside build methods.
String formatUpdatedAt(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return 'Updated $day/$month/${local.year} at $hour:$minute';
}

/// One line of body under the title in the list.
String noteSubtitle(Note note) {
  final flat = note.body.replaceAll(RegExp(r'\s+'), ' ').trim();
  return flat.isEmpty ? 'No body' : flat;
}
