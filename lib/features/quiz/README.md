# Member 2 - Milestone 1

This contribution adapts Member 2's screen layouts from the supplied complete
Quiz Arena project. It covers the Game Setup, Question, and Results & Review
screens for Requirement #1. It does not implement the whole team's milestone.

## Preview

From the project folder, with Flutter installed:

```powershell
flutter pub get
flutter run
```

Open Home, choose Solo, Pass & Play, or Challenge a friend, select a category,
and press Start. Settings controls the shared saved light/dark/system theme.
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
| `../../core/theme/app_theme.dart` | Complete-project Material 3 light/dark themes copied into the isolated feature preview |
| `../../main.dart` | Shared application entry point |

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

`lib/main.dart` is the only entry point. The shared root provides the existing
Home, Profile and Settings view-models; the router connects them to setup,
question and results. `core/preview/milestone_match_repository.dart` supplies
read-only sample data through the existing match repository interface. It does
not open SQLite or overwrite the saved account identity. Theme preferences use
the existing SettingsRepository. Authentication, real questions, scoring,
timers, speech, cloud services and match writes remain later-milestone work.

No new test files were added. Existing tests had their outdated package imports
corrected to match the pubspec name. Run `flutter test` for that existing suite.
Run `dart analyze lib` and `flutter build web` to validate the shared entry point.

For visual review, open Home, Profile, Settings, setup, question and results in
both themes at phone, landscape and tablet sizes. Rotate after entering names
or selecting answers, check retained state, replay reset, return to setup and
quit confirmation. The displayed countdown remains a fixed sample.
