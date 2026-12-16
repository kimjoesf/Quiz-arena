import 'package:shared_preferences/shared_preferences.dart';

import '../data/datasources/pack_local_data_source.dart';
import '../data/mock/competition_mock_data.dart';
import '../data/repositories/challenge_repository.dart';
import '../data/repositories/leaderboard_repository.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/pack_repository.dart';
import '../data/repositories/settings_repository.dart';
import 'database/app_database.dart';
import 'preview/milestone_match_repository.dart';

// MS1 needs layouts and saved appearance settings, not cloud/database startup.
class AppDependencies {
  const AppDependencies({
    required this.settings,
    required this.matches,
    required this.packs,
    required this.challenges,
    required this.leaderboards,
  });

  final SettingsRepository settings;
  final MatchRepository matches;
  final PackRepository packs;
  final ChallengeRepository challenges;
  final LeaderboardRepository leaderboards;

  static Future<AppDependencies> create() async => AppDependencies(
    settings: _MilestoneSettings(await SharedPreferences.getInstance()),
    matches: MilestoneMatchRepository(),
    challenges: ChallengeRepository(),
    leaderboards: LeaderboardRepository(),
    // Question packs are saved for real, so they need the database.
    packs: PackRepository(PackLocalDataSource(await AppDatabase.open())),
  );
}

// A preview identity without overwriting any saved account or guest flag.
class _MilestoneSettings extends SettingsRepository {
  _MilestoneSettings(super.prefs);
  @override
  String get currentPlayerId => MockCompetitionData.currentPlayerId;
  @override
  bool get isGuest => true;
}
