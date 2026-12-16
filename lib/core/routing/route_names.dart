/// The paths of screens the home buttons open.
/// Member 1 registers these paths in the app's router.
class RouteNames {
  static const setup = '/setup';
  static const passAndPlay = '/pass-and-play';
  static const arena = '/arena';
  static const packs = '/packs';

  // Competition (Member 4).
  static const leaderboards = '/leaderboards';

  /// One challenge's detail screen, e.g. `/arena/challenge/c2`.
  static String challengeDetail(String id) => '$arena/challenge/$id';
}
