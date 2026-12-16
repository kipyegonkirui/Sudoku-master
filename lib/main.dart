import 'dart:async';

import 'package:flutter/material.dart';
import 'games/sudoku/ad_service.dart';
import 'games/sudoku/sudoku_splash.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(initAds()); // runs in the background; the game never waits for ads
  runApp(const SudokuApp());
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
