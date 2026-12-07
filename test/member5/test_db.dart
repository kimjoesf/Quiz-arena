import 'package:quiz_arena_starter/core/database/app_database.dart';
import 'package:quiz_arena_starter/data/models/match_record.dart';
import 'package:quiz_arena_starter/data/models/player.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens a fresh in-memory database with the real tables (no phone needed).
Future<Database> openTestDb() async {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      singleInstance: false,
      onConfigure: AppDatabase.configure,
      onCreate: AppDatabase.createTables,
    ),
  );
}

/// A player with fixed test values.
Player testPlayer({int xp = 0, int streak = 0}) => Player(
  id: 'p1',
  nickname: 'Tester',
  xp: xp,
  level: 1,
  currentStreak: streak,
  longestStreak: streak,
  lastPlayedDate: null,
);

/// A match with fixed test values, played [daysAgo] days ago.
MatchRecord testMatch(
  String id, {
  int score = 100,
  int daysAgo = 0,
  String category = 'Science',
  String mode = 'solo',
}) => MatchRecord(
  id: id,
  playerId: 'p1',
  mode: mode,
  category: category,
  difficulty: 'easy',
  score: score,
  correctCount: 2,
  questionCount: 4,
  durationSeconds: 30,
  playedAt: DateTime.now().subtract(Duration(days: daysAgo)),
);
