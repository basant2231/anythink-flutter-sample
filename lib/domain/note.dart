/// A note as the app understands it: plain text, not the API's JSON and not
/// the HTML the dashboard's editor stores.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.topic,
    required this.updatedAt,
  });

  final int id;
  final String title;

  /// Already stripped of markup by the data layer.
  final String body;

  /// Null when the note has no topic.
  final String? topic;

  final DateTime updatedAt;
}
