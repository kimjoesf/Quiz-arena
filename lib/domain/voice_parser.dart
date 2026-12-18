// Turns a spoken sentence into the screen it asks for.
// Example: "open the leaderboard" -> '/leaderboards'.
class VoiceParser {
  VoiceParser._();

  static String _normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // Match exact visible text or a full option phrase. Ambiguous input is ignored.
  static int? matchAnswer(
    String spoken,
    List<String> options, {
    Set<int> hidden = const {},
  }) {
    final text = _normalize(spoken);
    if (text.isEmpty) return null;
    final matches = <int>{};
    const labels = [
      ['a', '1', 'one', 'first'],
      ['b', '2', 'two', 'second'],
      ['c', '3', 'three', 'third'],
      ['d', '4', 'four', 'fourth'],
    ];
    for (var i = 0; i < options.length && i < 4; i++) {
      if (hidden.contains(i)) continue;
      if (_normalize(options[i]) == text) matches.add(i);
      for (final label in labels[i]) {
        if (text == label ||
            text == 'option $label' ||
            text == 'answer $label' ||
            text == 'the $label answer' ||
            text == 'the $label option') {
          matches.add(i);
        }
      }
    }
    return matches.length == 1 ? matches.first : null;
  }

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
