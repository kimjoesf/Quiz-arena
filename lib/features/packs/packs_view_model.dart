import 'package:flutter/foundation.dart';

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

  List<QuestionPack> get packs => List.unmodifiable(_packs);

  bool get isEmpty => _packs.isEmpty;

  /// Whose packs these are. Before sign-in this is the guest.
  String get currentPlayerId =>
      settings.currentPlayerId ?? PlayerProfile.guestId;

  /// Reads the packs, showing the spinner meanwhile. Also used by "Retry".
  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    await _refresh();
  }

  /// Adds or updates a pack. Returns false if it could not be saved.
  Future<bool> save(QuestionPack pack) =>
      _change(() => repository.savePack(pack));

  /// Returns false if the pack could not be deleted.
  Future<bool> delete(String id) => _change(() => repository.deletePack(id));

  /// Shares a pack by marking it as published. Returns false on failure.
  Future<bool> publish(String id) => _change(() async {
    final pack = _packs.firstWhere((p) => p.id == id);
    await repository.savePack(
      pack.copyWith(status: 'published', updatedAt: DateTime.now().toUtc()),
    );
  });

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
