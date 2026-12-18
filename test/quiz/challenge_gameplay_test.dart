import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';

import 'gameplay_test.dart' show question;

void main() {
  test('new challenges keep exact playable questions through JSON and only accept first attempt', () async {
    final repository = ChallengeRepository(
      seed: [],
      loadQuestions: (category, difficulty, amount) async =>
          List.filled(amount, question),
    );
    final challenge = await repository.sendChallenge(
      opponentName: 'Grace',
      category: 'Science',
      difficulty: 'easy',
      questionCount: 5,
    );
    final restored = Challenge.fromJson(challenge.id, challenge.toJson());
    expect(restored.playableQuestions, hasLength(5));
    expect(restored.playableQuestions.first.options, question.options);
    expect(
      restored.playableQuestions.first.correctIndex,
      question.correctIndex,
    );
    expect(
      await repository.recordAttempt(
        challenge.id,
        score: 600,
        timeMs: 30000,
        questions: [],
      ),
      true,
    );
    expect(
      await repository.recordAttempt(
        challenge.id,
        score: 9999,
        timeMs: 1,
        questions: [],
      ),
      false,
    );
    expect((await repository.findById(challenge.id))!.myScore, 600);
  });
}
