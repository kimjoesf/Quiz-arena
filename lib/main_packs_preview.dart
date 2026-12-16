import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/database/app_database.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/pack_local_data_source.dart';
import 'data/models/question_pack.dart';
import 'data/repositories/pack_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'features/packs/pack_editor_screen.dart';
import 'features/packs/packs_screen.dart';
import 'features/packs/packs_view_model.dart';
import 'features/packs/shared_packs_screen.dart';

// Runs only the packs screens, so they can be tried while the main app does
// not compile yet:  flutter run -t lib/main_packs_preview.dart
// Packs are saved in the app's real database, so this needs a phone or an
// emulator: the encrypted database does not run on web or Windows.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await AppDatabase.open();
  runApp(
    PacksPreviewApp(
      repository: PackRepository(PackLocalDataSource(database)),
      settings: SettingsRepository(await SharedPreferences.getInstance()),
    ),
  );
}

class PacksPreviewApp extends StatefulWidget {
  const PacksPreviewApp({
    super.key,
    required this.repository,
    required this.settings,
  });

  final PackRepository repository;
  final SettingsRepository settings;

  @override
  State<PacksPreviewApp> createState() => _PacksPreviewAppState();
}

class _PacksPreviewAppState extends State<PacksPreviewApp> {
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
    return ChangeNotifierProvider(
      create: (_) => PacksViewModel(widget.repository, widget.settings)..load(),
      child: MaterialApp.router(
        title: 'Packs preview',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        routerConfig: _router,
      ),
    );
  }
}
