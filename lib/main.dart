import 'dart:async';

import 'package:flutter/material.dart';
import 'games/sudoku/ad_service.dart';
import 'games/sudoku/sudoku_splash.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SudokuApp());
  // After the first frame, so the consent message can sit on top of the app.
  // Runs in the background; the game never waits for ads.
  WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(initAds()));
}

class SudokuApp extends StatelessWidget {
  const SudokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sudoku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF3949AB),
        useMaterial3: true,
      ),
      home: const SudokuSplash(),
    );
  }
}
