import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/question.dart';
import '../../data/models/question_pack.dart';
import '../../domain/validators.dart';

/// The typed values of one question while it is being edited.
class QuestionDraft {
  final String id;
  final String? categoryId;
  final String? difficulty;
  final TextEditingController text;
  final List<TextEditingController> options;

  /// Null until the user picks the correct option.
  int? correctIndex;

  QuestionDraft([Question? question])
    : id = question?.id ?? const Uuid().v4(),
      categoryId = question?.categoryId,
      difficulty = question?.difficulty,
      correctIndex = question?.correctIndex,
      text = TextEditingController(text: question?.text),
      options = List.generate(
        4,
        (i) => TextEditingController(
          text: question != null && i < question.options.length
              ? question.options[i]
              : '',
        ),
      );

  /// -1 stands for "not picked", which the validators reject.
  Question toQuestion() => Question(
    id: id,
    text: text.text.trim(),
    options: [for (final option in options) option.text.trim()],
    correctIndex: correctIndex ?? -1,
    categoryId: categoryId,
    difficulty: difficulty,
  );

  void dispose() {
    text.dispose();
    for (final option in options) {
      option.dispose();
    }
  }
}

/// State for the pack editor. It owns the text controllers, so typed text
/// stays when the screen is rotated and the layout changes.
class PackEditorViewModel extends ChangeNotifier {
  /// The pack being edited, or null when creating a new one.
  final QuestionPack? original;

  final TextEditingController title;
  final TextEditingController description;
  final List<QuestionDraft> _questions;
  bool _submitted = false;
  bool _saving = false;

  PackEditorViewModel(this.original)
    : title = TextEditingController(text: original?.title),
      description = TextEditingController(text: original?.description),
      _questions = original == null
          ? [QuestionDraft()]
          : [for (final q in original.questions) QuestionDraft(q)];

  List<QuestionDraft> get questions => List.unmodifiable(_questions);

  bool get canAddQuestion => _questions.length < Validators.packMaxQuestions;

  bool get hasValidCount =>
      _questions.length >= Validators.packMinQuestions &&
      _questions.length <= Validators.packMaxQuestions;

  /// True while the pack is being written to the database.
  bool get isSaving => _saving;

  set isSaving(bool value) {
    _saving = value;
    notifyListeners();
  }

  // Errors stay hidden until the first save attempt.
  bool get showErrors => _submitted;

  String? get titleError =>
      _submitted ? Validators.required(title.text, 'Pack title') : null;

  String? get descriptionError => _submitted
      ? Validators.required(description.text, 'Pack description')
      : null;

  String? fieldError(TextEditingController field, String name) =>
      _submitted ? Validators.required(field.text, name) : null;

  String? questionError(QuestionDraft draft) =>
      _submitted ? _validate(draft) : null;

  /// The first problem that stops the pack from being saved, or null.
  String? get formError {
    final error = Validators.pack(
      title: title.text,
      description: description.text,
      questions: [for (final draft in _questions) draft.toQuestion()],
    );
    if (error == null) return null;
    // Say which question is wrong, when the problem is in a question.
    final index = _questions.indexWhere((draft) => _validate(draft) == error);
    return index == -1 ? error : 'Question ${index + 1}: $error';
  }

  String? _validate(QuestionDraft draft) => Validators.questionDraft(
    text: draft.text.text,
    options: [for (final option in draft.options) option.text],
    correctIndex: draft.correctIndex,
  );

  void addQuestion() {
    if (!canAddQuestion) return;
    _questions.add(QuestionDraft());
    notifyListeners();
  }

  void removeQuestion(QuestionDraft draft) {
    if (!_questions.remove(draft)) return;
    draft.dispose();
    notifyListeners();
  }

  void selectCorrect(QuestionDraft draft, int index) {
    draft.correctIndex = index;
    notifyListeners();
  }

  /// Keeps visible error messages up to date while the user types.
  void textChanged() {
    if (_submitted) notifyListeners();
  }

  /// Returns the finished pack, or null when something still needs fixing.
  QuestionPack? submit({required String creatorId}) {
    _submitted = true;
    notifyListeners();
    if (formError != null) return null;

    return QuestionPack(
      id: original?.id ?? const Uuid().v4(),
      title: title.text.trim(),
      description: description.text.trim(),
      creatorId: original?.creatorId ?? creatorId,
      status: original?.status ?? 'draft',
      updatedAt: DateTime.now().toUtc(),
      questions: [for (final draft in _questions) draft.toQuestion()],
    );
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    for (final draft in _questions) {
      draft.dispose();
    }
    super.dispose();
  }
}
