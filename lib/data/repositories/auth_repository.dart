import '../../core/errors/app_exception.dart';
import '../../core/utils/cloud_guard.dart';
import '../../domain/validators.dart';
import '../datasources/cloud_data_source.dart';
import '../datasources/firebase_auth_source.dart';
import '../datasources/match_local_data_source.dart';
import '../models/player.dart';
import '../models/player_profile.dart';
import 'settings_repository.dart';

// Sign-in, registration and guest mode. [auth] and [cloud] are null when Firebase is not configured, in which case only guest mode is available.
class AuthRepository {
  AuthRepository({
    required FirebaseAuthSource? authSource,
    required CloudDataSource? cloudData,
    required this._local,
    required this._settings,
  }) : _auth = authSource,
       _cloud = cloudData;

  final FirebaseAuthSource? _auth;
  final CloudDataSource? _cloud;
  final MatchLocalDataSource _local;
  final SettingsRepository _settings;
  // late final FirebaseAuthSource source = auth==null ? throw const AuthException('Cloud sign-in is not configured. Continue as guest.'): auth;

  bool get cloudAvailable => _auth != null && _cloud != null;

  FirebaseAuthSource get authDataSource => _requireAuthSource();
  CloudDataSource get cloudDataSource => _requireCloudSource();

  // Restores the previous session at app start (Firebase user or guest).
  Future<PlayerProfile?> restoreSession() async {
    final user = _auth?.currentUser;
    if (user != null) {
      return await _readLocal(user.uid) ?? await _loadCloudProfile(user.uid);
    }
    if (_settings.isGuest) {
      return await _readLocal(PlayerProfile.guestId) ?? await _saveGuest();
    }
    return null;
  }

  Future<PlayerProfile> signIn(String email, String password) async {
    // final source = _requireCloud();
    final user = await authDataSource.signIn(email, password);
    return await _readLocal(user.uid) ?? await _loadCloudProfile(user.uid);
  }

  Future<PlayerProfile> register({
    required String nickname,
    required String email,
    required String password,
  }) async {
    // final source = _requireCloud();
    final nicknameError = Validators.nickname(nickname);
    if (nicknameError != null) throw AuthException(nicknameError);
    if (!await cloudGuard(() => cloudDataSource.isNicknameFree(nickname))) {
      throw const AuthException('This nickname is already taken.');
    }
    final user = await authDataSource.register(email, password);
    final profile = PlayerProfile(
      id: user.uid,
      nickname: nickname.trim(),
      email: email.trim(),
      createdAt: DateTime.now(),
    );
    try {
      await cloudGuard(() => cloudDataSource.createProfile(profile));
    } on AppException {
      await _rollback();
      rethrow;
    }
    await _saveLocal(profile);
    await _settings.setGuest(false);
    return profile;
  }

  Future<PlayerProfile> continueAsGuest() async {
    await _settings.setGuest(true);
    return await _readLocal(PlayerProfile.guestId) ?? await _saveGuest();
  }

  Future<void> sendPasswordReset(String email) {
    // final source = _requireCloud();
    return authDataSource.sendPasswordReset(email);
  }

  Future<void> signOut() async {
    await _auth?.signOut();
    await _settings.setGuest(false);
  }

  FirebaseAuthSource _requireAuthSource() {
    final source = _auth;
    if (source == null || _cloud == null) {
      throw const AuthException(
        'Cloud sign-in is not configured. Continue as guest.',
      );
    }
    return source;
  }

  CloudDataSource _requireCloudSource() {
    final cloudDataSource = _cloud;
    if (_auth == null || cloudDataSource == null) {
      throw const AuthException(
        'Cloud sign-in is not configured. Continue as guest.',
      );
    }
    return cloudDataSource;
  }

  Future<void> _rollback() async {
    try {
      await authDataSource.deleteCurrentUser();
    } on AppException {
      await authDataSource.signOut();
    }
  }

  Future<PlayerProfile> _saveGuest() async {
    // this is just a named constructor to create a guest profile with default values.
    final guest = PlayerProfile.guest();
    await _saveLocal(guest);
    return guest;
  }

  // The cloud uses PlayerProfile (with email and role); the local players
  // table stores Member 5's Player. These two helpers convert between them
  // and remember who is playing, so Home and Profile load the right player.
  Future<PlayerProfile?> _readLocal(String id) async {
    final p = await _local.getPlayer(id);
    if (p == null) return null;
    await _settings.setCurrentPlayerId(p.id);
    return PlayerProfile(
      id: p.id,
      nickname: p.nickname,
      email: '',
      createdAt: DateTime.now(),
      xp: p.xp,
      level: p.level,
      currentStreak: p.currentStreak,
      longestStreak: p.longestStreak,
      lastPlayedOn: p.lastPlayedDate?.toIso8601String(),
    );
  }

  Future<void> _saveLocal(PlayerProfile p) async {
    await _local.savePlayer(
      Player(
        id: p.id,
        nickname: p.nickname,
        xp: p.xp,
        level: p.level,
        currentStreak: p.currentStreak,
        longestStreak: p.longestStreak,
        lastPlayedDate: DateTime.tryParse(p.lastPlayedOn ?? ''),
      ),
    );
    await _settings.setCurrentPlayerId(p.id);
  }

  Future<PlayerProfile> _loadCloudProfile(String uid) async {
    final remote = await cloudGuard(() => cloudDataSource.getProfile(uid));

    if (remote == null) {
      await authDataSource.signOut();
      throw const AppException(
        'Your account profile is missing. Please sign in again or contact support.',
      );
    }

    await _saveLocal(remote);
    return remote;
  }
}
