import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/models/question_pack.dart';
import 'features/packs/pack_editor_screen.dart';
import 'features/packs/packs_screen.dart';
import 'features/packs/packs_view_model.dart';

// Runs only the packs screens, so they can be tried while the main app does
// not compile yet:  flutter run -t lib/main_packs_preview.dart
void main() => runApp(const PacksPreviewApp());

class PacksPreviewApp extends StatefulWidget {
  const PacksPreviewApp({super.key});

  @override
  State<PacksPreviewApp> createState() => _PacksPreviewAppState();
}

class _PacksPreviewAppState extends State<PacksPreviewApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/packs',
    routes: [
      GoRoute(path: '/packs', builder: (_, _) => const PacksScreen()),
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
    return ChangeNotifierProvider(
      create: (_) => PacksViewModel(),
      child: MaterialApp.router(
        title: 'Packs preview',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        routerConfig: _router,
      ),
    );
  }
}
