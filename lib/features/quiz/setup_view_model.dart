import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../../core/errors/app_exception.dart';
import '../../data/repositories/category_repository.dart';
import 'quiz_config.dart';
import '../../domain/validators.dart';
import '../../data/models/category.dart';

// State of the Game Setup screen. The categories come from the Open Trivia DB
// API through CategoryRepository (with the SQLite copy when offline).
class SetupViewModel extends ChangeNotifier {
  SetupViewModel({required this.mode, required this.categoryRepository});
  final QuizMode mode;
  final CategoryRepository categoryRepository;

  List<Category> categories = [];
  bool loadingCategories = true;
  String? error;

  /// Loads the category list (called once when the screen opens).
  Future<void> loadCategories() async {
    loadingCategories = true;
    error = null;
    notifyListeners();
    try {
      final list = await categoryRepository.getCategories();
      categories = list;
      if (mode == QuizMode.daily && categories.isNotEmpty) {
        final sorted = List<Category>.of(categories)
          ..sort((a, b) => a.id.compareTo(b.id));
        final day =
            DateTime.utc(
              dailyDate.year,
              dailyDate.month,
              dailyDate.day,
            ).millisecondsSinceEpoch ~/
            Duration.millisecondsPerDay;
        selected = sorted[day % sorted.length];
      }
    } on AppException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Categories could not be loaded. Please try again.';
    }
    if (_disposed) return;
    loadingCategories = false;
    notifyListeners();
  }

  Category? selected;
  final DateTime dailyDate = DateTime.now();
  String difficulty = 'medium';
  int amount = 10;
  String search = '';
  String opponent = '';
  final names = ['', ''];
  bool get starting => false;
  Duration get estimatedDuration => Duration(seconds: 20 * amount);
  List<Category> get filtered => categories
      .where((c) => c.name.toLowerCase().contains(search.trim().toLowerCase()))
      .toList();

  String? get validationError {
    if (selected == null) return 'Choose a category';
    if (!['easy', 'medium', 'hard'].contains(difficulty)) {
      return 'Choose a difficulty';
    }
    if (amount < 5 || amount > 50) return 'Choose 5-50 questions';
    if (mode == QuizMode.passPlay) return Validators.playerNames(names);
    if (mode == QuizMode.challenge) return Validators.nickname(opponent);
    return null;
  }

  bool get canStart => !loadingCategories && validationError == null;
  void select(Category value) {
    if (mode == QuizMode.daily) return;
    selected = value;
    notifyListeners();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void setDifficulty(String value) {
    if (mode == QuizMode.daily) return;
    difficulty = value;
    notifyListeners();
  }

  void setAmount(int value) {
    if (mode == QuizMode.daily) return;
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

  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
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
          dailyDate: mode == QuizMode.daily ? dailyDate : null,
        );
}
