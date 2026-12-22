class GameRules {
  const GameRules({
    this.questionTime = const Duration(seconds: 20),
    this.feedbackDelay = const Duration(milliseconds: 1500),
  });
  final Duration feedbackDelay;
  final Duration questionTime;
  static const basePoints = 100;
  static const maxTimeBonus = 100;
  static const streakStep = 10;
  static const maxStreakBonus = 50;
}
