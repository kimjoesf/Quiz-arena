/// One finished game, as saved in the matches table.
class MatchRecord {
  final String id;
  final String playerId;
  final String mode;
  final String category;
  final String difficulty;
  final int score;
  final int correctCount;
  final int questionCount;
  final int durationSeconds;
  final DateTime playedAt;

  const MatchRecord({
    required this.id,
    required this.playerId,
    required this.mode,
    required this.category,
    required this.difficulty,
    required this.score,
    required this.correctCount,
    required this.questionCount,
    required this.durationSeconds,
    required this.playedAt,
  });

  /// Builds a MatchRecord from a row of the matches table.
  factory MatchRecord.fromMap(Map<String, Object?> map) => MatchRecord(
    id: map['id'] as String,
    playerId: map['player_id'] as String,
    mode: map['mode'] as String,
    category: map['category'] as String,
    difficulty: map['difficulty'] as String,
    score: map['score'] as int,
    correctCount: map['correct_count'] as int,
    questionCount: map['question_count'] as int,
    durationSeconds: map['duration_seconds'] as int,
    playedAt: DateTime.parse(map['played_at'] as String),
  );

  /// Turns this match into a row for the matches table.
  Map<String, Object?> toMap() => {
    'id': id,
    'player_id': playerId,
    'mode': mode,
    'category': category,
    'difficulty': difficulty,
    'score': score,
    'correct_count': correctCount,
    'question_count': questionCount,
    'duration_seconds': durationSeconds,
    'played_at': playedAt.toIso8601String(),
  };
}

/// One answered question inside a match (match_answers table).
class MatchAnswer {
  final String matchId;
  final String question;
  final String? chosenAnswer; // null when the time ran out or it was skipped
  final String correctAnswer;
  final bool isCorrect;
  final int timeTakenMs;

  const MatchAnswer({
    required this.matchId,
    required this.question,
    required this.chosenAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.timeTakenMs,
  });

  /// Builds a MatchAnswer from a row of the match_answers table.
  factory MatchAnswer.fromMap(Map<String, Object?> map) => MatchAnswer(
    matchId: map['match_id'] as String,
    question: map['question'] as String,
    chosenAnswer: map['chosen_answer'] as String?,
    correctAnswer: map['correct_answer'] as String,
    isCorrect: map['is_correct'] == 1,
    timeTakenMs: map['time_taken_ms'] as int,
  );

  /// Turns this answer into a row for the match_answers table.
  Map<String, Object?> toMap() => {
    'match_id': matchId,
    'question': question,
    'chosen_answer': chosenAnswer,
    'correct_answer': correctAnswer,
    'is_correct': isCorrect ? 1 : 0,
    'time_taken_ms': timeTakenMs,
  };
}

/// What is sent to Firestore when a queued score is uploaded
/// (one document in `matches`, plus the leaderboard entries).
class MatchUpload {
  final String matchId;
  final String playerId;
  final String nickname;
  final int level;
  final int totalScore;
  final int correctCount;
  final int questionCount;
  final DateTime createdAt;

  const MatchUpload({
    required this.matchId,
    required this.playerId,
    required this.nickname,
    required this.level,
    required this.totalScore,
    this.correctCount = 0,
    this.questionCount = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'playerId': playerId,
    'nickname': nickname,
    'level': level,
    'score': totalScore,
    'correctCount': correctCount,
    'questionCount': questionCount,
    'createdAt': createdAt.toIso8601String(),
  };
}

/// A row of the upload queue (pending_scores) with what to upload.
class PendingScore {
  final int id;
  final int attempts;
  final MatchUpload upload;

  const PendingScore({
    required this.id,
    required this.attempts,
    required this.upload,
  });
}

/// Totals shown on the profile screen, calculated from the matches table.
class ProfileStats {
  final int gamesPlayed;
  final int accuracy; // percent, 0 to 100
  final int bestScore;
  final String? favoriteCategory;

  const ProfileStats({
    required this.gamesPlayed,
    required this.accuracy,
    required this.bestScore,
    required this.favoriteCategory,
  });
}
