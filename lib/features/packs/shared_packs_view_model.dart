import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/question_pack.dart';
import '../../data/repositories/pack_repository.dart';

/// State for "Shared packs": what is saved on the phone and what is online.
class SharedPacksViewModel extends ChangeNotifier {
  final PackRepository repository;
  final String playerId;

  SharedPacksViewModel(this.repository, this.playerId);

  bool isLoading = true; // the online list
  String? errorMessage; // why the online list could not be read
  List<QuestionPack> downloaded = [];
  List<QuestionPack> online = [];
  Set<String> _ownIds = {};
  final Set<String> _downloading = {};
  bool _disposed = false;

  /// True for the player's own pack, which has no download button.
  bool isOwn(String id) => _ownIds.contains(id);

  /// True when a copy is on the phone, so the button says "Update".
  bool isDownloaded(String id) => downloaded.any((pack) => pack.id == id);

  /// True while this pack is being fetched.
  bool isDownloading(String id) => _downloading.contains(id);

  /// Shows the saved packs first, so they appear even without a connection.
  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    await _readPhone();
    notifyListeners();

    try {
      online = await repository.sharedPacks();
    } on AppException catch (error) {
      online = [];
      errorMessage = error.message;
    } catch (error) {
      debugPrint('Could not load shared packs: $error');
      online = [];
      errorMessage = 'Shared packs could not be loaded.';
    }
    isLoading = false;
    notifyListeners();
  }

  /// Returns null once the pack is saved on the phone, otherwise why not.
  Future<String?> download(String id) async {
    _downloading.add(id);
    notifyListeners();
    try {
      await repository.downloadPack(id, playerId: playerId);
      await _readPhone();
      return null;
    } on AppException catch (error) {
      return error.message;
    } catch (error) {
      debugPrint('Could not download the pack: $error');
      return 'Try again.';
    } finally {
      _downloading.remove(id);
      notifyListeners();
    }
  }

  Future<void> _readPhone() async {
    try {
      downloaded = await repository.downloadedPacks(playerId);
      final own = await repository.getPacks(playerId);
      _ownIds = {for (final pack in own) pack.id};
    } catch (error) {
      debugPrint('Could not read saved packs: $error');
    }
  }

  // The screen can be closed while a cloud call is still running.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
