import 'package:flutter/material.dart';

import 'screens/lookup_screen.dart';

void main() {
  runApp(const RogerTagApp());
}

class RogerTagApp extends StatelessWidget {
  const RogerTagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RogerTag',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const LookupScreen(),
    );
  }
}
