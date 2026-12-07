# Quiz Arena

A Flutter quiz app. This README records what has been built so far.

## Status

### Done (Member 5: local data, Home, Profile, Settings)

**Local database** ([lib/core/database/app_database.dart](lib/core/database/app_database.dart))
- Encrypted SQLite database (`sqflite_sqlcipher`).
- The encryption key is generated at random on first launch and kept in secure storage (`flutter_secure_storage`). It never appears in the code.
- Foreign keys are on. There are 4 tables: `players`, `matches`, `match_answers` and `pending_scores`.

**Data layer** ([lib/data/](lib/data/))
- Models: `Player`, `MatchRecord`, `MatchAnswer` and `ProfileStats`.
- `MatchLocalDataSource` holds the SQL queries for players, matches, answers, stats, categories, the daily-quiz check and pending score uploads.
- `MatchRepository` sits on top of the data source. Its `saveMatch` writes a match, its answers and an upload row in one transaction. Guests get no upload row.
- `SettingsRepository` uses SharedPreferences to store the theme mode, the current player id, the guest flag and the on/off switches (`SettingKeys`).

**Screens** ([lib/features/](lib/features/)), each with its own `ChangeNotifier` view model (Provider)
- **Home**: the player, the 5 most recent matches and the number of pending uploads.
- **Profile**: a stats summary and the match history, which can be filtered by category.
- **Settings**: a light/dark/system theme picker, plus switches for read questions aloud, voice answers, daily reminder, challenge alerts and streak reminder.

**Routing constants** ([lib/core/routing/route_names.dart](lib/core/routing/route_names.dart)): `/setup`, `/pass-and-play`, `/arena` and `/packs`.

**Tests** ([test/member5/](test/member5/)): 10 tests in total. They use an in-memory database through `sqflite_common_ffi`.
- Database: saving a match, saving as a guest, rolling back a failed transaction, newest-first ordering, stats, and deletes cascading through the foreign key.
- Settings: the default theme and saving it, and the switches.
- View models: Home loading, and Profile loading and filtering.

### Temporary

[lib/main.dart](lib/main.dart) is temporary wiring that lets these screens run. It sets up the providers and Material 3 light and dark themes. Navigation uses a bottom bar on phones and a side rail on screens 600px or wider. Member 1 owns this file and will replace it; keep the Provider setup when merging.

### Not done yet

- Startup, auth and real navigation (Member 1). The player id is currently hardcoded as `'guest'`.
- `go_router` and `fl_chart` are added as dependencies but not used yet.
- Screens for the routes in `RouteNames` (setup, pass-and-play, arena, packs).
- Uploading pending scores to a server.

## Running

```bash
flutter pub get
flutter run
flutter test
```
