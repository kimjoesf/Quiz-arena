import 'package:flutter/foundation.dart';

import 'quiz_config.dart';

// Local state for the MS1 layout. No network or challenge creation is performed.
class SetupViewModel extends ChangeNotifier {
  SetupViewModel({required this.mode});
  final QuizMode mode;
  final categories = const [
    PreviewCategory('9', 'General Knowledge'),
    PreviewCategory('17', 'Science & Nature'),
    PreviewCategory('18', 'Computers'),
    PreviewCategory('21', 'Sports'),
    PreviewCategory('22', 'Geography'),
    PreviewCategory('23', 'History'),
    PreviewCategory('11', 'Film'),
    PreviewCategory('12', 'Music'),
  ];
  PreviewCategory? selected;
  String difficulty = 'medium';
  int amount = 10;
  String search = '';
  String opponent = '';
  final names = ['', ''];
  String? get error => null;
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
