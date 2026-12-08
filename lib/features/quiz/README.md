# Member 2 - Milestone 1

This contribution adapts Member 2's screen layouts from the supplied complete
Quiz Arena project. It covers the Game Setup, Question, and Results & Review
screens for Requirement #1. It does not implement the whole team's milestone.

## Preview

From the project folder, with Flutter installed:

```powershell
flutter pub get
flutter run -t lib/main_member2.dart
```

Choose a light or dark theme from the preview menu, then open Solo Quiz,
Pass & Play, or Challenge a Friend. Select a category and press Start.
Pass & Play requires two to four distinct names and includes a handover view.
Challenge setup shows the friend's nickname field without sending a challenge.

The question screen demonstrates answer selection, feedback, 50/50, skip,
pause, read-aloud and microphone entry points. The countdown and score are
fixed sample displays. Voice buttons explain the intended interaction without
accessing a device microphone. View sample results opens a fixed five-question
review with summary cards or a pass-and-play ranking. These sample results are
independent of setup question count and answer selection. No history, XP,
scores, challenge or leaderboard data is saved or uploaded.

## Files and components

| File | Milestone 1 responsibility |
| --- | --- |
| `setup_screen.dart` | Search, category cards, difficulty and question-count segments, player names, opponent field, start action |
| `setup_view_model.dart` | Local selections and form state across rebuilds |
| `quiz_config.dart` | UI configuration passed from setup |
| `quiz_screen.dart` | Question card, progress, sample countdown and score, answers, lifelines, handover and quit dialog |
| `results_screen.dart` | Summary statistic cards, ranking rows, expandable answer review, replay and return actions |
| `preview/answer_widgets.dart` | Answer cards and countdown adapted from the complete project |
| `preview/preview_widgets.dart` | Content constraint, statistic tiles and visible voice controls |
| `preview/sample_results.dart` | Local sample data for reviewing the results layout |
| `preview/quiz_preview_theme.dart` | Complete-project Material 3 light/dark themes copied into the isolated feature preview |
| `../../main_member2.dart` | Separate preview entry point and navigation callbacks |

The setup uses a column on phones and side-by-side panels on tablets or
landscape. Answers use one column on phones and two columns on wide screens.
The shared breakpoint from the source is width >= 700 logical pixels or
landscape orientation. Both layouts scroll. Answer cards have flexible heights
so text can wrap. Colors, typography and spacing come from the preview theme.

The same setup element tree remains mounted when the layout changes; its
view model and text fields retain selections and input. Question selection,
lifeline and pause state live in the screen State rather than in build().
The sample countdown remains at 14 seconds across rotation. A real countdown
and its lifecycle handling belong to later gameplay implementation.

## Integration boundary

Other members' startup, auth, database, repositories, routing, shared theme
and existing screens are untouched. The current default app startup references
missing teammate files, so use the separate entry point for this contribution.
The preview theme is local support for displaying Member 2's screens; it does
not replace Member 1's shared theme. Theme persistence remains with the team's
existing settings work.

`SetupScreen` returns a configuration through `onStart`. `QuizScreen` exposes
`onResults`, and `ResultsScreen` exposes `onReplay` and `onSetup`. Member 1 can
connect these to the main router and replace the preview theme import with the
shared theme when the foundation is available. Real questions, scoring, timers,
speech, match persistence and cloud features remain later-milestone work.

## Verification

No Python test files or automated test suites were added. Static checks cover
relative-import resolution, balanced Dart delimiters, whitespace and change
scope. The installed SDK was located through the lab project configuration at
`C:\Users\Eng.Rowaida\Documents\Codex\tools\flutter`. Dart formatting
and scoped analysis passed with no issues. The web preview build passed.
Flutter reported WebAssembly dry-run warnings in the existing flutter_tts
dependency; the standard web build succeeded. Visual verification still needs
to be completed on a device or browser.

With a compatible Flutter SDK installed, run:

```powershell
dart format lib/main_member2.dart lib/features/quiz
dart analyze lib/main_member2.dart lib/features/quiz
flutter build web -t lib/main_member2.dart
```

For visual review, open all three screens in light and dark themes at phone
portrait, phone landscape and tablet sizes. Rotate after typing player names
and selecting answers; verify retained input, feedback and the sample timer.
Check the handover view, answer review expansion, replay reset, return to setup
and quit confirmation. Screenshots and submission report generation are outside
this code-only contribution.
