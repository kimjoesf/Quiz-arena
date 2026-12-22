import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/match_record.dart';
import '../../data/repositories/match_repository.dart';

/// Uploads queued scores (pending_scores) to the cloud, one row at a time.
/// Notifies listeners after each run so Home can refresh its count.
class SyncService extends ChangeNotifier {
  SyncService({
    required this.matches,
    required this.upload,
    required this.signedInUserId,
    required this.connectivity,
  });

  final MatchRepository matches;
  final Future<bool> Function(MatchUpload) upload;

  /// The signed-in user's id, or null (signed out or guest: nothing syncs).
  final String? Function() signedInUserId;
  final Stream<List<ConnectivityResult>> connectivity;

  static const maxAttempts = 5;

  Future<void>? _running;
  Timer? _retry;
  StreamSubscription<List<ConnectivityResult>>? _online;
  int _failedRuns = 0;

  /// Call once at app start.
  Future<void> start() async {
    await matches.resetStuckUploads();
    _online = connectivity.listen((result) {
      if (!result.contains(ConnectivityResult.none)) sync();
    });
    await sync();
  }

  /// Runs one sync, or returns the one already running.
  Future<void> sync() =>
      _running ??= _run().whenComplete(() => _running = null);

  Future<void> _run() async {
    final userId = signedInUserId();
    if (userId == null) return;
    _retry?.cancel();

    for (final row in await matches.getPendingScores(userId)) {
      await matches.markUploading(row.id);
      try {
        await upload(row.upload); // false = already uploaded: also done
        await matches.deletePendingScore(row.id);
      } catch (e) {
        await matches.recordUploadFailure(row.id, '$e', maxAttempts);
        // Stop here and try again later: 2s, 4s, 8s ... at most 64s.
        _failedRuns++;
        _retry = Timer(
          Duration(seconds: pow(2, min(_failedRuns, 6)).toInt()),
          sync,
        );
        notifyListeners();
        return;
      }
    }
    _failedRuns = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _retry?.cancel();
    _online?.cancel();
    super.dispose();
  }
}
