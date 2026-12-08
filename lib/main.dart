import 'package:flutter/material.dart';

import 'app.dart';
import 'core/app_dependencies.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // One entry point for all available Milestone 1 screens.
  final dependencies = await AppDependencies.create();
  runApp(QuizArenaApp(deps: dependencies));
}
