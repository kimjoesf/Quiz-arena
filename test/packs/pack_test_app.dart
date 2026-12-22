import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/services/speech_service.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/datasources/pack_local_data_source.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/packs/pack_editor_screen.dart';
import 'package:quiz_arena/features/packs/packs_screen.dart';
import 'package:quiz_arena/features/packs/packs_view_model.dart';
import 'package:quiz_arena/features/packs/shared_packs_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Shared setup for the pack widget tests. It is not a test file itself.

/// Local storage in memory, which the test can make slow or failing.
class FakeLocal implements PackLocalDataSource {
  final List<QuestionPack> saved = [];
  bool fails = false;

  /// While set, every call waits until it is completed.
  Completer<void>? gate;

  Future<void> _call() async {
    await gate?.future;
    if (fails) throw Exception('database error');
  }

  @override
  Database get db => throw UnimplementedError();

  @override
  Future<List<QuestionPack>> getPacks(String creatorId) async {
    await _call();
    return [...saved.where((p) => p.creatorId == creatorId)];
  }

  @override
  Future<List<QuestionPack>> getDownloadedPacks(String playerId) async {
    await _call();
    return [
      ...saved.where((p) => p.creatorId != playerId && p.status == 'published'),
    ];
  }

  @override
  Future<QuestionPack?> getPack(String id) async =>
      saved.where((p) => p.id == id).firstOrNull;

  final Map<String, String> uploadUsers = {};

  @override
  Future<List<QuestionPack>> getWaitingPacks(String userId) async {
    await _call();
    return [
      ...saved.where(
        (p) => p.status == 'waiting' && uploadUsers[p.id] == userId,
      ),
    ];
  }

  @override
  Future<void> savePack(QuestionPack pack, {String? uploadUserId}) async {
    await _call();
    if (uploadUserId != null) uploadUsers[pack.id] = uploadUserId;
    saved.removeWhere((p) => p.id == pack.id);
    saved.add(pack);
  }

  @override
  Future<void> deletePack(String id) async {
    await _call();
    saved.removeWhere((p) => p.id == id);
  }
}

final existing = QuestionPack(
  id: 'p1',
  title: 'Capitals',
  description: 'Cities',
  creatorId: 'user1',
  status: 'draft',
  updatedAt: DateTime.utc(2026, 12, 10),
  questions: List.generate(
    5,
    (i) => Question(
      id: 'q$i',
      text: 'Question $i?',
      options: const ['A', 'B', 'C', 'D'],
      correctIndex: 0,
    ),
  ),
);

/// The pack screens with their own router, without the rest of the app.
class PacksTestApp extends StatefulWidget {
  const PacksTestApp({
    super.key,
    required this.repository,
    required this.settings,
    this.speech,
  });

  final PackRepository repository;
  final SettingsRepository settings;
  final SpeechService? speech;

  @override
  State<PacksTestApp> createState() => _PacksTestAppState();
}

class _PacksTestAppState extends State<PacksTestApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/packs',
    routes: [
      GoRoute(path: '/packs', builder: (_, _) => const PacksScreen()),
      GoRoute(
        path: '/packs/shared',
        builder: (_, _) => const SharedPacksScreen(),
      ),
      GoRoute(
        path: '/packs/edit',
        builder: (_, state) {
          final pack = state.extra;
          return PackEditorScreen(pack: pack is QuestionPack ? pack : null);
        },
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<SpeechService>(
          create: (_) => widget.speech ?? SpeechService(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              PacksViewModel(widget.repository, widget.settings)..load(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Packs test',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        routerConfig: _router,
      ),
    );
  }
}
