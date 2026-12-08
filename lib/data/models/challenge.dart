/// Whether this player sent the challenge or received it from a friend.
enum ChallengeDirection { received, sent }

/// Life cycle of a challenge. Only the first completed attempt counts.
enum ChallengeStatus { pending, accepted, declined, completed }

/// One question inside a challenge, with both players' answers.
class ChallengeQuestion {
  final String text;
  final String correctAnswer;
  final bool myCorrect;
  final bool opponentCorrect;
  final int myTimeMs;
  final int opponentTimeMs;

  const ChallengeQuestion({
    required this.text,
    required this.correctAnswer,
    required this.myCorrect,
    required this.opponentCorrect,
    required this.myTimeMs,
    required this.opponentTimeMs,
  });
}

/// A friend challenge: both players answer the same question set.
/// Scores and times are null until the attempt has been completed.
class Challenge {
  final String id;
  final ChallengeDirection direction;
  final String opponentName;
  final String category;
  final String difficulty;
  final int questionCount;
  final ChallengeStatus status;
  final int? myScore;
  final int? opponentScore;
  final int? myTimeMs;
  final int? opponentTimeMs;
  final List<ChallengeQuestion> questions;

  const Challenge({
    required this.id,
    required this.direction,
    required this.opponentName,
    required this.category,
    required this.difficulty,
    required this.questionCount,
    required this.status,
    this.myScore,
    this.opponentScore,
    this.myTimeMs,
    this.opponentTimeMs,
    this.questions = const [],
  });

  bool get hasMyResult => myScore != null;

  Challenge copyWith({
    ChallengeStatus? status,
    int? myScore,
    int? myTimeMs,
    List<ChallengeQuestion>? questions,
  }) => Challenge(
    id: id,
    direction: direction,
    opponentName: opponentName,
    category: category,
    difficulty: difficulty,
    questionCount: questionCount,
    status: status ?? this.status,
    myScore: myScore ?? this.myScore,
    opponentScore: opponentScore,
    myTimeMs: myTimeMs ?? this.myTimeMs,
    opponentTimeMs: opponentTimeMs,
    questions: questions ?? this.questions,
  );
}
