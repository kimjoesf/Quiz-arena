import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/models/question_pack.dart';

void main() {
  const question = Question(
    id: 'q1',
    text: 'Capital of France?',
    options: ['Paris', 'Rome', 'Madrid', 'Berlin'],
    correctIndex: 0,
  );
  final pack = QuestionPack(
    id: 'p1',
    title: 'Geography',
    description: 'Capitals of the world',
    creatorId: 'u1',
    status: 'draft',
    updatedAt: DateTime.utc(2026, 12, 15, 10, 30),
    questions: const [question],
  );

  test('toJson leaves the questions out', () {
    final json = pack.toJson();

    expect(json.containsKey('questions'), isFalse);
    expect(json.containsKey('id'), isFalse);
    expect(json['title'], 'Geography');
    expect(json['description'], 'Capitals of the world');
    expect(json['creatorId'], 'u1');
    expect(json['status'], 'draft');
  });

  test('toJson saves updatedAt as a UTC ISO string', () {
    expect(pack.toJson()['updatedAt'], '2026-12-15T10:30:00.000Z');

    // A local time is converted to UTC before it is saved.
    final local = pack.copyWith(updatedAt: DateTime(2026, 12, 15, 10, 30));
    final saved = local.toJson()['updatedAt'] as String;
    expect(saved.endsWith('Z'), isTrue);
    expect(DateTime.parse(saved), local.updatedAt.toUtc());
  });

  test('fromJson uses the given id and questions', () {
    final copy = QuestionPack.fromJson(
      'p1',
      pack.toJson(),
      questions: const [question],
    );

    expect(copy.id, 'p1');
    expect(copy.title, pack.title);
    expect(copy.description, pack.description);
    expect(copy.creatorId, pack.creatorId);
    expect(copy.status, pack.status);
    expect(copy.updatedAt, pack.updatedAt);
    expect(copy.questions, hasLength(1));
  });

  test('fromJson has no questions by default', () {
    final copy = QuestionPack.fromJson('p1', pack.toJson());

    expect(copy.questions, isEmpty);
  });

  test('copyWith changes only the given fields', () {
    final published = pack.copyWith(status: 'published');

    expect(published.status, 'published');
    expect(published.id, pack.id);
    expect(published.title, pack.title);
    expect(published.updatedAt, pack.updatedAt);
    expect(published.questions, pack.questions);
    expect(pack.status, 'draft'); // the original is unchanged
  });
}
