import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/datasources/category_local_data_source.dart';
import '../data/datasources/cloud_pack_source.dart';
import '../data/datasources/firebase_auth_source.dart';
import '../data/datasources/firestore_data_source.dart';
import '../data/datasources/match_local_data_source.dart';
import '../data/datasources/otdb_api.dart';
import '../data/datasources/pack_local_data_source.dart';
import '../data/datasources/question_local_data_source.dart';
import '../data/models/player_profile.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/challenge_repository.dart';
import '../data/repositories/leaderboard_repository.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/pack_repository.dart';
import '../data/repositories/quiz_question_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../features/competition/challenge_alert_watcher.dart';
import '../firebase_options.dart';
import 'config/env.dart';
import 'database/app_database.dart';
import 'errors/app_exception.dart';
import 'network/dio_client.dart';
import 'services/notification_service.dart';
import 'services/reminder_service.dart';
import 'services/speech_service.dart';
import 'services/sync_service.dart';

// Creates every repository once at app start and connects it to its
// data sources: SQLite (encrypted), Open Trivia DB (Dio) and Firebase.
class AppDependencies {
  const AppDependencies({
    required this.settings,
    required this.speech,
    required this.notifications,
    required this.reminders,
    required this.challengeAlerts,
    required this.activePlayer,
    required this.matches,
    required this.auth,
    required this.categories,
    required this.questions,
    required this.packs,
    required this.challenges,
    required this.leaderboards,
    required this.sync,
  });

  final SettingsRepository settings;
  final SpeechService speech;
  final NotificationService notifications;
  final ReminderService reminders;
  final ChallengeAlertWatcher challengeAlerts;
  final ValueNotifier<PlayerProfile?> activePlayer;
  final MatchRepository matches;
  final AuthRepository auth;
  final CategoryRepository categories;
  final QuizQuestionRepository questions;
  final PackRepository packs;
  final ChallengeRepository challenges;
  final LeaderboardRepository leaderboards;

  /// Null without Firebase (guest-only app, nothing to upload).
  final SyncService? sync;

  static Future<AppDependencies> create() async {
    final settings = SettingsRepository(await SharedPreferences.getInstance());
    final db = await AppDatabase.open();
    final local = MatchLocalDataSource(db);
    final dio = buildDioClient(Env.fromDefine());
    final firebaseReady = await _startFirebase();
    // Both are null without Firebase.
    final authSource = firebaseReady ? FirebaseAuthSource() : null;
    final cloudData = firebaseReady ? FirestoreDataSource() : null;
    final activePlayer = ValueNotifier<PlayerProfile?>(null);
    final matches = MatchRepository(local);
    final sync = cloudData == null
        ? null
        : SyncService(
            matches: matches,
            upload: cloudData.uploadMatch,
            signedInUserId: () => authSource?.currentUser?.uid,
            connectivity: Connectivity().onConnectivityChanged,
          );
    if (sync != null) unawaited(sync.start());

    final questions = QuizQuestionRepository(
      OtdbApi(dio),
      QuestionLocalDataSource(db),
    );
    final categories = CategoryRepository(
      OtdbApi(dio),
      CategoryLocalDataSource(db),
    );
    final notifications = NotificationService();
    final challenges = ChallengeRepository(
      cloud: cloudData,
      currentPlayer: () => activePlayer.value,
      loadQuestions: (name, difficulty, amount) async {
        final list = await categories.getCategories();
        if (list.isEmpty) {
          throw const AppException(
            'Categories are unavailable offline. Try again when connected.',
          );
        }
        final category = list.firstWhere(
          (c) =>
              c.name == name ||
              c.name.startsWith('$name ') ||
              c.name.startsWith('$name:'),
          orElse: () => list.first,
        );
        return questions.load(
          categoryId: category.id,
          difficulty: difficulty,
          amount: amount,
        );
      },
    );
    final challengeAlerts = ChallengeAlertWatcher(
      challenges: challenges,
      notifications: notifications,
      isEnabled: () => settings.getSwitch(SettingKeys.challengeAlerts),
    );

    return AppDependencies(
      speech: SpeechService(),
      notifications: notifications,
      reminders: ReminderService(notifications, settings, matches),
      challengeAlerts: challengeAlerts,
      activePlayer: activePlayer,
      settings: settings,
      matches: matches,
      sync: sync,
      auth: AuthRepository(
        authSource: authSource,
        cloudData: cloudData,
        local: local,
        settings: settings,
      ),
      questions: questions,
      categories: categories,
      packs: PackRepository(
        PackLocalDataSource(db),
        cloud: cloudData == null ? null : CloudPackSource(cloudData),
        // Asked on every call, so signing in or out is noticed.
        signedInUserId: () => authSource?.currentUser?.uid,
      ),
      challenges: challenges,
      leaderboards: LeaderboardRepository(cloud: cloudData),
    );
  }

  // Without Firebase the app still works in guest mode.
  static Future<bool> _startFirebase() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return true;
    } catch (e) {
      // Also catches the UnsupportedError of platforms without Firebase options.
      debugPrint('Firebase is not available: $e');
      return false;
    }
  }
}
