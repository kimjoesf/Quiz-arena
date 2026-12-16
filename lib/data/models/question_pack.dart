import 'question.dart';

// A user-made set of questions. Questions are stored separately in Firestore.
class QuestionPack {
  final String id;
  final String title;
  final String description;
  final String creatorId;
  final String status;
  final DateTime updatedAt;
  final List<Question> questions;

  const QuestionPack({
    required this.id,
    required this.title,
    required this.description,
    required this.creatorId,
    required this.status,
    required this.updatedAt,
    this.questions = const [],
  });

  // Questions are left out: they live in the pack's 'questions' subcollection.
  // updatedAt is saved as a UTC ISO string, which also sorts correctly.
  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'creatorId': creatorId,
    'status': status,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  // The id is the Firestore document id, so it is passed in separately.
  factory QuestionPack.fromJson(
    String id,
    Map<String, dynamic> data, {
    List<Question> questions = const [],
  }) => QuestionPack(
    id: id,
    title: data['title'] as String,
    description: data['description'] as String,
    creatorId: data['creatorId'] as String,
    status: data['status'] as String,
    updatedAt: DateTime.parse(data['updatedAt'] as String),
    questions: questions,
  );

  QuestionPack copyWith({
    String? id,
    String? title,
    String? description,
    String? creatorId,
    String? status,
    DateTime? updatedAt,
    List<Question>? questions,
  }) => QuestionPack(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    creatorId: creatorId ?? this.creatorId,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
    questions: questions ?? this.questions,
  );
}
