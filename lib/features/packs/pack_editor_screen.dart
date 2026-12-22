import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/question_pack.dart';
import '../../domain/validators.dart';
import 'pack_editor_view_model.dart';
import 'packs_view_model.dart';

const _optionLetters = ['A', 'B', 'C', 'D'];

/// Creates a new question pack, or edits [pack] when one is given.
class PackEditorScreen extends StatelessWidget {
  final QuestionPack? pack;

  const PackEditorScreen({super.key, this.pack});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PackEditorViewModel(pack),
      child: const _EditorView(),
    );
  }
}

/// The editor page: app bar with Save, then the details and the questions.
class _EditorView extends StatelessWidget {
  const _EditorView();

  /// Checks and saves the pack, and closes the editor only if that worked.
  Future<void> _save(BuildContext context) async {
    final editor = context.read<PackEditorViewModel>();
    final packs = context.read<PacksViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    final pack = editor.submit(creatorId: packs.currentPlayerId);
    messenger.hideCurrentSnackBar();
    if (pack == null) {
      messenger.showSnackBar(SnackBar(content: Text(editor.formError!)));
      return;
    }

    editor.isSaving = true;
    final saved = await packs.save(pack);
    // The screen may be gone, for example after being signed out.
    if (!context.mounted) return;
    if (!saved) {
      // Stay here, so nothing the user typed is lost.
      editor.isSaving = false;
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save the pack. Try again.')),
      );
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text('"${pack.title}" saved')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PackEditorViewModel>();
    final space = context.spacing;
    final wide = context.isWide;

    // Leaving in the middle of a save is blocked.
    return PopScope(
      canPop: !vm.isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(vm.original == null ? 'New pack' : 'Edit pack'),
          actions: [
            TextButton(
              onPressed: vm.isSaving ? null : () => _save(context),
              child: vm.isSaving
                  ? SizedBox.square(
                      dimension: space.lg,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
            SizedBox(width: space.sm),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: wide ? space.maxWideWidth : space.maxContentWidth,
              ),
              // Not a lazy list: every field stays built while scrolling.
              child: SingleChildScrollView(
                padding: EdgeInsets.all(space.md),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Details beside questions when wide, above them on a phone.
                    // The widgets are the same in both, so focus is kept.
                    final free = constraints.maxWidth - space.md;
                    return Wrap(
                      spacing: space.md,
                      runSpacing: space.lg,
                      children: [
                        SizedBox(
                          width: wide ? free * 0.4 : constraints.maxWidth,
                          child: const _Details(),
                        ),
                        SizedBox(
                          width: wide ? free * 0.6 : constraints.maxWidth,
                          child: const _Questions(),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Title and description of the pack.
class _Details extends StatelessWidget {
  const _Details();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PackEditorViewModel>();
    final space = context.spacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: vm.title,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Title',
            errorText: vm.titleError,
          ),
          onChanged: (_) => vm.textChanged(),
        ),
        SizedBox(height: space.md),
        TextField(
          controller: vm.description,
          textCapitalization: TextCapitalization.sentences,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: 'Description',
            errorText: vm.descriptionError,
          ),
          onChanged: (_) => vm.textChanged(),
        ),
      ],
    );
  }
}

/// The question count, one card per question and the add button.
class _Questions extends StatelessWidget {
  const _Questions();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PackEditorViewModel>();
    final space = context.spacing;
    final questions = vm.questions;
    final countIsWrong = vm.showErrors && !vm.hasValidCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Questions (${questions.length})', style: context.text.titleLarge),
        SizedBox(height: space.xs),
        Text(
          'A pack needs ${Validators.packMinQuestions}-'
          '${Validators.packMaxQuestions} questions.',
          style: context.text.bodyMedium?.copyWith(
            color: countIsWrong
                ? context.colors.error
                : context.colors.onSurfaceVariant,
          ),
        ),
        for (var i = 0; i < questions.length; i++)
          Padding(
            key: ValueKey(questions[i].id),
            padding: EdgeInsets.only(top: space.md),
            child: _QuestionCard(number: i + 1, draft: questions[i]),
          ),
        SizedBox(height: space.md),
        OutlinedButton.icon(
          onPressed: vm.canAddQuestion ? vm.addQuestion : null,
          icon: const Icon(Icons.add),
          label: const Text('Add question'),
        ),
      ],
    );
  }
}

/// One question: its text, four options and the correct-answer choice.
class _QuestionCard extends StatelessWidget {
  final int number;
  final QuestionDraft draft;

  const _QuestionCard({required this.number, required this.draft});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PackEditorViewModel>();
    final space = context.spacing;
    final error = vm.questionError(draft);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Question $number',
                    style: context.text.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Remove question $number',
                  icon: Icon(Icons.delete_outline, color: context.colors.error),
                  onPressed: () => vm.removeQuestion(draft),
                ),
              ],
            ),
            SizedBox(height: space.sm),
            TextField(
              controller: draft.text,
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Question text',
                errorText: vm.fieldError(draft.text, 'Question text'),
              ),
              onChanged: (_) => vm.textChanged(),
            ),
            for (var i = 0; i < draft.options.length; i++)
              Padding(
                padding: EdgeInsets.only(top: space.sm),
                child: TextField(
                  controller: draft.options[i],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Option ${_optionLetters[i]}',
                    errorText: vm.fieldError(
                      draft.options[i],
                      'Option ${_optionLetters[i]}',
                    ),
                  ),
                  onChanged: (_) => vm.textChanged(),
                ),
              ),
            SizedBox(height: space.md),
            Text('Correct answer', style: context.text.labelLarge),
            SizedBox(height: space.sm),
            SegmentedButton<int>(
              emptySelectionAllowed: true,
              segments: [
                for (var i = 0; i < _optionLetters.length; i++)
                  ButtonSegment(value: i, label: Text(_optionLetters[i])),
              ],
              selected: {?draft.correctIndex},
              onSelectionChanged: (selected) {
                // Tapping the chosen letter again keeps it chosen.
                if (selected.isNotEmpty) {
                  vm.selectCorrect(draft, selected.first);
                }
              },
            ),
            if (error != null) ...[
              SizedBox(height: space.sm),
              Text(
                error,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
