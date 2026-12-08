import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/datasources/cloud_data_source.dart';
import '../data/datasources/firebase_auth_source.dart';
import '../data/datasources/firestore_data_source.dart';
import '../data/datasources/match_local_data_source.dart';
import '../data/datasources/otdb_api.dart';
import '../data/datasources/question_local_data_source.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/challenge_repository.dart';
import '../data/repositories/leaderboard_repository.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/pack_repository.dart';
import '../data/repositories/question_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../firebase_options.dart';
import 'config/env.dart';
import 'database/app_database.dart';
import 'network/dio_client.dart';
import 'services/challenge_watcher.dart';
import 'services/notification_service.dart';
import 'services/speech_service.dart';
import 'services/sync_service.dart';

// Creates the repositories and services once when the app starts.
// Provider passes them to the screens .
class AppDependencies {
  AppDependencies({
    required this.settings,
    required this.auth,
    required this.questions,
    required this.matches,
    required this.packs,
    required this.challenges,
    required this.leaderboards,
    required this.sync,
    required this.speech,
    required this.notifications,
    required this.challengeWatcher,
  });

  final SettingsRepository settings;
  final AuthRepository auth;
  final QuestionRepository questions;
  final MatchRepository matches;
  final PackRepository packs;
  final ChallengeRepository challenges;
  final LeaderboardRepository leaderboards;
  final SyncService sync;
  final SpeechService speech;
  final NotificationService notifications;
  final ChallengeWatcher challengeWatcher;

  // Creates the real implementations used by the app.
  static Future<AppDependencies> create() async {
    final prefs = await SharedPreferences.getInstance();
    final database = await AppDatabase.open();
    final settings = SettingsRepository(prefs);

    final cloudReady = await _initFirebase();
    final CloudDataSource? cloud = cloudReady ? FirestoreDataSource() : null;
    final authSource = cloudReady ? FirebaseAuthSource() : null;

    final questionLocal = QuestionLocalDataSource(database.db);
    final matchLocal = MatchLocalDataSource(database.db);
    final env = Env.current;
    final dio = buildDioClient(env);
    final api = OtdbApi(dio);
    final questions = QuestionRepository(api, questionLocal);
    final challenges = ChallengeRepository(cloud, questions);
    final notifications = NotificationService();

    final connectivity = Connectivity();
    bool isOnline(List<ConnectivityResult> r) =>
        !r.contains(ConnectivityResult.none);
    final sync = SyncService(
      local: matchLocal,
      cloud: cloud,
      onlineChanges: connectivity.onConnectivityChanged.map(isOnline),
      initiallyOnline: isOnline(await connectivity.checkConnectivity()),
    );

    return AppDependencies(
      settings: settings,
      auth: AuthRepository(
        authSource: authSource,
        cloudData: cloud,
        local: matchLocal,
        settings: settings,
      ),
      questions: questions,
      matches: MatchRepository(matchLocal),
      packs: PackRepository(questionLocal, cloud),
      challenges: challenges,
      leaderboards: LeaderboardRepository(cloud),
      sync: sync,
      speech: DeviceSpeechService(),
      notifications: notifications,
      challengeWatcher: ChallengeWatcher(challenges, settings, notifications),
    );
  }

  // Firebase is optional at run time: with placeholder options the app still
  // works in guest/offline mode.
  static Future<bool> _initFirebase() async {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.apiKey == 'placeholder') return false;
    try {
      await Firebase.initializeApp(options: options);
      return true;
    } catch (error) {
      debugPrint('Firebase initialization failed: $error');
      return false;
    }
  }
}
