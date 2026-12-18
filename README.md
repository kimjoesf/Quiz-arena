# Quiz Arena

A Flutter quiz app with solo games, a daily challenge, pass-and-play, friend challenges, leaderboards and question packs that players make themselves. Questions come from the [Open Trivia Database](https://opentdb.com). Data is kept in an encrypted SQLite database on the phone, and accounts use Firebase.

This README records what is built so far and what is still missing.

## Running

```bash
flutter pub get
flutter run                          # dev build
flutter run --dart-define=ENV=prod   # prod build
flutter test
```

Run it on an Android emulator or a phone. The encrypted database does not work on web or Windows. If Firebase cannot start, the app still opens, but only guest mode is available.

To try only the packs screens: `flutter run -t lib/main_packs_preview.dart`.

## Project structure

```
lib/
  main.dart, app.dart      start-up, providers, themes, router
  core/                    database, network, routing, theme, config, errors, rules
  data/                    models, data sources (SQLite, API, Firebase), repositories
  domain/                  pure logic: validators, progression, voice parser
  features/                screens and their view models, one folder per feature
test/                      unit and widget tests, one folder per area
```

The app uses MVVM. Screens read `ChangeNotifier` view models through Provider, view models use repositories, and repositories pick the data source. [lib/core/app_dependencies.dart](lib/core/app_dependencies.dart) creates every repository once at start-up.

## What is done

### Start-up, login and navigation (Member 1)
- **Splash screen**: shown while the saved session is restored.
- **Login, register and password recovery** with Firebase Authentication. Nicknames must be 3 to 15 characters and unique. Players can also continue as a guest.
- **Router** ([app_router.dart](lib/core/routing/app_router.dart), `go_router`): signed-out players can only reach login, register and recover. Signed-in players and guests skip straight to Home.
- **Main shell** ([main_shell.dart](lib/features/shared/main_shell.dart)): a bottom bar on phones and a side rail on tablets and in landscape.
- **Themes**: shared Material 3 light and dark themes ([app_theme.dart](lib/core/theme/app_theme.dart)).
- The signed-in player is saved in the local database. Home, Profile and Packs reload after sign-in, sign-out or switching to guest mode.

### Network and the Open Trivia Database
- **Dio client** ([dio_client.dart](lib/core/network/dio_client.dart)) with 4 interceptors:
  - **Token**: gets an Open Trivia DB session token so questions don't repeat, and renews it when it expires.
  - **Retry**: waits at least 5 seconds between requests (the API's limit) and retries timeouts, lost connections and 5xx errors after 1 s, 2 s and 4 s.
  - **Logging**: dev builds only, with the token hidden.
  - **Error mapping**: turns errors into `AppException`s with messages the user can read.
- **Dev and prod config** ([env.dart](lib/core/config/env.dart)), chosen with `--dart-define=ENV=...`.
- **Categories**: Game Setup loads its categories from the API and keeps a copy in SQLite, so the list still works offline.
- `Question.fromOtdb` reads API questions, decodes their text and shuffles the correct answer's position.

### Local database (Member 5)
- **Encrypted SQLite** ([app_database.dart](lib/core/database/app_database.dart)) using `sqflite_sqlcipher`. The key is made at random on first launch and kept in secure storage, never in the code. Foreign keys are on.
- **Tables**: `players`, `matches`, `match_answers`, `pending_scores`, `categories`, `question_packs` and `pack_questions`.
- **Version 3.** Older databases are upgraded and keep their data. Version 2 existed in two forms, one with `categories` and one with the pack tables, and version 3 adds whichever is missing.
- `MatchRepository.saveMatch` writes a match, its answers and an upload-queue row in one transaction. Guests get no upload row.
- `SettingsRepository` stores the theme, the current player, the guest flag and the on/off switches in SharedPreferences.

### Home, Profile and Settings (Member 5)
- **Home**: daily challenge, streak, buttons for each game mode and the most recent games.
- **Profile**: XP, level, streaks, stat tiles, a chart of the last 10 scores (`fl_chart`), and match history that can be filtered by category.
- **Settings**: a light, dark or system theme picker, and switches for read questions aloud, voice answers, daily reminder, challenge alerts and streak reminder.

### Quiz screens (Member 2)
- **Game Setup**: category (from the API), difficulty and question count. Solo, daily, pass-and-play and friend setup can all be opened from Home.
- **Quiz**: repository-loaded questions, real countdown/scoring, streaks, 50/50 and skip.
- **Results**: actual answers, score/time, review, replay and transactional local saving.
- **Modes**: pass-and-play handovers/ranking, local pack play, daily completion checks and exact challenge payload integration.
- **Speech**: question/option read-aloud and voice answers through the existing audio settings.
- See [gameplay notes](lib/features/quiz/README.md) for tests and remaining team dependencies.

### Question packs (Member 3)
- **My packs**: create, edit, delete and share packs. One column of cards on phones, two on wide screens.
- **Pack editor**: title, description and questions, each with 4 options and one correct answer. Typed text is kept when the screen rotates.
- **Shared packs**: browse packs other players have shared and save them to use offline.
- Packs are saved in SQLite, each with its questions in one transaction.

### Competition (Member 4)
- **Rules** ([competition_rules.dart](lib/core/rules/competition_rules.dart)): the winner is decided by points, then by faster total time, otherwise it's a draw. Only the first completed attempt counts. Rankings go by points, then accuracy, then nickname.
- **Leaderboards**: a Global/Weekly switch, a top-3 podium, the ranked list, and a "Your rank" bar pinned at the bottom.
- **Arena challenges**: Received/Sent tabs, accept and decline, and a "Challenge a friend" sheet with validation. Phones open a challenge on its own screen; wide screens show the list and the detail side by side.
- **Challenge detail**: the head-to-head result and a breakdown question by question.
- Weekly leaderboard ids are ISO weeks, for example `2026-W51`.

### Firebase
- `FirestoreDataSource` has the cloud operations for profiles, unique nicknames, match uploads, leaderboards, challenges and shared question packs.
- Firebase errors are turned into `AppException`s ([cloud_guard.dart](lib/core/utils/cloud_guard.dart)).

### Voice
- `SpeechService` (speech to text) and `VoiceParser`, which turns a spoken phrase such as "open the leaderboard" into a screen route.

## Not done yet

- **General offline trivia cache**: gameplay consumes the configured API, while general question caching/no-repeat policy still needs the content pipeline. Stored packs can be played locally.
- **Uploading scores**: rows in `pending_scores` are created but never sent to Firestore.
- **Leaderboards and challenges** still use mock data (`MockCompetitionData`). Firestore support exists but isn't connected to them.
- **Pack sharing in the app**: `PackRepository` is created without a cloud source, so packs stay on the phone. Sharing works in tests with a fake cloud.
- **Voice commands across other main screens**: setup and quiz speech are connected; placing navigation voice controls on other feature screens remains separate integration work.
- **Notifications**: the reminder switches are saved, but `flutter_local_notifications` isn't used yet.
- **Progression**: the XP, level and streak rules aren't written yet ([progression.dart](lib/domain/progression.dart)).
- `Player` and `PlayerProfile` both model the player and should be merged.

## Tests

The existing team suites and gameplay suite contain 121 tests. The database tests use an in-memory or temporary database through `sqflite_common_ffi`.

| Folder | Tests | What they cover |
|---|---|---|
| [test/quiz/](test/quiz/) | 14 | Scoring, sessions, lifelines, timer, setup, actual saving, challenge payloads, voice and responsive completion |
| [test/member4/](test/member4/) | 40 | Competition rules, view models, and widgets on phone, tablet and dark theme |
| [test/member5/](test/member5/) | 13 | Saving matches, transactions, stats, cascade deletes, settings, Home and Profile view models |
| [test/network/](test/network/) | 6 | Dio interceptors and the env config |
| [test/packs/](test/packs/) | 48 | Pack database and upgrades, repository, sharing with a fake cloud, view models, screens, question parsing |
