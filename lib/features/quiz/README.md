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

Solo, pack, daily and challenge results use the existing match transaction;
signed-in players get the existing upload-queue row, guests do not. Repeated
Finish taps share the save and do not create another match. Failed saves remain
on the final question for retry. Existing XP, levels and streak values are
preserved; the team's progression module does not supply those rules yet, so
results display '-' for XP rather than inventing an award.

Daily setup uses the date and a sorted category list, medium difficulty and ten
questions. It checks existing local daily completion before loading and saving,
rejects expired runs at midnight and disables replay. The shared competition
module can replace this rotation when its daily policy is supplied.

Challenges serialize the exact Question list including option order and the
correct index. Newly created challenges load that set once. Gameplay rejects
missing payloads, declined/expired challenges and already completed attempts.
The first result goes through the existing ChallengeRepository.recordAttempt.
Old mock challenges without playable questions stay visible but cannot be played.

## Team integration boundaries

QuizQuestionRepository is a small gameplay adapter to the single configured
OtdbApi/Dio client. It validates the returned question list. Category caching
continues to use the existing CategoryRepository. General offline question
caching/no-repeat policy is still a content-pipeline dependency; locally saved
packs play without making an API request.

The challenge repository remains the team's in-memory implementation. Exact
payloads and result submission are integrated, but cross-device Firestore
challenge synchronization is not implemented by this contribution. Pending
score upload, progression, notifications and cloud pack wiring remain with
those existing team features. Player and PlayerProfile are not globally merged;
the save adapter obtains the current local Player before saving.

## Verification

`test/quiz/` contains Dart tests for scoring bounds, transitions, lifelines,
question validation, pause/timeout, handovers, daily setup/completion, real
transactional saves, guest behavior, challenge payloads/first-attempt rules,
voice ambiguity and responsive widget completion. No Python tests are added.

```powershell
flutter test
flutter analyze --no-fatal-infos
flutter build apk --debug
```

Device checks: start from shared main.dart; play a quiz, rotate after selecting
an answer, pause/background/resume, use both lifelines, finish, review and replay.
Check History/Profile, both themes, a local pack and all pass-and-play handovers.
Enable voice answers/read-aloud in Settings; test permissions denied, unavailable
recognition, A-D/ordinal/text answers and cancellation when leaving a question.
Speech availability and language support depend on the device's installed services.

Verified on this branch: `dart analyze lib test/quiz` reports no issues; the
full suite passes 121 tests. The downloaded-pack screen suite and voice-answer
widget flow were rechecked after final integration changes. An Android x64
debug APK builds successfully from the shared `lib/main.dart`. Actual microphone
recognition and TTS output still require a device with the appropriate services.
