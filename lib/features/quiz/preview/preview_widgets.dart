import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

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
