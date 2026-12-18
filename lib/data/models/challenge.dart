import 'question.dart';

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

/// One player's finished attempt at a challenge
/// (Firestore: challenges/{id}/results/{playerId}). Only the first counts.
class ChallengeResult {
  final String playerId;
  final int score;
  final int timeMs;

  const ChallengeResult({
    required this.playerId,
    required this.score,
    required this.timeMs,
  });

  Map<String, dynamic> toJson() => {
    'playerId': playerId,
    'score': score,
    'timeMs': timeMs,
  };

  factory ChallengeResult.fromJson(Map<String, dynamic> json) =>
      ChallengeResult(
        playerId: json['playerId'] as String,
        score: (json['score'] as num).toInt(),
        timeMs: (json['timeMs'] as num).toInt(),
      );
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
  final List<Question> playableQuestions;
  final DateTime? createdAt; // set for challenges read from Firestore

  /// The challenge document in Firestore (challenges/{id}).
  Map<String, dynamic> toJson() => {
    'playableQuestions': playableQuestions.map((q) => q.toJson()).toList(),
    'opponentName': opponentName,
    'category': category,
    'difficulty': difficulty,
    'questionCount': questionCount,
    'status': status.name,
    'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
  };

  factory Challenge.fromJson(String id, Map<String, dynamic> json) => Challenge(
    id: id,
    direction: ChallengeDirection.received,
    opponentName: json['opponentName'] as String? ?? '',
    category: json['category'] as String? ?? '',
    difficulty: json['difficulty'] as String? ?? 'medium',
    questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
    status: ChallengeStatus.values.byName(
      json['status'] as String? ?? 'pending',
    ),
    playableQuestions: [
      for (final q in (json['playableQuestions'] as List? ?? []))
        Question.fromJson(Map<String, dynamic>.from(q as Map)),
    ],
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
  );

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
    this.createdAt,
    this.playableQuestions = const [],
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
    playableQuestions: playableQuestions,
    createdAt: createdAt,
  );
}
