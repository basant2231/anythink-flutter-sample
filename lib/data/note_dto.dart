import '../domain/note.dart';

/// The wire shape of one record from `GET /entities/notes/items`.
///
/// Mapping lives here, so a change in Anythink's response stops at the data
/// layer instead of reaching widgets.
class NoteDto {
  const NoteDto({
    required this.id,
    required this.title,
    required this.body,
    required this.topic,
    required this.updatedAt,
  });

  factory NoteDto.fromJson(Map<String, dynamic> json) {
    return NoteDto(
      id: json['id'] as int,
      title: (json['title'] as String?)?.trim() ?? '',
      body: _plainText(json['body'] as String?),
      topic: _nullIfEmpty(json['topic'] as String?),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '')?.toLocal() ??
              DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final int id;
  final String title;
  final String body;
  final String? topic;
  final DateTime updatedAt;

  Note toDomain() => Note(
        id: id,
        title: title.isEmpty ? 'Untitled note' : title,
        body: body,
        topic: topic,
        updatedAt: updatedAt,
      );

  static String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// The dashboard's rich-text field stores HTML, so `body` arrives as
  /// `<p>…</p>`. The sample shows plain text; a rich-text view is out of scope.
  static String _plainText(String? html) {
    if (html == null || html.isEmpty) return '';
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
