import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/rules/competition_rules.dart';
import '../../data/models/leaderboard_entry.dart';
import '../../data/repositories/leaderboard_repository.dart';

/// Holds the global/weekly leaderboard state. It lives above the widgets, so
/// the selected tab survives screen rotation.
class LeaderboardViewModel extends ChangeNotifier {
  LeaderboardViewModel(
    this._repository, {
    required this.currentPlayerId,
    this.isGuest = false,
    this.onSyncPending,
  });

  final LeaderboardRepository _repository;
  final String currentPlayerId;
  final bool isGuest;
  final Future<void> Function()? onSyncPending;

  LeaderboardPeriod _period = LeaderboardPeriod.global;
  List<RankedEntry> _ranked = const [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _disposed = false;

  LeaderboardPeriod get period => _period;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<RankedEntry> get ranked => _ranked;
  bool get isCloudBacked => _repository.isCloudBacked;
  bool get requiresSignIn => isGuest && _repository.isCloudBacked;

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

  /// Short spoken summary for text-to-speech on the leaderboards screen.
  String speechSummary() {
    final label = _period == LeaderboardPeriod.global ? 'global' : 'weekly';
    final mine = myEntry;
    if (mine != null) {
      return 'You are ranked number ${mine.rank} on the $label leaderboard '
          'with ${mine.entry.points} points.';
    }
    if (_ranked.isNotEmpty) {
      final top = _ranked.first.entry;
      return 'Top player on the $label leaderboard is ${top.nickname} '
          'with ${top.points} points.';
    }
    return 'There are no scores on the $label leaderboard yet.';
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();
    if (requiresSignIn) {
      _ranked = const [];
      _isLoading = false;
      _notify();
      return;
    }
    try {
      final entries = await _repository.fetch(_period);
      _ranked = LeaderboardRules.rank(entries);
    } on AppException catch (e) {
      _ranked = const [];
      _errorMessage = e.message;
    } catch (_) {
      _ranked = const [];
      _errorMessage = 'Could not load the leaderboard. Please try again.';
    }
    _isLoading = false;
    _notify();
  }

  /// Syncs any queued local scores first, then reloads the active table.
  Future<void> refresh() async {
    if (!isGuest && onSyncPending != null) {
      try {
        await onSyncPending!();
      } catch (_) {
        // Still try reloading the latest board even if sync failed.
      }
    }
    await load();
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
