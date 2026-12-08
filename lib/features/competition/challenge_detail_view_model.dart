import 'package:flutter/foundation.dart';

import '../../core/rules/competition_rules.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';

/// Loads one challenge for the detail screen and works out the winner.
class ChallengeDetailViewModel extends ChangeNotifier {
  ChallengeDetailViewModel(this._repository, this.challengeId);

  final ChallengeRepository _repository;
  final String challengeId;

  Challenge? _challenge;
  bool _isLoading = true;
  bool _disposed = false;

  Challenge? get challenge => _challenge;
  bool get isLoading => _isLoading;
  bool get notFound => !_isLoading && _challenge == null;

  /// Null while the result is still missing.
  ChallengeWinner? get winner {
    final current = _challenge;
    return current == null ? null : ChallengeRules.winner(current);
  }

  Future<void> load() async {
    _isLoading = true;
    _notify();
    _challenge = await _repository.findById(challengeId);
    _isLoading = false;
    _notify();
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
