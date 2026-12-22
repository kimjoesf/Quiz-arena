import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/routing/route_names.dart';
import '../../data/models/match_record.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/pack_repository.dart';
import '../quiz/quiz_config.dart';

/// Daily and challenge games can only be played once.
bool canReplay(MatchRecord match) =>
    const ['solo', 'pass_play', 'pack'].contains(match.mode);

/// Starts a new game with the same settings as [match].
Future<void> replayMatch(BuildContext context, MatchRecord match) async {
  // Player names are not saved, so Pass & Play goes back to its setup screen.
  if (match.mode == 'pass_play') {
    context.push(RouteNames.passAndPlay);
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  try {
    final config = match.mode == 'pack'
        ? await _packConfig(context.read<PackRepository>(), match)
        : await _soloConfig(context.read<CategoryRepository>(), match);
    if (!context.mounted) return;
    if (config == null) {
      messenger.showSnackBar(
        SnackBar(content: Text('${match.category} is no longer available')),
      );
      return;
    }
    context.push(RouteNames.quiz, extra: config);
  } on AppException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  }
}

Future<QuizConfig?> _soloConfig(
  CategoryRepository categories,
  MatchRecord match,
) async {
  for (final category in await categories.getCategories()) {
    if (category.name == match.category) {
      return QuizConfig(
        mode: QuizMode.solo,
        category: category,
        difficulty: match.difficulty,
        amount: match.questionCount,
      );
    }
  }
  return null;
}

/// A match only saves the pack's title, so the pack is found by that.
Future<QuizConfig?> _packConfig(PackRepository packs, MatchRecord match) async {
  final saved = [
    ...await packs.getPacks(match.playerId),
    ...await packs.downloadedPacks(match.playerId),
  ];
  for (final pack in saved) {
    if (pack.title == match.category && pack.questions.isNotEmpty) {
      return QuizConfig.fromPack(pack);
    }
  }
  return null;
}
