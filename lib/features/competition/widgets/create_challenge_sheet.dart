import 'package:flutter/material.dart';

import '../../../core/rules/competition_rules.dart';

/// Signature of the function that sends the challenge. It returns an error
/// message, or null when the challenge was sent.
typedef SendChallengeCallback = Future<String?> Function({
  required String opponentName,
  required String category,
  required String difficulty,
  required int questionCount,
});

/// Opens the "Challenge a friend" bottom sheet.
Future<void> showCreateChallengeSheet(
  BuildContext context, {
  required SendChallengeCallback onSend,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: _CreateChallengeForm(onSend: onSend),
    ),
  );
}

class _CreateChallengeForm extends StatefulWidget {
  final SendChallengeCallback onSend;

  const _CreateChallengeForm({required this.onSend});

  @override
  State<_CreateChallengeForm> createState() => _CreateChallengeFormState();
}

class _CreateChallengeFormState extends State<_CreateChallengeForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _category = ChallengeRules.categories.first;
  String _difficulty = 'medium';
  double _questionCount = 10;
  String? _sendError;
  bool _sending = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    final error = await widget.onSend(
      opponentName: _nameController.text.trim(),
      category: _category,
      difficulty: _difficulty,
      questionCount: _questionCount.round(),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _sending = false;
        _sendError = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Challenge a friend', style: textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              maxLength: ChallengeRules.maxNicknameLength,
              decoration: const InputDecoration(
                labelText: "Friend's nickname",
                border: OutlineInputBorder(),
              ),
              validator: ChallengeRules.validateNickname,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final category in ChallengeRules.categories)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: (value) =>
                  setState(() => _category = value ?? _category),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                for (final level in ChallengeRules.difficulties)
                  ButtonSegment(value: level, label: Text(level)),
              ],
              selected: {_difficulty},
              onSelectionChanged: (selection) =>
                  setState(() => _difficulty = selection.first),
            ),
            const SizedBox(height: 12),
            Text(
              'Questions: ${_questionCount.round()}',
              style: textTheme.titleMedium,
            ),
            Slider(
              value: _questionCount,
              min: ChallengeRules.minQuestions.toDouble(),
              max: ChallengeRules.maxQuestions.toDouble(),
              divisions:
                  (ChallengeRules.maxQuestions - ChallengeRules.minQuestions) ~/
                  5,
              label: '${_questionCount.round()}',
              onChanged: (value) => setState(() => _questionCount = value),
            ),
            if (_sendError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _sendError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton.icon(
              onPressed: _sending ? null : _submit,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: const Text('Send challenge'),
            ),
          ],
        ),
      ),
    );
  }
}
