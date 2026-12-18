/// Everything the app needs to know about the Anythink project it talks to.
///
/// Both values are compile-time constants so a reviewer can point the same
/// build at their own project without editing code:
///
///   flutter run --dart-define=ANYTHINK_BASE_URL=... --dart-define=ANYTHINK_PROJECT_ID=...
class AnythinkConfig {
  const AnythinkConfig({required this.baseUrl, required this.projectId});

  /// The API host of the project's region, without a trailing slash.
  final String baseUrl;

  /// The number after /org/ in the dashboard address.
  final String projectId;

  /// The org-scoped prefix every endpoint sits under.
  String get orgUrl => '$baseUrl/org/$projectId';

  static const AnythinkConfig fromEnvironment = AnythinkConfig(
    baseUrl: String.fromEnvironment(
      'ANYTHINK_BASE_URL',
      defaultValue: 'https://api.uk01-lon.anythink.cloud',
    ),
    projectId: String.fromEnvironment(
      'ANYTHINK_PROJECT_ID',
      defaultValue: '98128409',
    ),
  );
}
