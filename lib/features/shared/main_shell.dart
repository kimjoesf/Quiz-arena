import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';

// Navigation frame: a bottom bar on phones, a side rail on tablets and landscape.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.sports_mma_outlined, Icons.sports_mma_rounded, 'Arena'),
    (Icons.leaderboard_outlined, Icons.leaderboard_rounded, 'Leaderboards'),
    (Icons.person_outline, Icons.person_rounded, 'Profile'),
  ];

  void _select(int index) => shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    if (context.isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final (icon, selected, label) in _items)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: Text(label),
                  ),
              ],
            ),
            Expanded(child: shell),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _select,
        destinations: [
          for (final (icon, selected, label) in _items)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: label,
            ),
        ],
      ),
    );
  }
}


// - the entire statefull shell routing simply: it composes of 4 parts: 
// - statefull shell branch --> which is each screen like each tab having its own navigation stack or history .
/* - statefull shell route --> it brings the branches together and provides the indexed stack to manage the navigation history and the current selected branch.
statefull navigator shell --> which gives the actual control of the shell route management 
that the StatefulShellRoute.indexedStack actually does like StatefulShellRoute.indexedStack 
 did the managment and know what is the branch should be currently displayed without the shell navigator that go router actually created there is noway to access this data .
 */   
// - and last the main shell the parent layout wrapping all the tabs .
