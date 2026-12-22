/// What can be said on "My packs".
enum PackAction { newPack, sharedPacks, open }

/// For [PackAction.open], index is the pack's place in the list of titles,
/// or null when no single pack has that name.
typedef PackCommand = ({PackAction action, int? index});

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

  /// Understands "new pack", "shared packs" and "open" followed by a name.
  static PackCommand? matchPackCommand(String spoken, List<String> titles) {
    final text = _normalize(spoken);
    if (text == 'new pack') return (action: PackAction.newPack, index: null);
    if (text == 'shared packs' || text == 'shared pack') {
      return (action: PackAction.sharedPacks, index: null);
    }
    if (!text.startsWith('open ')) return null;

    final name = text.substring('open '.length);
    List<int> named(String wanted) => [
      for (var i = 0; i < titles.length; i++)
        if (_normalize(titles[i]) == wanted) i,
    ];
    var matches = named(name);
    // "open capitals pack" also means the pack called "Capitals".
    if (matches.isEmpty && name.endsWith(' pack')) {
      matches = named(name.substring(0, name.length - ' pack'.length));
    }
    return (
      action: PackAction.open,
      index: matches.length == 1 ? matches.first : null,
    );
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
