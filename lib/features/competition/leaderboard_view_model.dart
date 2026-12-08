import 'package:flutter/foundation.dart';

import '../../core/rules/competition_rules.dart';
import '../../data/models/leaderboard_entry.dart';
import '../../data/repositories/leaderboard_repository.dart';

/// Holds the global/weekly leaderboard state. It lives above the widgets, so
/// the selected tab survives screen rotation.
class LeaderboardViewModel extends ChangeNotifier {
  LeaderboardViewModel(this._repository, {required this.currentPlayerId});

  final LeaderboardRepository _repository;
  final String currentPlayerId;

  LeaderboardPeriod _period = LeaderboardPeriod.global;
  List<RankedEntry> _ranked = const [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _disposed = false;

  LeaderboardPeriod get period => _period;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<RankedEntry> get ranked => _ranked;

  /// The top three players, shown as the podium.
  List<RankedEntry> get podium => _ranked.take(3).toList();

  /// Everyone below the podium.
  List<RankedEntry> get others => _ranked.skip(3).toList();

  /// The current player's row, or null when they are not on this board yet.
  RankedEntry? get myEntry {
    for (final row in _ranked) {
      if (row.entry.playerId == currentPlayerId) return row;
    }
    return null;
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();
    try {
      final entries = await _repository.fetch(_period);
      _ranked = LeaderboardRules.rank(entries);
    } catch (_) {
      _errorMessage = 'Could not load the leaderboard. Please try again.';
    }
    _isLoading = false;
    _notify();
  }

  /// Switches between Global and Weekly and loads that table.
  Future<void> setPeriod(LeaderboardPeriod period) async {
    if (period == _period) return;
    _period = period;
    await load();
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
