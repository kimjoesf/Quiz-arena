import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/category_repository.dart';
import 'preview/preview_widgets.dart';
import 'quiz_config.dart';
import '../../data/models/category.dart';
import 'setup_view_model.dart';

const double _categoryPickerHeight = 300;

// Milestone 1 adaptation of the complete project's setup layout.
// The caller owns navigation; this screen has no auth, API or cloud dependency.
class SetupScreen extends StatelessWidget {
  const SetupScreen({
    super.key,
    this.mode = QuizMode.solo,
    required this.onStart,
  });
  final QuizMode mode;
  final ValueChanged<QuizConfig> onStart;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SetupViewModel(
      mode: mode,
      categoryRepository: context.read<CategoryRepository>(),
    )..loadCategories(),
    child: _SetupView(mode: mode, onStart: onStart),
  );
}

class _SetupView extends StatelessWidget {
  const _SetupView({required this.mode, required this.onStart});
  final ValueChanged<QuizConfig> onStart;
  final QuizMode mode;

  String get _title => switch (mode) {
    QuizMode.passPlay => 'Pass & Play',
    QuizMode.challenge => 'Challenge a Friend',
    QuizMode.daily => 'Daily Quiz',
    _ => 'Solo Quiz',
  };

  void _start(BuildContext context) {
    final vm = context.read<SetupViewModel>();
    final config = vm.buildConfig();
    if (config != null && context.mounted) {
      onStart(config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SetupViewModel>();
    final s = context.spacing;
    final picker = _CategoryPicker(vm: vm);
    final panel = _ConfigPanel(
      mode: mode,
      vm: vm,
      onStart: () => _start(context),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: const [PreviewVoiceButton()],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(s.md),
        child: Flex(
          direction: context.isWide ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: context.isWide
                  ? (MediaQuery.sizeOf(context).width - s.md * 3) * 0.55
                  : double.infinity,
              height: _categoryPickerHeight,
              child: picker,
            ),
            SizedBox(width: s.md, height: s.md),
            SizedBox(
              width: context.isWide
                  ? (MediaQuery.sizeOf(context).width - s.md * 3) * 0.45
                  : double.infinity,
              child: panel,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.vm});
  final SetupViewModel vm;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final categories = vm.filtered;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          initialValue: vm.search,
          decoration: const InputDecoration(
            labelText: 'Search categories',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: vm.setSearch,
        ),
        SizedBox(height: s.sm),
        if (vm.loadingCategories)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (categories.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(vm.error ?? 'No matching categories'),
                  if (vm.error != null)
                    TextButton(
                      onPressed: vm.loadCategories,
                      child: const Text('Retry'),
                    ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 72,
                mainAxisSpacing: s.sm,
                crossAxisSpacing: s.sm,
              ),
              itemCount: categories.length,
              itemBuilder: (context, i) => _CategoryCard(
                category: categories[i],
                selected: vm.selected?.id == categories[i].id,
                onTap: () => vm.select(categories[i]),
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.selected,
    required this.onTap,
  });
  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final colors = context.colors;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: selected ? colors.primary.withValues(alpha: 0.15) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(s.radius),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: s.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  category.shortName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfigPanel extends StatelessWidget {
  const _ConfigPanel({
    required this.mode,
    required this.vm,
    required this.onStart,
  });
  final QuizMode mode;
  final SetupViewModel vm;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final minutes = (vm.estimatedDuration.inSeconds / 60).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mode == QuizMode.passPlay) ...[
          Text('Players', style: context.text.titleMedium),
          for (var i = 0; i < vm.names.length; i++)
            Padding(
              padding: EdgeInsets.only(top: s.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('player-$i-${vm.names.length}'),
                      initialValue: vm.names[i],
                      decoration: InputDecoration(labelText: 'Player ${i + 1}'),
                      onChanged: (v) => vm.setName(i, v),
                    ),
                  ),
                  if (vm.names.length > 2)
                    IconButton(
                      tooltip: 'Remove player',
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => vm.removePlayer(i),
                    ),
                ],
              ),
            ),
          if (vm.names.length < 4)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: vm.addPlayer,
                icon: const Icon(Icons.add),
                label: const Text('Add player'),
              ),
            ),
          SizedBox(height: s.md),
        ],
        if (mode == QuizMode.challenge) ...[
          TextFormField(
            initialValue: vm.opponent,
            decoration: const InputDecoration(
              labelText: 'Friend\'s nickname',
              prefixIcon: Icon(Icons.person_search_outlined),
            ),
            onChanged: vm.setOpponent,
          ),
          SizedBox(height: s.md),
        ],
        Text('Difficulty', style: context.text.titleMedium),
        SizedBox(height: s.sm),
        SegmentedButton<String>(
          segments: [
            for (final d in const ['easy', 'medium', 'hard'])
              ButtonSegment(
                value: d,
                label: Text(d[0].toUpperCase() + d.substring(1)),
              ),
          ],
          selected: {vm.difficulty},
          onSelectionChanged: mode == QuizMode.daily
              ? null
              : (v) => vm.setDifficulty(v.first),
        ),
        SizedBox(height: s.md),
        Text('Number of questions', style: context.text.titleMedium),
        SizedBox(height: s.sm),
        SegmentedButton<int>(
          segments: [
            for (final n in const [5, 10, 20, 30, 50])
              ButtonSegment(value: n, label: Text('$n')),
          ],
          selected: {vm.amount},
          onSelectionChanged: mode == QuizMode.daily
              ? null
              : (v) => vm.setAmount(v.first),
        ),
        SizedBox(height: s.md),
        Card(
          child: Padding(
            padding: EdgeInsets.all(s.md),
            child: Text(
              '${vm.selected?.shortName ?? 'No category'}  -  ${vm.difficulty}  -  ${vm.amount} questions  -  up to $minutes min',
              style: context.text.bodyMedium,
            ),
          ),
        ),
        if (vm.error != null)
          Padding(
            padding: EdgeInsets.only(top: s.sm),
            child: Text(
              vm.error!,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.error,
              ),
            ),
          ),
        SizedBox(height: s.md),
        FilledButton.icon(
          onPressed: vm.canStart ? onStart : null,
          icon: vm.starting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.play_arrow_rounded),
          label: Text(
            mode == QuizMode.challenge ? 'Send challenge and play' : 'Start',
          ),
        ),
        if (!vm.canStart && vm.validationError != null)
          Padding(
            padding: EdgeInsets.only(top: s.sm),
            child: Text(
              vm.validationError!,
              textAlign: TextAlign.center,
              style: context.text.bodySmall,
            ),
          ),
      ],
    );
  }
}
