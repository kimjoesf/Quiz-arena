import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/question.dart';

void main() {
  const question = Question(
    id: 'q1',
    text: 'Capital of France?',
    options: ['Paris', 'Rome', 'Madrid', 'Berlin'],
    correctIndex: 0,
    categoryId: '22',
    difficulty: 'easy',
  );

  test('toJson includes the id and every field', () {
    final json = question.toJson();

    expect(json['id'], 'q1');
    expect(json['text'], 'Capital of France?');
    expect(json['options'], ['Paris', 'Rome', 'Madrid', 'Berlin']);
    expect(json['correctIndex'], 0);
    expect(json['categoryId'], '22');
    expect(json['difficulty'], 'easy');
  });

  test('fromJson restores what toJson saved', () {
    final copy = Question.fromJson(question.toJson());

    expect(copy.id, question.id);
    expect(copy.text, question.text);
    expect(copy.options, question.options);
    expect(copy.correctIndex, question.correctIndex);
    expect(copy.categoryId, question.categoryId);
    expect(copy.difficulty, question.difficulty);
  });

  test('categoryId and difficulty are optional', () {
    final copy = Question.fromJson({
      'id': 'q2',
      'text': 'Pick one',
      'options': ['a', 'b', 'c', 'd'],
      'correctIndex': 2,
    });

    expect(copy.categoryId, isNull);
    expect(copy.difficulty, isNull);
    expect(copy.correctIndex, 2);
  });
}
