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
}
