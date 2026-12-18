import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/domain/scoring_service.dart';

void main() {
  test('time and streak bonuses are bounded', () {
    expect(
      ScoringService.points(
        correct: true,
        remaining: const Duration(seconds: 20),
        streak: 0,
      ),
      200,
    );
    expect(
      ScoringService.points(
        correct: true,
        remaining: const Duration(seconds: 10),
        streak: 2,
      ),
      170,
    );
    expect(
      ScoringService.points(
        correct: true,
        remaining: const Duration(seconds: 40),
        streak: 99,
      ),
      250,
    );
    expect(
      ScoringService.points(
        correct: false,
        remaining: const Duration(seconds: 20),
        streak: 9,
      ),
      0,
    );
  });
}
