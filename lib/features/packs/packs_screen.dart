import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/question_pack.dart';
import 'pack_voice_buttons.dart';
import 'packs_view_model.dart';
import '../quiz/quiz_config.dart';

/// The list of the user's question packs, with create, edit, share and delete.
class PacksScreen extends StatelessWidget {
  const PacksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PacksViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My packs'),
        actions: [
          const PackVoiceButtons(),
          IconButton(
            tooltip: 'Shared packs',
            icon: const Icon(Icons.public),
            onPressed: () => context.push('/packs/shared'),
          ),
          SizedBox(width: context.spacing.sm),
        ],
      ),
      floatingActionButton:
          vm.isLoading || vm.errorMessage != null || vm.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push('/packs/edit'),
              icon: const Icon(Icons.add),
              label: const Text('New pack'),
            ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.errorMessage != null
          ? _ErrorState(message: vm.errorMessage!)
          : vm.isEmpty
          ? const _EmptyState()
          : _PackList(packs: vm.packs),
    );
  }
}

/// Shown when the packs could not be read, with a way to try again.
class _ErrorState extends StatelessWidget {
  final String message;

  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    final space = context.spacing;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: space.xl * 2,
              color: context.colors.error,
            ),
            SizedBox(height: space.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.text.titleMedium,
            ),
            SizedBox(height: space.lg),
            FilledButton.icon(
              onPressed: () => context.read<PacksViewModel>().load(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when the user has no packs yet.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final space = context.spacing;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(space.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: space.maxContentWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.collections_bookmark_outlined,
                size: space.xl * 2,
                color: context.colors.onSurfaceVariant,
              ),
              SizedBox(height: space.md),
              Text('No packs yet', style: context.text.titleLarge),
              SizedBox(height: space.sm),
              Text(
                'Create your own set of questions and share it with friends.',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              SizedBox(height: space.lg),
              FilledButton.icon(
                onPressed: () => context.push('/packs/edit'),
                icon: const Icon(Icons.add),
                label: const Text('Create a pack'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One column of cards on a phone, two columns on a wide screen.
class _PackList extends StatelessWidget {
  final List<QuestionPack> packs;

  const _PackList({required this.packs});

  @override
  Widget build(BuildContext context) {
    final space = context.spacing;
    final wide = context.isWide;
    final maxWidth = wide ? space.maxWideWidth : space.maxContentWidth;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SingleChildScrollView(
          // Extra bottom space keeps the last card clear of the button.
          padding: EdgeInsets.fromLTRB(
            space.md,
            space.md,
            space.md,
            space.xl * 3,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = wide
                  ? (constraints.maxWidth - space.md) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: space.md,
                runSpacing: space.md,
                children: [
                  for (final pack in packs)
                    SizedBox(
                      width: cardWidth,
                      child: _PackCard(pack: pack),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A single pack: title, description, question count, status and actions.
class _PackCard extends StatelessWidget {
  final QuestionPack pack;

  const _PackCard({required this.pack});

  @override
  Widget build(BuildContext context) {
    final space = context.spacing;
    final count = pack.questions.length;
    // Editing and deleting are off while the pack is uploading.
    final sharing = context.watch<PacksViewModel>().isSharing(pack.id);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pack.title, style: context.text.titleMedium),
            SizedBox(height: space.xs),
            Text(
              pack.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            SizedBox(height: space.md),
            Row(
              children: [
                Icon(
                  Icons.quiz_outlined,
                  size: space.md,
                  color: context.colors.onSurfaceVariant,
                ),
                SizedBox(width: space.xs),
                Text(
                  count == 1 ? '1 question' : '$count questions',
                  style: context.text.bodyMedium,
                ),
                SizedBox(width: space.md),
                Flexible(child: _StatusChip(status: pack.status)),
              ],
            ),
            SizedBox(height: space.sm),
            OutlinedButton.icon(
              onPressed: pack.questions.isEmpty
                  ? null
                  : () =>
                        context.push('/quiz', extra: QuizConfig.fromPack(pack)),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Play pack'),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: sharing
                      ? null
                      : () => context.push('/packs/edit', extra: pack),
                ),
                IconButton(
                  tooltip: 'Share',
                  icon: sharing
                      ? SizedBox.square(
                          dimension: space.lg,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.share_outlined),
                  onPressed: sharing ? null : () => _share(context),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: Icon(Icons.delete_outline, color: context.colors.error),
                  onPressed: sharing ? null : () => _confirmDelete(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _share(BuildContext context) async {
    final vm = context.read<PacksViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final problem = await vm.publish(pack.id);
    final String message;
    if (problem != null) {
      message = '"${pack.title}" was not shared. $problem';
    } else if (vm.isWaiting(pack.id)) {
      message = '"${pack.title}" will be shared when you are online';
    } else {
      message = '"${pack.title}" is now shared';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final vm = context.read<PacksViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete pack?'),
        content: Text('"${pack.title}" and its questions will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Delete',
              style: TextStyle(color: dialogContext.colors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final deleted = await vm.delete(pack.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? '"${pack.title}" deleted'
              : 'Could not delete "${pack.title}". Try again.',
        ),
      ),
    );
  }
}

/// Small label: green for published packs, amber for drafts, and the theme's
/// primary colour for packs waiting to upload.
class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final space = context.spacing;
    final (label, color) = switch (status) {
      'published' => ('Published', context.quizColors.success),
      'waiting' => ('Waiting to upload', context.colors.primary),
      _ => ('Draft', context.quizColors.warning),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: space.sm, vertical: space.xs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(space.radius),
      ),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(color: color),
      ),
    );
  }
}
