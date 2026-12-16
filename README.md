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

**Tests** ([test/member5/](test/member5/)): 12 tests in total. They use an in-memory database through `sqflite_common_ffi`.
- Database: saving a match, saving as a guest, rolling back a failed transaction, newest-first ordering, stats, and deletes cascading through the foreign key.
- Settings: the default theme and saving it, and the switches.
- View models: Home loading, and Profile loading and filtering.

### Done (Member 4: competition, MS1 layout with mock data)

**Rules** ([lib/core/rules/competition_rules.dart](lib/core/rules/competition_rules.dart))
- `ChallengeRules`: winner (points first, then faster total time, otherwise a draw), first-completed-attempt rule, nickname (3 to 15 characters) and question count (5 to 50) validation.
- `LeaderboardRules`: ranking by points, then accuracy, then nickname.

**Data** ([lib/data/](lib/data/))
- Models: `LeaderboardEntry`, `RankedEntry`, `Challenge`, `ChallengeQuestion`.
- `LeaderboardRepository` and `ChallengeRepository` return mock data (`MockCompetitionData`) for MS1. Milestone 2 switches them to Firestore and SQLite.

**Screens** ([lib/features/competition/](lib/features/competition/))
- **Leaderboards**: Global/Weekly switch, top-3 podium, ranked list and a pinned "Your rank" bar. Side by side on screens 600px or wider.
- **Arena challenges**: Received/Sent switch, accept and decline, and a "Challenge a friend" sheet with validation. Master-detail on wide screens.
- **Challenge detail**: head-to-head result, winner, and a question-by-question breakdown.
- Routes are in `competitionRoutes()` ([competition_routes.dart](lib/features/competition/competition_routes.dart)). Member 1 adds them to the app router.

**Tests** ([test/member4/](test/member4/)): rules, view models, repository rules and widget tests for phone, tablet and dark theme.

### Milestone 1 integration

The shared `lib/main.dart` now opens Home, Profile and Settings, with quiz setup,
question and sample results connected through one router. Solo, daily,
pass-and-play and friend setup are reachable from Home. A question-packs notice
keeps the unfinished packs route reachable without importing missing files.

Both themes are shared through `core/theme/app_theme.dart`; Settings saves the
choice. Navigation uses a bottom bar on phones and a side rail on wide screens.
Home and Profile read sample data through their existing repository/view-model
interfaces. No database, authentication, cloud sync or real gameplay backend is
started for this UI milestone. Existing persistence code remains available for
later integration. Quiz scores, countdown and result review are sample displays.

The separate `main_member2.dart` preview has been removed. In Android Studio,
select the Android emulator and run `lib/main.dart` using the green Run button.

## Running

```bash
flutter pub get
flutter run
flutter test
```
