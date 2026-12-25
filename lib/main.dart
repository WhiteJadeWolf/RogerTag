import 'package:flutter/material.dart';

import 'screens/lookup_screen.dart';

import 'services/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = ThemeController();
  await themeController.load();
  runApp(RogerTagApp(themeController: themeController));
}

class RogerTagApp extends StatelessWidget {
  final ThemeController themeController;

  const RogerTagApp({super.key, required this.themeController});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'RogerTag',
          debugShowCheckedModeBanner: false,
          theme: themeController.themeData,
          home: LookupScreen(themeController: themeController),
        );
      },
    );
  }
}
