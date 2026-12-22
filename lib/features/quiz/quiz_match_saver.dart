import 'package:uuid/uuid.dart';

import '../../data/models/player.dart';

import '../../core/errors/app_exception.dart';

import '../../data/models/match_record.dart';
import '../../data/models/player_profile.dart';
import '../../data/repositories/match_repository.dart';
import 'quiz_config.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../data/models/challenge.dart';
import 'quiz_result.dart';

// Converts gameplay output to the existing transactional persistence contract.
// One instance per run keeps the id stable if the user retries a failed save.
class QuizMatchSaver {
  QuizMatchSaver(
    this.matches,
    this.player, {
    this.challenges,
    this.applyProgress,
  });
  // The progression owner supplies the updated player when rules are available.
  final Player Function(Player, QuizResult)? applyProgress;
  int? xpEarned;
  final MatchRepository matches;
  final ChallengeRepository? challenges;
  bool _localSaved = false;
  final PlayerProfile player;
  final String matchId = const Uuid().v4();
  bool saved = false;
  static final Set<String> _dailySaving = {};
  Future<void>? _pending;
  Future<void> checkCanPlay(QuizConfig config) async {
    if (config.mode == QuizMode.daily &&
        await matches.isDailyDoneToday(player.id)) {
      throw const AppException(
        "You have already completed today's daily quiz.",
      );
    }
    if (config.mode == QuizMode.challenge) {
      final challenge = config.challengeId == null
          ? null
          : await challenges?.findById(config.challengeId!);
      if (challenge == null ||
          challenge.hasMyResult ||
          challenge.playableQuestions.isEmpty ||
          challenge.status == ChallengeStatus.declined ||
          (challenge.createdAt != null &&
              DateTime.now().isAfter(
                challenge.createdAt!.add(const Duration(days: 7)),
              ))) {
        throw const AppException(
          'This challenge is unavailable or already completed.',
        );
      }
    }
  }

  Future<void> save(QuizResult result) async {
    if (saved || result.isMultiplayer) return;
    if (_pending != null) return _pending!;
    final daily = result.config.mode == QuizMode.daily;
    if (daily && !_dailySaving.add(player.id)) {
      throw StateError('A daily result is already being saved.');
    }
    _pending = _saveAndSubmit(result);
    try {
      await _pending;
      saved = true;
    } finally {
      _pending = null;
      if (daily) _dailySaving.remove(player.id);
    }
  }

  Future<void> _saveAndSubmit(QuizResult result) async {
    final id = result.config.challengeId;
    if (result.config.mode == QuizMode.challenge) {
      final challenge = id == null ? null : await challenges?.findById(id);
      if (challenge == null ||
          challenge.hasMyResult ||
          challenge.status == ChallengeStatus.declined ||
          (challenge.createdAt != null &&
              DateTime.now().isAfter(
                challenge.createdAt!.add(const Duration(days: 7)),
              ))) {
        throw StateError('This challenge is unavailable or already completed.');
      }
    }
    if (!_localSaved) {
      await _save(result);
      _localSaved = true;
    }
    if (result.config.mode == QuizMode.challenge) {
      final best = result.players.first;
      final recorded = await challenges!.recordAttempt(
        id!,
        score: best.score,
        timeMs: best.durationMs,
        questions: [
          for (final a in best.answers)
            ChallengeQuestion(
              text: a.questionText,
              correctAnswer: a.correctAnswer,
              myCorrect: a.isCorrect,
              opponentCorrect: false,
              myTimeMs: a.timeTakenMs,
              opponentTimeMs: 0,
            ),
        ],
      );
      if (!recorded) {
        throw StateError('A result already exists for this challenge.');
      }
    }
  }

  Future<void> _save(QuizResult result) async {
    if (result.config.mode == QuizMode.daily) {
      final now = DateTime.now();
      final day = result.config.dailyDate;
      if (day == null ||
          day.year != now.year ||
          day.month != now.month ||
          day.day != now.day) {
        throw StateError(
          "This daily quiz has expired. Start today's quiz from Home.",
        );
      }
      if (await matches.isDailyDoneToday(player.id)) {
        throw StateError("Today's daily quiz is already complete.");
      }
    }
    final localPlayer = await matches.getPlayer(player.id);
    if (localPlayer == null) {
      throw StateError('Your local profile is unavailable. Sign in again.');
    }
    final best = result.players.first;
    final record = MatchRecord(
      id: matchId,
      playerId: player.id,
      mode: result.config.mode == QuizMode.passPlay
          ? 'pass_play'
          : result.config.mode.name,
      category: result.config.categoryName,
      difficulty: result.config.difficulty,
      score: best.score,
      correctCount: best.correct,
      questionCount: best.total,
      durationSeconds: (best.durationMs / 1000).ceil(),
      playedAt: DateTime.now(),
    );
    final answers = [
      for (final answer in best.answers)
        MatchAnswer(
          matchId: matchId,
          question: answer.questionText,
          chosenAnswer: answer.chosenAnswer,
          correctAnswer: answer.correctAnswer,
          isCorrect: answer.isCorrect,
          timeTakenMs: answer.timeTakenMs,
        ),
    ];
    final updated = applyProgress?.call(localPlayer, result) ?? localPlayer;
    await matches.saveMatch(
      record,
      answers,
      updated,
      isSignedIn: !player.isGuest,
    );
    if (applyProgress != null) xpEarned = updated.xp - localPlayer.xp;
  }
}
