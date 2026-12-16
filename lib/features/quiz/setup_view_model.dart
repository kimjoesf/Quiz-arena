import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/repositories/category_repository.dart';
import 'quiz_config.dart';

// State of the Game Setup screen. The categories come from the Open Trivia DB
// API through CategoryRepository (with the SQLite copy when offline).
class SetupViewModel extends ChangeNotifier {
  SetupViewModel({required this.mode, required this.categoryRepository});
  final QuizMode mode;
  final CategoryRepository categoryRepository;

  List<PreviewCategory> categories = [];
  bool loadingCategories = true;
  String? error;

  /// Loads the category list (called once when the screen opens).
  Future<void> loadCategories() async {
    loadingCategories = true;
    error = null;
    notifyListeners();
    try {
      final list = await categoryRepository.getCategories();
      categories = [for (final c in list) PreviewCategory(c.id, c.name)];
    } on AppException catch (e) {
      error = e.message;
    }
    loadingCategories = false;
    notifyListeners();
  }

  PreviewCategory? selected;
  String difficulty = 'medium';
  int amount = 10;
  String search = '';
  String opponent = '';
  final names = ['', ''];
  bool get starting => false;
  Duration get estimatedDuration => Duration(seconds: 20 * amount);
  List<PreviewCategory> get filtered => categories
      .where((c) => c.name.toLowerCase().contains(search.trim().toLowerCase()))
      .toList();

  String? get validationError {
    if (selected == null) return 'Choose a category';
    if (mode == QuizMode.passPlay) {
      final trimmed = names.map((n) => n.trim().toLowerCase()).toList();
      if (trimmed.any((n) => n.isEmpty)) return 'Enter each player name';
      if (trimmed.toSet().length != trimmed.length) {
        return 'Player names must be different';
      }
    }
    if (mode == QuizMode.challenge && opponent.trim().isEmpty) {
      return "Enter your friend's nickname";
    }
    return null;
  }

  bool get canStart => validationError == null;
  void select(PreviewCategory value) {
    selected = value;
    notifyListeners();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void setDifficulty(String value) {
    difficulty = value;
    notifyListeners();
  }

  void setAmount(int value) {
    amount = value;
    notifyListeners();
  }

  void setOpponent(String value) {
    opponent = value;
    notifyListeners();
  }

  void setName(int index, String value) {
    names[index] = value;
    notifyListeners();
  }

  void addPlayer() {
    if (names.length < 4) names.add('');
    notifyListeners();
  }

  void removePlayer(int index) {
    if (names.length > 2) names.removeAt(index);
    notifyListeners();
  }

  QuizConfig? buildConfig() => !canStart
      ? null
      : QuizConfig(
          mode: mode,
          category: selected!,
          difficulty: difficulty,
          amount: amount,
          playerNames: mode == QuizMode.passPlay
              ? List.unmodifiable(names.map((n) => n.trim()))
              : const [],
          opponent: opponent.trim(),
        );
}
