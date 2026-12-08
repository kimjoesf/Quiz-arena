import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

// Visible voice entry points only; device speech integration is a later task.
class PreviewVoiceButton extends StatelessWidget {
  const PreviewVoiceButton({super.key, this.readAloud = false});
  final bool readAloud;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: readAloud ? 'Read question aloud' : 'Voice command',
    icon: Icon(readAloud ? Icons.volume_up_rounded : Icons.mic_rounded),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(readAloud ? 'Read question aloud' : 'Voice controls'),
        content: Text(
          readAloud
              ? 'The question and four options will be read aloud. Device audio will be connected in a later milestone.'
              : 'Say "A", "option B", or the answer text. Device speech will be connected in a later milestone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
}

// Adapted from the complete project's shared widgets, scoped to Member 2.
class QuizContent extends StatelessWidget {
  const QuizContent({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: context.spacing.maxWideWidth),
      child: Padding(padding: EdgeInsets.all(context.spacing.md), child: child),
    ),
  );
}

class QuizStatTile extends StatelessWidget {
  const QuizStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: EdgeInsets.all(context.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.colors.primary),
          SizedBox(height: context.spacing.sm),
          Text(value, style: context.text.headlineSmall),
          Text(label, style: context.text.bodySmall),
        ],
      ),
    ),
  );
}
