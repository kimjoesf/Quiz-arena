import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/services/speech_service.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/voice_parser.dart';

// Centers content and limits its width on tablets.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({super.key, required this.child, this.wide = false});
  final Widget child;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: wide ? s.maxWideWidth : s.maxContentWidth,
        ),
        child: Padding(padding: EdgeInsets.all(s.md), child: child),
      ),
    );
  }
}

// Error message with an optional retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(s.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: context.colors.onSurfaceVariant,
            ),
            SizedBox(height: s.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge,
            ),
            if (onRetry != null) ...[
              SizedBox(height: s.md),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(160, 48),
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.name, this.radius = 22});
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: context.colors.primary.withValues(alpha: 0.18),
    child: Text(
      name.isEmpty ? '?' : name[0].toUpperCase(),
      style: context.text.titleMedium?.copyWith(color: context.colors.primary),
    ),
  );
}

// Microphone button for the main screens: say "leaderboard", "profile", "solo"...
class VoiceCommandButton extends StatelessWidget {
  const VoiceCommandButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Voice command',
    icon: const Icon(Icons.mic_rounded),
    onPressed: () async {
      final messenger = ScaffoldMessenger.of(context);
      final router = GoRouter.of(context);
      final speech = context.read<SpeechService>();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Listening... say "solo", "arena", "leaderboard", "profile" or "packs"',
          ),
        ),
      );
      final spoken = await speech.listen();
      if (!context.mounted) return;
      messenger.hideCurrentSnackBar();
      final route = spoken == null ? null : VoiceParser.matchCommand(spoken);
      if (route == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              spoken == null
                  ? 'Voice input is not available.'
                  : 'Sorry, I did not understand "$spoken".',
            ),
          ),
        );
      } else {
        const tabs = ['/home', '/arena', '/leaderboards', '/profile'];
        tabs.contains(route) ? router.go(route) : router.push(route);
      }
    },
  );
}

// Icon + value + label card used for statistics.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(s.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: context.colors.primary),
            SizedBox(height: s.sm),
            Text(value, style: context.text.headlineSmall),
            Text(
              label,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
