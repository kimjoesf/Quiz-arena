import 'package:flutter/material.dart';

import 'app.dart';
import 'core/app_dependencies.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(QuizArenaApp(deps: await AppDependencies.create()));
}
