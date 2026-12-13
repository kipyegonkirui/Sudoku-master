JUA SUDOKU — NEON HOME SCREEN TRANSITION

Included:
- Updated lib/games/sudoku/sudoku_home.dart
- Current home assets (logo, owl, difficulty cards, supporting menu images)
- Target design concept reference image

Design transition:
- Dark navy/blue neon theme with cyan and purple accents
- Compact logo/header with menu, coin placeholder, settings
- Daily puzzle card with owl, streak/status, and Play button
- Reserved advertisement banner area (placeholder, not live AdMob)
- Practice difficulty buttons and bottom quick links
- Existing DailyProgress and SudokuGameScreen navigation retained

IMPORTANT:
This is a replacement/update pack, not the complete Flutter project. Merge assets/images
into your existing project and replace lib/games/sudoku/sudoku_home.dart.

Installation in PowerShell from your Flutter project root:
1. Back up the current home screen source.
2. Copy/merge assets/images into the project's assets/images folder.
3. Replace lib/games/sudoku/sudoku_home.dart with this file.
4. Ensure pubspec.yaml has:
   flutter:
     uses-material-design: true
     assets:
       - assets/images/
5. Run:
   flutter pub get
   flutter run

Notes:
- Coin count is a temporary placeholder (0) until a wallet/progress system is connected.
- Settings/menu/quick-link actions currently show informational dialogs; they are not yet
  connected to actual feature pages.
- The ad banner is a placeholder only. Integrate AdMob adaptive banner when ready.
- Flutter/Dart SDK was not available in this environment, so this source has not been
  compiled or device-tested. It passed a basic delimiter check only.
