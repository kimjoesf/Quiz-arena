# Quiz gameplay

Run the shared application with `flutter run`. Home opens solo, daily and
pass-and-play setup. My packs has a Play pack action. Arena challenge detail
has Play challenge when an exact question payload is present.

## Code map

- `quiz_config.dart`: selected category, mode, difficulty and question count;
  optional pack/challenge questions and the daily date.
- `setup_view_model.dart`: category loading, filtering, validation and fixed daily setup.
- `domain/game_rules.dart`, `scoring_service.dart`: 20 seconds, 100 base points,
  up to 100 time points and a streak bonus of 10 per prior correct answer,
  capped at 50. Wrong answers/timeouts score zero; skip preserves the streak.
- `domain/game_session.dart`: one player's question index, answers, streaks,
  setup/playing/finished states and once-per-run lifelines. 50/50 hides two wrong options.
- `quiz_view_model.dart`: loading, monotonic countdown, pause/resume, player
  handovers, result construction and coordination with the save adapter.
- `quiz_screen.dart`: responsive presentation and device speech controls;
  rotation retains the view model and lifecycle changes pause the countdown.
- `quiz_result.dart`, `results_screen.dart`: actual score, time and every answer;
  multiplayer ranking and a review selector for each player; fresh replay.
- `quiz_match_saver.dart`: converts results to the existing MatchRepository
  transaction, preserves a stable id for retry and refreshes local history.
- `core/services/speech_service.dart`, `domain/voice_parser.dart`: read-aloud,
  cancellable recognition and exact/ambiguous voice-answer matching.

The coding pattern follows the lecture/lab examples: simple classes and
methods, ChangeNotifier/Provider, async/await and short explanatory comments.
Widgets do not contain the scoring rules or direct Dio/SQLite calls.

## Modes and persistence

Pass-and-play gives every player the same question set and fresh lifelines.
Results sort by score, correct answers, then duration. Exact ties are displayed
as draws. Local multiplayer is not added to an account's match history.

### Saving and XP

Solo, pack, daily and accepted challenge results use the shared match
transaction. The quiz screen passes `Progression.applyQuizResult` to the
saver to update XP, level and the daily play streak. The XP tile shows the
difference between the new and previous totals. Without the callback, XP
stays unchanged and the tile displays N/A.

Signed-in matches enter the pending score queue. Guest games stay local.
The quiz screen asks the leaderboard repository to sync pending scores,
then refreshes Home and Profile. The shared SyncService also handles queued
scores at startup and when connectivity returns.

Daily setup uses the date and sorted category list, medium difficulty and
ten questions. It checks local daily completion before loading and saving
and rejects a game carried over from yesterday. Daily and challenge results
have no replay button.

### Friend challenges

The shared repository uses Firestore when Firebase is available and an
in-memory fallback otherwise. Each player receives the saved questions,
including their option order and correct indices.

1. Check eligibility before play and again before submission. Reject missing
   questions, declined or expired challenges and already completed attempts.
2. Wait for `ChallengeRepository.recordAttempt` to accept the attempt.
   Rejected attempts earn no XP, match history entry or queued score.
3. Save locally with a stable match ID. Repeated Finish taps share one save.
   If this write fails after acceptance, tap **Finish** again on the same
   screen. The saver remembers acceptance in `_challengeSubmitted` and
   retries only the local write.

This flag lives in memory for the current screen. Closing the screen or
restarting the app loses that state. If the server accepted an attempt but
the confirmation never arrived, the flag cannot establish acceptance.

### Question sources

`QuizQuestionRepository` validates questions fetched from the shared API.
Category caching uses the existing category repository. General offline API
question caching and repeat prevention remain a content dependency. Saved
packs can be played without an API request.

## Verification

Run these checks from the project root.

```powershell
flutter test test/quiz/save_match_test.dart
flutter test test/quiz
```

The save tests simulate a duplicate rejection and a local profile becoming
available after acceptance. They check XP, history, queued scores and the
number of submissions without contacting real accounts.

### Check from the UI

1. Sign in with a test account. Note its current XP and recent matches.
2. Open **Home > Challenge a friend > Challenge a friend**. Enter a different
   registered test nickname, choose five questions and tap **Send challenge**.
3. Open **Sent**, select the new entry and tap **Play challenge**. Finish it.
   Compare XP earned with the change in Profile and check for one new match.
4. Reopen the same challenge. The play button should be gone for that
   account. Its XP and history should stay unchanged.
5. For a duplicate check, open a new challenge on two emulators signed in as
   the same player. Start both rounds before finishing either. Finish on
   the first emulator, then the second. Only the first should earn rewards.

The UI cannot reliably simulate a local write failure after acceptance.
Use the retry test above for that case. Disconnecting the network tests a
different failure before the device can confirm submission.
