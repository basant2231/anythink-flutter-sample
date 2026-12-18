import 'package:dio/dio.dart';

import '../core/config.dart';
import '../domain/failure.dart';
import '../domain/notes_repository.dart';
import 'failure_mapper.dart';
import 'note_dto.dart';

/// Reads the `notes` entity over the instant REST API.
///
/// One endpoint, one page at a time:
///   GET /org/{project_id}/entities/notes/items?page=1&pageSize=25
/// The response wraps the records: {items, page, page_size, total_items,
/// total_pages, has_next_page, ...}.
class AnythinkNotesRepository implements NotesRepository {
  AnythinkNotesRepository({required Dio dio, required AnythinkConfig config})
      : _dio = dio,
        _config = config;

  final Dio _dio;
  final AnythinkConfig _config;

  @override
  Future<NotesResult> fetchNotes({int page = 1, int pageSize = 25}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '${_config.orgUrl}/entities/notes/items',
        queryParameters: <String, Object>{
          'page': page,
          'pageSize': pageSize,
          'sortBy': 'updated_at',
          'sortDirection': 'desc',
        },
      );

      final data = response.data;
      if (data == null) {
        throw const ServerFailure('Anythink returned an empty body.');
      }

      final items = (data['items'] as List<dynamic>? ?? const <dynamic>[])
          .cast<Map<String, dynamic>>();
      final notes = items
          .map(NoteDto.fromJson)
          .map((dto) => dto.toDomain())
          .toList(growable: false);

      return NotesResult(
        notes: notes,
        totalItems: data['total_items'] as int? ?? notes.length,
        hasNextPage: data['has_next_page'] as bool? ?? false,
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    } on TypeError {
      throw const UnknownFailure('A note came back in a shape the app does not expect.');
    }
  }
}
