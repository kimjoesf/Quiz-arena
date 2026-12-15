import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/models/question_pack.dart';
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
          return _EditPlaceholder(pack: pack is QuestionPack ? pack : null);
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

// Stands in for the pack editor, which is built in a later step.
class _EditPlaceholder extends StatelessWidget {
  final QuestionPack? pack;

  const _EditPlaceholder({required this.pack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(pack == null ? 'New pack' : 'Edit pack')),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(context.spacing.lg),
          child: Text(
            pack == null
                ? 'The pack editor will open here.'
                : 'The pack editor will open here for "${pack!.title}".',
            textAlign: TextAlign.center,
            style: context.text.bodyLarge,
          ),
        ),
      ),
    );
  }
}
