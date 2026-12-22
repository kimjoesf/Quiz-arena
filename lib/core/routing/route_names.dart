/// Centralized route paths registered in the app's router.
class RouteNames {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const recover = '/recover';

  static const home = '/home';
  static const profile = '/profile';
  static const settings = '/settings';

  static const setup = '/setup';
  static const dailySetup = '/setup/daily';
  static const passAndPlay = '/pass-and-play';

  static const quiz = '/quiz';
  static const results = '/results';

  static const packs = '/packs';
  static const sharedPacks = '/packs/shared';
  static const editPack = '/packs/edit';

  static const arena = '/arena';
  static const leaderboards = '/leaderboards';

  /// One challenge's detail screen, e.g. `/arena/challenge/c2`.
  static String challengeDetail(String id) => '$arena/challenge/$id';
}
