import '../models/question.dart';

import 'package:uuid/uuid.dart';

import '../../core/rules/competition_rules.dart';
import '../mock/competition_mock_data.dart';
import '../models/challenge.dart';

/// Stores friend challenges: sending, accepting, declining and recording the
/// first completed attempt.
/// Milestone 1 keeps the list in memory. Milestone 2 stores it in SQLite and
/// Firestore.
class ChallengeRepository {
  ChallengeRepository({List<Challenge>? seed, this.loadQuestions})
    : _challenges = List.of(seed ?? MockCompetitionData.challenges);

  final List<Challenge> _challenges;
  final Future<List<Question>> Function(
    String category,
    String difficulty,
    int amount,
  )?
  loadQuestions;
  static const _uuid = Uuid();

  Future<List<Challenge>> fetchAll() async => List.unmodifiable(_challenges);

  Future<Challenge?> findById(String id) async {
    for (final challenge in _challenges) {
      if (challenge.id == id) return challenge;
    }
    return null;
  }

  /// Accepts or declines a received challenge.
  Future<void> respond(String id, {required bool accept}) async {
    final index = _indexOf(id);
    final current = _challenges[index];
    _challenges[index] = current.copyWith(
      status: accept ? ChallengeStatus.accepted : ChallengeStatus.declined,
    );
  }

  /// Sends a new challenge to a friend. Throws [ArgumentError] when the input
  /// breaks the rules, even if the form already checked it.
  Future<Challenge> sendChallenge({
    required String opponentName,
    required String category,
    required String difficulty,
    required int questionCount,
  }) async {
    final nameError = ChallengeRules.validateNickname(opponentName);
    if (nameError != null) throw ArgumentError(nameError);
    final countError = ChallengeRules.validateQuestionCount(questionCount);
    if (countError != null) throw ArgumentError(countError);

    final playable =
        await loadQuestions?.call(category, difficulty, questionCount) ??
        <Question>[];
    final challenge = Challenge(
      playableQuestions: List.unmodifiable(playable),
      createdAt: DateTime.now(),
      id: _uuid.v4(),
      direction: ChallengeDirection.sent,
      opponentName: opponentName.trim(),
      category: category,
      difficulty: difficulty,
      questionCount: questionCount,
      status: ChallengeStatus.pending,
    );
    _challenges.add(challenge);
    return challenge;
  }

  /// Saves this player's attempt. Returns false and changes nothing when an
  /// attempt was already recorded, so a retried upload cannot count twice.
  Future<bool> recordAttempt(
    String id, {
    required int score,
    required int timeMs,
    required List<ChallengeQuestion> questions,
  }) async {
    final index = _indexOf(id);
    final current = _challenges[index];
    if (!ChallengeRules.canRecordAttempt(current)) return false;
    _challenges[index] = current.copyWith(
      status: ChallengeStatus.completed,
      myScore: score,
      myTimeMs: timeMs,
      questions: questions,
    );
    return true;
  }

  int _indexOf(String id) {
    final index = _challenges.indexWhere((c) => c.id == id);
    if (index == -1) throw StateError('No challenge with id $id');
    return index;
  }
}
