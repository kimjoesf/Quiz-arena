import 'game_rules.dart';

class ScoringService {
  static int points({
    required bool correct,
    required Duration remaining,
    required int streak,
    GameRules rules = const GameRules(),
  }) {
    if (!correct) return 0;
    final total = rules.questionTime.inMilliseconds;
    final time = remaining.inMilliseconds.clamp(0, total);
    final bonus = total <= 0
        ? 0
        : (GameRules.maxTimeBonus * time / total).round();
    return GameRules.basePoints +
        bonus +
        (streak * GameRules.streakStep).clamp(0, GameRules.maxStreakBonus);
  }
}
