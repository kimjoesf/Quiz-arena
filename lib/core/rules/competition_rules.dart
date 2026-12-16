import '../../data/models/challenge.dart';
import '../../data/models/leaderboard_entry.dart';

/// Who won a finished challenge.
enum ChallengeWinner { me, opponent, draw }

/// Pure business rules for challenges. No Flutter or database code here, so
/// they can be unit-tested directly.
class ChallengeRules {
  ChallengeRules._();

  static const int minQuestions = 5;
  static const int maxQuestions = 50;
  static const int minNicknameLength = 3;
  static const int maxNicknameLength = 15;

  /// Categories offered when sending a challenge. Matches the Open Trivia
  /// Database categories that the app will request later.
  static const List<String> categories = [
    'General Knowledge',
    'Science',
    'History',
    'Sports',
    'Geography',
  ];

  static const List<String> difficulties = ['easy', 'medium', 'hard'];

  /// Returns an error message, or null when the nickname is valid (3 to 15
  /// characters after trimming spaces).
  static String? validateNickname(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Enter your friend\'s nickname';
    if (name.length < minNicknameLength || name.length > maxNicknameLength) {
      return 'Nickname must be $minNicknameLength to $maxNicknameLength characters';
    }
    return null;
  }

  /// Returns an error message, or null when the count is between 5 and 50.
  static String? validateQuestionCount(int count) {
    if (count < minQuestions || count > maxQuestions) {
      return 'Choose $minQuestions to $maxQuestions questions';
    }
    return null;
  }

  /// Winner by points first. If points are equal, the faster total time wins.
  /// Returns null while a result is still missing.
  static ChallengeWinner? winner(Challenge challenge) {
    final myScore = challenge.myScore;
    final theirScore = challenge.opponentScore;
    if (myScore == null || theirScore == null) return null;
    if (myScore != theirScore) {
      return myScore > theirScore
          ? ChallengeWinner.me
          : ChallengeWinner.opponent;
    }
    final myTime = challenge.myTimeMs;
    final theirTime = challenge.opponentTimeMs;
    if (myTime == null || theirTime == null || myTime == theirTime) {
      return ChallengeWinner.draw;
    }
    return myTime < theirTime ? ChallengeWinner.me : ChallengeWinner.opponent;
  }

  /// A player can only record an attempt once. Later attempts are ignored,
  /// so only the first completed attempt counts.
  static bool canRecordAttempt(Challenge challenge) {
    if (challenge.hasMyResult) return false;
    return challenge.status == ChallengeStatus.pending ||
        challenge.status == ChallengeStatus.accepted;
  }
}

/// Ordering rules for leaderboards.
class LeaderboardRules {
  LeaderboardRules._();

  /// Sorts by points (highest first), then accuracy, then nickname, and gives
  /// each entry its position starting at 1.
  static List<RankedEntry> rank(List<LeaderboardEntry> entries) {
    final sorted = [...entries]
      ..sort((a, b) {
        final byPoints = b.points.compareTo(a.points);
        if (byPoints != 0) return byPoints;
        final byAccuracy = b.accuracy.compareTo(a.accuracy);
        if (byAccuracy != 0) return byAccuracy;
        return a.nickname.compareTo(b.nickname);
      });
    return [
      for (var i = 0; i < sorted.length; i++)
        RankedEntry(rank: i + 1, entry: sorted[i]),
    ];
  }
}
