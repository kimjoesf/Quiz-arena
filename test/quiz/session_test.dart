import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/domain/game_session.dart';

void main() {
  const q = Question(
    id: 'q',
    text: 'Question',
    options: ['A', 'B', 'C', 'D'],
    correctIndex: 1,
  );
  test('lifelines only hide wrong options and skip preserves streak', () {
    final game = GameSession([q, q, q])..start();
    expect(game.useFiftyFifty(), true);
    expect(game.hiddenOptions.length, 2);
    expect(game.hiddenOptions.contains(q.correctIndex), false);
    expect(game.useFiftyFifty(), false);
    game.answer(1, const Duration(seconds: 10));
    game.next();
    expect(game.hiddenOptions, isEmpty);
    expect(game.skip(const Duration(seconds: 8)), true);
    expect(game.streak, 1);
    game.next();
    expect(game.skip(const Duration(seconds: 8)), false);
  });
  test('one answer per question and explicit transitions', () {
    final game = GameSession([q, q]);
    expect(game.state, GameState.setup);
    game.start();
    game.next();
    expect(game.index, 0);
    expect(game.answer(1, const Duration(seconds: 10)), true);
    expect(game.answer(1, Duration.zero), false);
    game.next();
    expect(game.index, 1);
    game.answer(null, Duration.zero, timeout: true);
    game.next();
    expect(game.state, GameState.finished);
    expect(game.score, 150);
    expect(game.streak, 0);
    expect(game.answers.last.isTimeout, true);
  });
}
