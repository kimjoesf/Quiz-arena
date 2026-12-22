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

/// One player's answer to a single question inside a challenge result.
class ChallengeAnswer {
  final String text;
  final String correctAnswer;
  final bool isCorrect;
  final int timeMs;

  const ChallengeAnswer({
    required this.text,
    required this.correctAnswer,
    required this.isCorrect,
    required this.timeMs,
  });

  Map<String, dynamic> toJson() => {
    'text': text,
    'correctAnswer': correctAnswer,
    'isCorrect': isCorrect,
    'timeMs': timeMs,
  };

  factory ChallengeAnswer.fromJson(Map<String, dynamic> json) =>
      ChallengeAnswer(
        text: json['text'] as String? ?? '',
        correctAnswer: json['correctAnswer'] as String? ?? '',
        isCorrect: json['isCorrect'] as bool? ?? false,
        timeMs: (json['timeMs'] as num?)?.toInt() ?? 0,
      );
}

/// One player's finished attempt at a challenge
/// (Firestore: challenges/{id}/results/{playerId}). Only the first counts.
class ChallengeResult {
  final String playerId;
  final int score;
  final int timeMs;
  final List<ChallengeAnswer> answers;

  const ChallengeResult({
    required this.playerId,
    required this.score,
    required this.timeMs,
    this.answers = const [],
  });

  Map<String, dynamic> toJson() => {
    'playerId': playerId,
    'score': score,
    'timeMs': timeMs,
    if (answers.isNotEmpty) 'answers': answers.map((a) => a.toJson()).toList(),
  };

  factory ChallengeResult.fromJson(Map<String, dynamic> json) =>
      ChallengeResult(
        playerId: json['playerId'] as String,
        score: (json['score'] as num).toInt(),
        timeMs: (json['timeMs'] as num).toInt(),
        answers: [
          for (final a in (json['answers'] as List? ?? const []))
            ChallengeAnswer.fromJson(Map<String, dynamic>.from(a as Map)),
        ],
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
  final String challengerId;
  final String challengerName;
  final String opponentId;
  final List<String> completedBy;

  /// The challenge document in Firestore (challenges/{id}).
  Map<String, dynamic> toJson() => {
    'challengerId': challengerId,
    'challengerName': challengerName,
    'opponentId': opponentId,
    'opponentName': opponentName,
    'participants': [
      if (challengerId.isNotEmpty) challengerId,
      if (opponentId.isNotEmpty) opponentId,
    ],
    'completedBy': completedBy,
    'playableQuestions': playableQuestions.map((q) => q.toJson()).toList(),
    'category': category,
    'difficulty': difficulty,
    'questionCount': questionCount,
    'status': status.name,
    'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
  };

  factory Challenge.fromJson(String id, Map<String, dynamic> json) {
    final rawStatus = json['status'] as String? ?? 'pending';
    final status = ChallengeStatus.values.firstWhere(
      (s) => s.name == rawStatus,
      orElse: () => ChallengeStatus.pending,
    );
    return Challenge(
      id: id,
      direction: ChallengeDirection.received,
      challengerId: json['challengerId'] as String? ?? '',
      challengerName: json['challengerName'] as String? ?? '',
      opponentId: json['opponentId'] as String? ?? '',
      opponentName: json['opponentName'] as String? ?? '',
      completedBy: [
        for (final uid in (json['completedBy'] as List? ?? const []))
          uid.toString(),
      ],
      category: json['category'] as String? ?? '',
      difficulty: json['difficulty'] as String? ?? 'medium',
      questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
      status: status,
      playableQuestions: [
        for (final q in (json['playableQuestions'] as List? ?? []))
          Question.fromJson(Map<String, dynamic>.from(q as Map)),
      ],
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    );
  }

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
    this.challengerId = '',
    this.challengerName = '',
    this.opponentId = '',
    this.completedBy = const [],
  });

  bool get hasMyResult => myScore != null;

  /// Projects a cloud challenge and its submitted results into [currentUid]'s
  /// point of view (sent vs received, scores, and question-by-question review).
  Challenge forViewer(
    String currentUid,
    Map<String, ChallengeResult> results,
  ) {
    final isSender = challengerId == currentUid;
    final otherUid = isSender ? opponentId : challengerId;
    final otherLabel = isSender
        ? opponentName
        : (challengerName.isNotEmpty ? challengerName : opponentName);

    final mine = results[currentUid];
    final theirs = otherUid.isNotEmpty ? results[otherUid] : null;
    final breakdown = _buildBreakdown(mine, theirs);

    final resolvedStatus = mine != null
        ? ChallengeStatus.completed
        : status;

    return Challenge(
      id: id,
      direction: isSender
          ? ChallengeDirection.sent
          : ChallengeDirection.received,
      opponentName: otherLabel,
      category: category,
      difficulty: difficulty,
      questionCount: questionCount > 0
          ? questionCount
          : playableQuestions.length,
      status: resolvedStatus,
      myScore: mine?.score,
      opponentScore: theirs?.score,
      myTimeMs: mine?.timeMs,
      opponentTimeMs: theirs?.timeMs,
      questions: breakdown,
      playableQuestions: playableQuestions,
      createdAt: createdAt,
      challengerId: challengerId,
      challengerName: challengerName,
      opponentId: opponentId,
      completedBy: completedBy,
    );
  }

  /// Merges the frozen [playableQuestions] snapshot with both players'
  /// submitted [ChallengeAnswer] records into displayable head-to-head rows.
  List<ChallengeQuestion> _buildBreakdown(
    ChallengeResult? mine,
    ChallengeResult? theirs,
  ) {
    if (mine == null && theirs == null) return questions;
    final myAnswers = mine?.answers ?? const [];
    final theirAnswers = theirs?.answers ?? const [];
    final count = playableQuestions.isNotEmpty
        ? playableQuestions.length
        : (myAnswers.length > theirAnswers.length
              ? myAnswers.length
              : theirAnswers.length);
    if (count == 0) return questions;

    final rows = <ChallengeQuestion>[];
    for (var i = 0; i < count; i++) {
      final myAns = i < myAnswers.length ? myAnswers[i] : null;
      final theirAns = i < theirAnswers.length ? theirAnswers[i] : null;
      final base = i < playableQuestions.length ? playableQuestions[i] : null;
      final text = base?.text ?? myAns?.text ?? theirAns?.text ?? '';
      final correct =
          (base != null &&
              base.correctIndex >= 0 &&
              base.correctIndex < base.options.length)
          ? base.options[base.correctIndex]
          : (myAns?.correctAnswer ?? theirAns?.correctAnswer ?? '');
      rows.add(
        ChallengeQuestion(
          text: text,
          correctAnswer: correct,
          myCorrect: myAns?.isCorrect ?? false,
          opponentCorrect: theirAns?.isCorrect ?? false,
          myTimeMs: myAns?.timeMs ?? 0,
          opponentTimeMs: theirAns?.timeMs ?? 0,
        ),
      );
    }
    return rows;
  }

  Challenge copyWith({
    ChallengeDirection? direction,
    String? opponentName,
    ChallengeStatus? status,
    int? myScore,
    int? opponentScore,
    int? myTimeMs,
    int? opponentTimeMs,
    List<ChallengeQuestion>? questions,
    List<String>? completedBy,
  }) => Challenge(
    id: id,
    direction: direction ?? this.direction,
    opponentName: opponentName ?? this.opponentName,
    category: category,
    difficulty: difficulty,
    questionCount: questionCount,
    status: status ?? this.status,
    myScore: myScore ?? this.myScore,
    opponentScore: opponentScore ?? this.opponentScore,
    myTimeMs: myTimeMs ?? this.myTimeMs,
    opponentTimeMs: opponentTimeMs ?? this.opponentTimeMs,
    questions: questions ?? this.questions,
    playableQuestions: playableQuestions,
    createdAt: createdAt,
    challengerId: challengerId,
    challengerName: challengerName,
    opponentId: opponentId,
    completedBy: completedBy ?? this.completedBy,
  );
}
