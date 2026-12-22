import '../data/models/question.dart';

// Input validation. Each method returns an error message, or null when valid
// (the shape expected by `TextFormField.validator`).
class Validators {
  static const nicknameMin = 3;
  static const nicknameMax = 15;
  static const packMinQuestions = 5;
  static const packMaxQuestions = 50;

  static String? required(String? value, [String field = 'This field']) =>
      (value == null || value.trim().isEmpty) ? '$field is required' : null;

  static String? email(String? value) {
    if (required(value, 'Email') != null) return 'Email is required';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())
        ? null
        : 'Enter a valid email';
  }

  static String? password(String? value) {
    if (required(value, 'Password') != null) {
      return 'Password is required';
    }
    return value!.length < 6 ? 'Use at least 6 characters' : null;
  }

  static String? confirmPassword(String? value, String password) =>
      value == password ? null : 'Passwords do not match';

  // Length rule only; uniqueness is checked against Firestore by the repository.
  static String? nickname(String? value) {
    if (required(value, 'Nickname') != null) {
      return 'Nickname is required';
    }

    final v = value!.trim();

    if (v.length < nicknameMin || v.length > nicknameMax) {
      return 'Nickname must be $nicknameMin-$nicknameMax characters';
    }

    return null;
  }

  // Pass-and-play: every name present and unique (ignoring case).
  static String? playerNames(List<String> names) {
    final cleaned = names.map((n) => n.trim().toLowerCase()).toList();
    if (cleaned.length < 2 || cleaned.length > 4) {
      return 'Pass & Play needs 2-4 players';
    }
    if (cleaned.any((n) => n.isEmpty)) return 'Every player needs a name';
    if (cleaned.toSet().length != cleaned.length) {
      return 'Player names must be unique';
    }
    return null;
  }

  // Question text, four different non-empty options and one correct answer.
  static String? questionDraft({
    required String text,
    required List<String> options,
    required int? correctIndex,
  }) {
    if (text.trim().isEmpty) return 'Question text is required';
    if (options.length != 4 || options.any((o) => o.trim().isEmpty)) {
      return 'All four options must be filled in';
    }
    if (options.map((o) => o.trim().toLowerCase()).toSet().length != 4) {
      return 'The four options must be different';
    }
    if (correctIndex == null || correctIndex < 0 || correctIndex > 3) {
      return 'Select exactly one correct answer';
    }
    return null;
  }

  static String? pack({
    required String title,
    required String description,
    required List<Question> questions,
  }) {
    if (title.trim().isEmpty) return 'Pack title is required';
    if (description.trim().isEmpty) return 'Pack description is required';
    if (questions.length < packMinQuestions ||
        questions.length > packMaxQuestions) {
      return 'A pack needs $packMinQuestions-$packMaxQuestions questions (now ${questions.length})';
    }
    for (final q in questions) {
      final error = questionDraft(
        text: q.text,
        options: q.options,
        correctIndex: q.correctIndex,
      );
      if (error != null) return error;
    }
    return null;
  }
}
