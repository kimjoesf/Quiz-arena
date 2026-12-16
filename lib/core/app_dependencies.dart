import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

<<<<<<< HEAD
import '../data/datasources/category_local_data_source.dart';
import '../data/datasources/firebase_auth_source.dart';
import '../data/datasources/firestore_data_source.dart';
import '../data/datasources/match_local_data_source.dart';
import '../data/datasources/otdb_api.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/category_repository.dart';
=======
import '../data/datasources/pack_local_data_source.dart';
import '../data/mock/competition_mock_data.dart';
>>>>>>> origin/main
import '../data/repositories/challenge_repository.dart';
import '../data/repositories/leaderboard_repository.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/pack_repository.dart';
import '../data/repositories/settings_repository.dart';
<<<<<<< HEAD
import '../firebase_options.dart';
import 'config/env.dart';
import 'database/app_database.dart';
import 'network/dio_client.dart';
=======
import 'database/app_database.dart';
import 'preview/milestone_match_repository.dart';
>>>>>>> origin/main

// Creates every repository once at app start and connects it to its
// data sources: SQLite (encrypted), Open Trivia DB (Dio) and Firebase.
class AppDependencies {
  const AppDependencies({
    required this.settings,
    required this.matches,
<<<<<<< HEAD
    required this.auth,
    required this.categories,
=======
    required this.packs,
>>>>>>> origin/main
    required this.challenges,
    required this.leaderboards,
  });

  final SettingsRepository settings;
  final MatchRepository matches;
<<<<<<< HEAD
  final AuthRepository auth;
  final CategoryRepository categories;
  final ChallengeRepository challenges;
  final LeaderboardRepository leaderboards;

  static Future<AppDependencies> create() async {
    final settings = SettingsRepository(await SharedPreferences.getInstance());
    final db = await AppDatabase.open();
    final local = MatchLocalDataSource(db);
    final dio = buildDioClient(Env.fromDefine());
    final firebaseReady = await _startFirebase();
=======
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
>>>>>>> origin/main

    return AppDependencies(
      settings: settings,
      matches: MatchRepository(local),
      auth: AuthRepository(
        authSource: firebaseReady ? FirebaseAuthSource() : null,
        cloudData: firebaseReady ? FirestoreDataSource() : null,
        local: local,
        settings: settings,
      ),
      categories: CategoryRepository(OtdbApi(dio), CategoryLocalDataSource(db)),
      // Member 4's competition screens still use their sample data.
      challenges: ChallengeRepository(),
      leaderboards: LeaderboardRepository(),
    );
  }

  // Without Firebase the app still works in guest mode.
  static Future<bool> _startFirebase() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return true;
    } on Exception catch (e) {
      debugPrint('Firebase is not available: $e');
      return false;
    }
  }
}
