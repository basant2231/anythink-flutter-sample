# anythink_notes

A small Flutter app that signs a user in to an Anythink project and reads the
`notes` entity over the instant REST API. It was built against a live free
project (`basant-notes`, org `98128409`) with four records in it.

## What it does

- Sign in with email and password against `POST /auth/v1/token`.
- Read `GET /entities/notes/items?page=1&pageSize=25&sortBy=updated_at` as the
  signed-in user, with the bearer token in the header.
- Show a list with loading, empty, error and loaded states, and a detail screen.
- Repair one expired access token: a single 401 triggers one refresh, then the
  request is retried once.

## Structure

```
lib/
  core/config.dart            base URL and project id (--dart-define, with defaults)
  domain/                     what the app means by a note, a failure, a repository
    note.dart
    failure.dart              sealed: network, timeout, unauthorized, forbidden, server, unknown
    notes_repository.dart     the interface the presentation depends on
  data/                       the only layer that knows about HTTP
    anythink_client.dart      two Dio instances: auth (no interceptor) and data (auth + retry)
    auth_api.dart             /auth/v1/token and /auth/v1/refresh
    auth_interceptor.dart     bearer header, single-flight refresh, retry once, 403 is final
    failure_mapper.dart       DioException -> Failure, in one place
    note_dto.dart             JSON -> Note, including stripping the editor's HTML
    notes_repository_impl.dart
    session.dart              Session + in-memory TokenStore
  presentation/
    sign_in/                  SignInCubit + page
    notes/                    NotesCubit + states + list page + detail page
    format.dart               date and subtitle formatting, out of build methods
  di.dart                     explicit wiring, no container
```

Three layers, one direction: widgets talk to cubits, cubits talk to
`NotesRepository`, and only `data/` imports Dio. A `DioException` never leaves
`data/`, so the UI handles a `Failure` with a sentence in it rather than a
status code.

## Trade-offs, and what was deliberately left out

- **Refresh tokens live in memory.** A shipping app would put them in the
  platform keystore and restore the session on launch. That is one dependency
  and a platform channel, and it earns nothing in a sample this size.
- **No code generation.** Hand-written `fromJson` and a plain sealed `Failure`
  class keep the whole thing readable without a build step. freezed and
  json_serializable would be right at ten models, not one.
- **No pagination UI.** The API pages (`has_next_page` is mapped), the list
  asks for the first 25 records and stops. Infinite scroll is a product
  decision, not a sample one.
- **Plain text bodies.** The dashboard's body field stores HTML (`<p>…</p>`),
  so `NoteDto` strips it. A rich-text renderer is out of scope.
- **No offline cache.** A request that fails shows a failure with a retry
  button; nothing is served from disk.
- **No sign-up screen.** The account is created once, and the app signs in.

## Running it

```bash
flutter pub get
flutter run
```

The defaults point at the sample project. To point it at your own project,
pass both values from your dashboard address:

```bash
flutter run \
  --dart-define=ANYTHINK_BASE_URL=https://api.uk01-lon.anythink.cloud \
  --dart-define=ANYTHINK_PROJECT_ID=98128409
```

The account has to exist in that project and hold `notes:read`. In the
dashboard: Settings → Users → Add user, then Roles & Permissions → the role →
tick `notes:read`.

## How this was verified

- `flutter analyze`: no errors, no warnings. Five info notices, all the same
  one: Flutter 3.50 deprecates `package:flutter/material.dart` in favour of
  `material_ui`. Left as is so the project still builds on older Flutter.
- `flutter test`: 12 tests, all passing.
- Run for real, against the live project, in a headless Chrome driving the web
  build: sign in (`POST /auth/v1/token` 200), list (`GET /entities/notes/items`
  200, four records rendered), open a record, force a network failure (the
  screen shows "Could not load notes" and a Try again button), retry (200, list
  back), then force an expired token (401, one `POST /auth/v1/refresh` 200, one
  retry, list back).
- Empty state seen for real: the four records were deleted, the app rendered
  "No notes yet" with no retry button, then the records were put back through
  the bulk endpoint (new ids, same content).
- That run needs `--disable-web-security` in the browser: the API sends no CORS
  headers, which only matters for a web build. The app targets iOS and Android,
  where CORS does not apply.

## Tests

```bash
flutter test
```

Twelve tests, no network:

- `test/notes_repository_test.dart` runs the repository against a fake
  `HttpClientAdapter`: records are mapped and the HTML is stripped, a 500 is a
  `ServerFailure`, a timeout is a `TimeoutFailure`, and a 403 is not retried.
- `test/notes_cubit_test.dart` checks the state transitions (loading → loaded,
  empty, error) and the 401 path: two concurrent 401s share one refresh, both
  retry once, and the stored refresh token is replaced. A rejected refresh
  clears the session and surfaces `UnauthorizedFailure`.
- `test/notes_page_test.dart` pumps the real screen: it renders loaded notes,
  shows the failure and recovers when Try again is tapped, and says the project
  is empty instead of offering a retry. This is the test that would have caught
  the cubit being read from above its provider.

## API behaviour this was built against

Checked against the live project, not just the docs:

- `POST /org/{id}/auth/v1/token` → `200` with `access_token`, `refresh_token`,
  `expires_in: 1800`.
- `POST /org/{id}/auth/v1/refresh` with `{ "token": … }` → a new pair; reusing
  the same refresh token → `401 Invalid refresh token`, so the newest pair
  must always be stored.
- `GET /org/{id}/entities/notes/items` → `200` with `items`, `page`,
  `page_size`, `total_items`, `total_pages`, `has_next_page`,
  `has_previous_page`. Each record carries `id`, `created_at`, `updated_at`,
  `title`, `body`, `topic`, `__name` and `locked`.
- No token → `401` with an RFC 9457 problem body (`title`, `status`,
  `traceId`), which is why the failure mapper keeps the status, not the body.
- `body` comes back as HTML because the dashboard field is rich text.
