import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';

import '../../data/repositories/settings_repository.dart';
import '../auth/auth_view_model.dart';
import 'settings_view_model.dart';

/// Theme choice plus voice and notification switches.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final auth = context.watch<AuthViewModel>();

    // One switch row. Keeps the list below short.
    Widget settingSwitch(String title, String key) => SwitchListTile(
      title: Text(title),
      value: vm.isOn(key),
      onChanged: (value) => vm.setSwitch(key, value),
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
          settingSwitch('Daily challenge reminder', SettingKeys.dailyReminder),
          settingSwitch('Challenge alerts', SettingKeys.challengeAlerts),
          settingSwitch('Streak reminder', SettingKeys.streakReminder),
          if (auth.status == AuthStatus.signedIn && !auth.isGuest) ...[
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign out'),
              onTap: () => _confirmSignOut(context, auth),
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
