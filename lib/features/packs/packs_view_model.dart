import 'package:flutter/foundation.dart';

import '../../data/models/question.dart';
import '../../data/models/question_pack.dart';

/// State for the packs list. For now the packs are 3 samples kept in memory.
class PacksViewModel extends ChangeNotifier {
  /// Stands in for the signed-in user until packs are stored in the cloud.
  static const currentUserId = 'sample-user';

  final List<QuestionPack> _packs = [
    _samplePack(
      id: 'sample-1',
      title: 'World capitals',
      description: 'How well do you know the capital cities of the world?',
      status: 'published',
      questionCount: 10,
      updatedAt: DateTime.utc(2026, 12, 10, 9),
    ),
    _samplePack(
      id: 'sample-2',
      title: 'Movie night',
      description: 'Quotes, actors and directors from famous films.',
      status: 'draft',
      questionCount: 6,
      updatedAt: DateTime.utc(2026, 12, 12, 18),
    ),
    _samplePack(
      id: 'sample-3',
      title: 'Flutter basics',
      description: 'Widgets, state and navigation for the mobile course.',
      status: 'draft',
      questionCount: 8,
      updatedAt: DateTime.utc(2026, 12, 14, 20),
    ),
  ];

  List<QuestionPack> get packs => List.unmodifiable(_packs);

  bool get isEmpty => _packs.isEmpty;

  /// Adds a new pack, or replaces the one with the same id.
  void save(QuestionPack pack) {
    final index = _packs.indexWhere((p) => p.id == pack.id);
    if (index == -1) {
      _packs.add(pack);
    } else {
      _packs[index] = pack;
    }
    notifyListeners();
  }

  void delete(String id) {
    _packs.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  /// Shares a pack by marking it as published.
  void publish(String id) {
    final index = _packs.indexWhere((p) => p.id == id);
    if (index == -1) return;
    _packs[index] = _packs[index].copyWith(
      status: 'published',
      updatedAt: DateTime.now().toUtc(),
    );
    notifyListeners();
  }

  static QuestionPack _samplePack({
    required String id,
    required String title,
    required String description,
    required String status,
    required int questionCount,
    required DateTime updatedAt,
  }) {
    return QuestionPack(
      id: id,
      title: title,
      description: description,
      creatorId: currentUserId,
      status: status,
      updatedAt: updatedAt,
      questions: List.generate(
        questionCount,
        (i) => Question(
          id: '$id-q$i',
          text: 'Sample question ${i + 1}',
          options: const ['Option A', 'Option B', 'Option C', 'Option D'],
          correctIndex: 0,
        ),
      ),
    );
  }
}
