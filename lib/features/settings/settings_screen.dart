import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';

import '../../data/repositories/settings_repository.dart';
import '../auth/auth_view_model.dart';
import 'settings_view_model.dart';

AuthViewModel? _maybeAuth(BuildContext context) {
  try {
    return context.watch<AuthViewModel>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// Theme choice plus voice and notification switches.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final auth = _maybeAuth(context);

    // One switch row. Keeps the list below short.
    Widget settingSwitch(String title, String key) => SwitchListTile(
      title: Text(title),
      value: vm.isOn(key),
      onChanged: (value) => vm.setSwitch(key, value),
    );

    // A reminder switch: asks for permission when turned on.
    Widget reminderSwitch(String title, String key) => SwitchListTile(
      title: Text(title),
      value: vm.isOn(key),
      onChanged: (value) async {
        final messenger = ScaffoldMessenger.of(context);
        if (!await vm.setReminder(key, value)) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Allow notifications to get reminders.'),
            ),
          );
        }
      },
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Theme'),
            subtitle: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {vm.themeMode},
              onSelectionChanged: (choice) => vm.setThemeMode(choice.first),
            ),
          ),
          const Divider(),
          settingSwitch('Read questions aloud', SettingKeys.readQuestionsAloud),
          settingSwitch('Answer by voice', SettingKeys.voiceAnswers),
          const Divider(),
          reminderSwitch('Daily challenge reminder', SettingKeys.dailyReminder),
          settingSwitch('Challenge alerts', SettingKeys.challengeAlerts),
          reminderSwitch('Streak reminder', SettingKeys.streakReminder),
          if (auth != null && auth.status == AuthStatus.signedIn) ...[
            const Divider(),
            ListTile(
              leading: Icon(
                Icons.logout,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                auth.isGuest ? 'Exit guest mode' : 'Sign out',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              subtitle: auth.player == null
                  ? null
                  : Text('Signed in as ${auth.player!.nickname}'),
              onTap: () => auth.isGuest
                  ? auth.signOut()
                  : _confirmSignOut(context, auth),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, AuthViewModel auth) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your game history stays on this phone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await auth.signOut();
    if (context.mounted) context.go(RouteNames.login);
  }
}
