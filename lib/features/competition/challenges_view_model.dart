import 'package:flutter/foundation.dart';

import '../../core/rules/competition_rules.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';

/// State for the Arena challenges screen: the Received/Sent tab, the selected
/// challenge (wide layouts) and the accept, decline and send actions.
class ChallengesViewModel extends ChangeNotifier {
  ChallengesViewModel(this._repository);

  final ChallengeRepository _repository;

  List<Challenge> _all = const [];
  ChallengeDirection _direction = ChallengeDirection.received;
  String? _selectedId;
  bool _isLoading = true;
  String? _errorMessage;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ChallengeDirection get direction => _direction;
  String? get selectedId => _selectedId;

  /// Challenges for the tab that is currently open.
  List<Challenge> get visible =>
      _all.where((c) => c.direction == _direction).toList();

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();
    try {
      _all = await _repository.fetchAll();
    } catch (_) {
      _errorMessage = 'Could not load challenges. Please try again.';
    }
    _isLoading = false;
    _notify();
  }

  void setDirection(ChallengeDirection direction) {
    if (direction == _direction) return;
    _direction = direction;
    _notify();
  }

  void select(String id) {
    _selectedId = id;
    _notify();
  }

  /// Accepts a received challenge.
  Future<void> accept(String id) => _respond(id, accept: true);

  /// Declines a received challenge.
  Future<void> decline(String id) => _respond(id, accept: false);

  Future<void> _respond(String id, {required bool accept}) async {
    await _repository.respond(id, accept: accept);
    await load();
  }

  /// Sends a challenge. Returns an error message to show the user, or null
  /// when it was sent. A sent challenge opens the Sent tab.
  Future<String?> sendChallenge({
    required String opponentName,
    required String category,
    required String difficulty,
    required int questionCount,
  }) async {
    final error =
        ChallengeRules.validateNickname(opponentName) ??
        ChallengeRules.validateQuestionCount(questionCount);
    if (error != null) return error;

    try {
      await _repository.sendChallenge(
        opponentName: opponentName,
        category: category,
        difficulty: difficulty,
        questionCount: questionCount,
      );
    } catch (_) {
      return 'Could not send the challenge. Please try again.';
    }
    _direction = ChallengeDirection.sent;
    await load();
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
