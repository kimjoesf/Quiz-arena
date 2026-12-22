import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/player_profile.dart';
import '../../data/models/question_pack.dart';
import '../../data/repositories/pack_repository.dart';
import '../../data/repositories/settings_repository.dart';

/// State for the packs list: the current player's saved packs.
class PacksViewModel extends ChangeNotifier {
  final PackRepository repository;
  final SettingsRepository settings;

  PacksViewModel(this.repository, this.settings);

  bool isLoading = true;
  String? errorMessage; // set when the packs could not be read
  List<QuestionPack> _packs = [];
  final Set<String> _sharing = {};
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  bool _disposed = false;

  /// True while this pack is being uploaded.
  bool isSharing(String id) => _sharing.contains(id);

  List<QuestionPack> get packs => List.unmodifiable(_packs);

  bool get isEmpty => _packs.isEmpty;

  /// True when this pack will be uploaded once there is a connection.
  bool isWaiting(String id) =>
      _packs.any((pack) => pack.id == id && pack.status == 'waiting');

  /// Whose packs these are. Before sign-in this is the guest.
  String get currentPlayerId =>
      settings.currentPlayerId ?? PlayerProfile.guestId;

  /// Reads the packs, showing the spinner meanwhile. Also used by "Retry".
  /// It runs at app start and after sign-in, so waiting packs are retried.
  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    await _refresh();
    // Not awaited: the list must not wait for the cloud.
    unawaited(retryUploads());
  }

  /// Uploads waiting packs each time the phone gets a connection.
  void retryUploadsWhen(Stream<List<ConnectivityResult>> changes) {
    _connectivity?.cancel();
    _connectivity = changes.listen((results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        unawaited(retryUploads());
      }
    }, onError: (Object error) => debugPrint('No connectivity info: $error'));
  }

  /// Sends the waiting packs, then shows their new status.
  Future<void> retryUploads() async {
    final waiting = _packs.any((pack) => pack.status == 'waiting');
    try {
      await repository.retryWaitingUploads();
    } catch (error) {
      debugPrint('Could not upload waiting packs: $error');
      return;
    }
    // Nothing on screen was waiting, so there is nothing new to show.
    if (waiting) await _refresh();
  }

  // A cloud call can finish after the view model is closed.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivity?.cancel();
    super.dispose();
  }

  /// Adds or updates a pack. Returns false if it could not be saved.
  Future<bool> save(QuestionPack pack) =>
      _change(() => repository.savePack(pack));

  /// Returns false if the pack could not be deleted.
  Future<bool> delete(String id) => _change(() => repository.deletePack(id));

  /// Uploads a pack. Returns null once it is shared or waiting to upload
  /// (see [isWaiting]), otherwise why it is not.
  Future<String?> publish(String id) async {
    _sharing.add(id);
    notifyListeners();
    try {
      await repository.publishPack(_packs.firstWhere((p) => p.id == id));
      await _refresh();
      return null;
    } on AppException catch (error) {
      return error.message;
    } catch (error) {
      debugPrint('Could not share the pack: $error');
      return 'Try again.';
    } finally {
      _sharing.remove(id);
      notifyListeners();
    }
  }

  /// Runs one write, then reads the list again so it matches the database.
  Future<bool> _change(Future<void> Function() write) async {
    try {
      await write();
    } catch (error) {
      debugPrint('Could not change packs: $error');
      return false;
    }
    await _refresh();
    return true;
  }

  Future<void> _refresh() async {
    try {
      _packs = await repository.getPacks(currentPlayerId);
      errorMessage = null;
    } catch (error) {
      debugPrint('Could not load packs: $error');
      errorMessage = 'Your packs could not be loaded.';
    }
    isLoading = false;
    notifyListeners();
  }
}
