// Turns a spoken sentence into the screen it asks for.
// Example: "open the leaderboard" -> '/leaderboards'.
class VoiceParser {
  VoiceParser._();

  static const _commands = {
    'solo': '/setup',
    'pass': '/pass-and-play',
    'arena': '/arena',
    'challenge': '/arena',
    'leaderboard': '/leaderboards',
    'profile': '/profile',
    'pack': '/packs',
    'settings': '/settings',
    'home': '/home',
  };

  /// Returns the route for the first known word, or null if none is found.
  static String? matchCommand(String spoken) {
    final text = spoken.toLowerCase();
    for (final command in _commands.entries) {
      if (text.contains(command.key)) return command.value;
    }
    return null;
  }
}
