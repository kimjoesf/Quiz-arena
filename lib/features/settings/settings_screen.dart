import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
          if (auth != null && auth.player != null) ...[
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
              subtitle: Text('Signed in as ${auth.player!.nickname}'),
              onTap: () => auth.signOut(),
            ),
          ],
        ],
      ),
    );
  }
}
