import 'package:uuid/uuid.dart';

import '../../core/errors/app_exception.dart';
import '../../core/rules/competition_rules.dart';
import '../../core/utils/cloud_guard.dart';
import '../datasources/cloud_data_source.dart';
import '../mock/competition_mock_data.dart';
import '../models/challenge.dart';
import '../models/player_profile.dart';
import '../models/question.dart';

/// Stores friend challenges: sending, accepting, declining and recording the
/// first completed attempt. Uses Firestore via [CloudDataSource] when signed
/// in, and falls back to in-memory data when no cloud source is attached.
class ChallengeRepository {
  ChallengeRepository({
    List<Challenge>? seed,
    this.loadQuestions,
    CloudDataSource? cloud,
    PlayerProfile? Function()? currentPlayer,
  }) : _challenges = List.of(seed ?? MockCompetitionData.challenges),
       _cloud = cloud,
       _currentPlayer = currentPlayer;

  final List<Challenge> _challenges;
  final CloudDataSource? _cloud;
  final PlayerProfile? Function()? _currentPlayer;
  final Future<List<Question>> Function(
    String category,
    String difficulty,
    int amount,
  )?
  loadQuestions;
  static const _uuid = Uuid();

  bool get isCloudBacked => _cloud != null;

  PlayerProfile? get _viewer => _currentPlayer?.call();

  PlayerProfile _requireSignedIn() {
    final player = _viewer;
    if (player == null || player.isGuest) {
      throw const AppException('Sign in to send or play friend challenges.');
    }
    return player;
  }

  /// Watches all challenges for the signed-in player in real time.
  Stream<List<Challenge>> watchAll() {
    final cloud = _cloud;
    if (cloud == null) {
      return Stream.value(List.unmodifiable(_challenges));
    }
    final player = _viewer;
    if (player == null || player.isGuest) {
      return Stream.value(const []);
    }
    return cloud.watchChallenges(player.id).asyncMap((rawList) async {
      final hydrated = <Challenge>[];
      for (final raw in rawList) {
        final results = await _loadResults(cloud, raw);
        hydrated.add(raw.forViewer(player.id, results));
      }
      return hydrated;
    });
  }

  Future<Map<String, ChallengeResult>> _loadResults(
    CloudDataSource cloud,
    Challenge raw,
  ) async {
    // No player has completed this challenge yet, so skip the subcollection
    // read (also avoids a permission race before a brand-new doc commits).
    if (raw.completedBy.isEmpty) return const {};
    try {
      return await cloudGuard(() => cloud.getChallengeResults(raw.id));
    } catch (_) {
      return const {};
    }
  }

  Future<List<Challenge>> fetchAll() async {
    if (_cloud == null) return List.unmodifiable(_challenges);
    return watchAll().first;
  }

  Future<Challenge?> findById(String id) async {
    final cloud = _cloud;
    if (cloud == null) {
      for (final challenge in _challenges) {
        if (challenge.id == id) return challenge;
      }
      return null;
    }

    final raw = await cloudGuard(() => cloud.getChallenge(id));
    if (raw == null) return null;
    final results = await _loadResults(cloud, raw);
    final uid = _viewer?.id ?? '';
    return uid.isEmpty ? raw : raw.forViewer(uid, results);
  }

  /// Accepts or declines a received challenge.
  Future<void> respond(String id, {required bool accept}) async {
    final cloud = _cloud;
    if (cloud != null) {
      _requireSignedIn();
      await cloudGuard(
        () => cloud.updateChallengeStatus(
          id,
          accept ? ChallengeStatus.accepted : ChallengeStatus.declined,
        ),
      );
      return;
    }

    final index = _indexOf(id);
    final current = _challenges[index];
    _challenges[index] = current.copyWith(
      status: accept ? ChallengeStatus.accepted : ChallengeStatus.declined,
    );
  }

  /// Sends a new challenge to a friend. Throws [ArgumentError] or
  /// [AppException] when validation or opponent lookup fails.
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

    final trimmedName = opponentName.trim();
    final cloud = _cloud;

    if (cloud != null) {
      final sender = _requireSignedIn();
      final opponentUid = await cloudGuard(
        () => cloud.uidForNickname(trimmedName),
      );
      if (opponentUid == null) {
        throw AppException('No player found with nickname "$trimmedName".');
      }
      if (opponentUid == sender.id) {
        throw const AppException('You cannot challenge yourself.');
      }
      final opponentProfile = await cloudGuard(
        () => cloud.getProfile(opponentUid),
      );
      final resolvedOpponentName = opponentProfile?.nickname ?? trimmedName;
      final playable =
          await loadQuestions?.call(category, difficulty, questionCount) ??
          <Question>[];
      if (playable.isEmpty && loadQuestions != null) {
        throw const AppException(
          'Could not load questions for this challenge. Please try again.',
        );
      }
      final challenge = Challenge(
        id: _uuid.v4(),
        direction: ChallengeDirection.sent,
        challengerId: sender.id,
        challengerName: sender.nickname,
        opponentId: opponentUid,
        opponentName: resolvedOpponentName,
        category: category,
        difficulty: difficulty,
        questionCount: playable.isNotEmpty ? playable.length : questionCount,
        status: ChallengeStatus.pending,
        playableQuestions: List.unmodifiable(playable),
        createdAt: DateTime.now(),
      );
      await cloudGuard(() => cloud.createChallenge(challenge));
      return challenge;
    }

    final playable =
        await loadQuestions?.call(category, difficulty, questionCount) ??
        <Question>[];
    final challenge = Challenge(
      playableQuestions: List.unmodifiable(playable),
      createdAt: DateTime.now(),
      id: _uuid.v4(),
      direction: ChallengeDirection.sent,
      opponentName: trimmedName,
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
    final cloud = _cloud;
    if (cloud != null) {
      final me = _requireSignedIn();
      final answers = [
        for (final q in questions)
          ChallengeAnswer(
            text: q.text,
            correctAnswer: q.correctAnswer,
            isCorrect: q.myCorrect,
            timeMs: q.myTimeMs,
          ),
      ];
      return cloudGuard(
        () => cloud.submitChallengeResult(
          id,
          ChallengeResult(
            playerId: me.id,
            score: score,
            timeMs: timeMs,
            answers: answers,
          ),
        ),
      );
    }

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
