import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../quiz/quiz_config.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/question_pack.dart';
import 'packs_view_model.dart';
import 'shared_packs_view_model.dart';

/// Packs shared by other players: browse them and save them for offline use.
class SharedPacksScreen extends StatelessWidget {
  const SharedPacksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final packs = context.read<PacksViewModel>();
        return SharedPacksViewModel(packs.repository, packs.currentPlayerId)
          ..load();
      },
      child: const _SharedView(),
    );
  }
}

/// The page: saved packs first, then the online list with its states.
class _SharedView extends StatelessWidget {
  const _SharedView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SharedPacksViewModel>();
    final space = context.spacing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shared packs'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : vm.load,
          ),
          SizedBox(width: space.sm),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: space.maxContentWidth),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (vm.downloaded.isNotEmpty) ...[
                    Text('Saved on this phone', style: context.text.titleLarge),
                    for (final pack in vm.downloaded)
                      _SharedCard(pack: pack, saved: true),
                    SizedBox(height: space.lg),
                  ],
                  Text('Online', style: context.text.titleLarge),
                  SizedBox(height: space.sm),
                  if (vm.isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (vm.errorMessage != null) ...[
                    Text(vm.errorMessage!, textAlign: TextAlign.center),
                    SizedBox(height: space.sm),
                    OutlinedButton.icon(
                      onPressed: vm.load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ] else if (vm.online.isEmpty)
                    const Text(
                      'No shared packs found. Check your connection.',
                      textAlign: TextAlign.center,
                    )
                  else
                    for (final pack in vm.online)
                      _SharedCard(pack: pack, saved: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One shared pack, either saved on the phone or listed online.
class _SharedCard extends StatelessWidget {
  final QuestionPack pack;
  final bool saved;

  const _SharedCard({required this.pack, required this.saved});

  Future<void> _download(BuildContext context) async {
    final vm = context.read<SharedPacksViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final problem = await vm.download(pack.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          problem == null
              ? '"${pack.title}" saved for offline use'
              : '"${pack.title}" was not downloaded. $problem',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SharedPacksViewModel>();
    final space = context.spacing;

    return Card(
      margin: EdgeInsets.only(top: space.sm),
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
            SizedBox(height: space.sm),
            if (saved && pack.questions.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () =>
                    context.push('/quiz', extra: QuizConfig.fromPack(pack)),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play pack'),
              ),
            if (saved)
              Text(
                '${pack.questions.length} questions',
                style: context.text.bodyMedium,
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: vm.isOwn(pack.id)
                    ? Text('Your pack', style: context.text.labelLarge)
                    : vm.isDownloading(pack.id)
                    ? const CircularProgressIndicator()
                    : FilledButton.tonalIcon(
                        onPressed: () => _download(context),
                        icon: const Icon(Icons.download),
                        label: Text(
                          vm.isDownloaded(pack.id) ? 'Update' : 'Download',
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
