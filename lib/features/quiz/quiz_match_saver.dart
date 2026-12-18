import 'package:uuid/uuid.dart';
import '../../data/models/match_record.dart';
import '../../data/models/player_profile.dart';
import '../../data/repositories/match_repository.dart';
import 'quiz_config.dart';
import 'quiz_result.dart';

// Converts gameplay output to the existing transactional persistence contract.
// One instance per run keeps the id stable if the user retries a failed save.
class QuizMatchSaver {
  QuizMatchSaver(this.matches, this.player);
  final MatchRepository matches;
  final PlayerProfile player;
  final String matchId = const Uuid().v4();
  bool saved = false;
  static final Set<String> _dailySaving = {};
  Future<void>? _pending;
  Future<void> save(QuizResult result) async {
    if (saved || result.isMultiplayer) return;
    if (_pending != null) return _pending!;
    final daily = result.config.mode == QuizMode.daily;
    if (daily && !_dailySaving.add(player.id)) throw StateError('A daily result is already being saved.');
    _pending = _save(result);
    try { await _pending; saved = true; } finally { _pending = null; if (daily) _dailySaving.remove(player.id); }
  }
  Future<void> _save(QuizResult result) async {
    if (result.config.mode == QuizMode.daily) {
      final now = DateTime.now(); final day = result.config.dailyDate;
      if (day == null || day.year != now.year || day.month != now.month || day.day != now.day) {
        throw StateError("This daily quiz has expired. Start today's quiz from Home.");
      }
      if (await matches.isDailyDoneToday(player.id)) throw StateError("Today's daily quiz is already complete.");
    }
    final localPlayer = await matches.getPlayer(player.id);
    if (localPlayer == null) throw StateError('Your local profile is unavailable. Sign in again.');
    final best = result.players.first;
    final record = MatchRecord(id: matchId, playerId: player.id,
      mode: result.config.mode == QuizMode.passPlay ? 'pass_play' : result.config.mode.name,
      category: result.config.categoryName, difficulty: result.config.difficulty,
      score: best.score, correctCount: best.correct, questionCount: best.total,
      durationSeconds: (best.durationMs / 1000).ceil(), playedAt: DateTime.now());
    final answers = [for (final answer in best.answers) MatchAnswer(
      matchId: matchId, question: answer.questionText,
      chosenAnswer: answer.chosenAnswer, correctAnswer: answer.correctAnswer,
      isCorrect: answer.isCorrect, timeTakenMs: answer.timeTakenMs)];
    // XP and level rules belong to progression; preserve the latest local values.
    await matches.saveMatch(record, answers, localPlayer, isSignedIn: !player.isGuest);
  }
}
