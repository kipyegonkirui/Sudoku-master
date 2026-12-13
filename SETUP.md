# Sudoku feedback update

## Files included
- Updated `lib/games/sudoku/sudoku_feedback.dart`
- Updated `lib/games/sudoku/sudoku_game_screen.dart`
- Five original short WAV sound effects in `assets/audio/`

## 1. Add the audio package

From the Flutter project root, run:

```powershell
flutter pub add audioplayers
```

## 2. Register the audio assets

In your existing `pubspec.yaml`, add the following under the top-level `flutter:` section (merge it with any existing `assets:` entries; do not create a second `flutter:` section):

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/audio/
```

Keep any existing `uses-material-design` and asset declarations you already have.

## 3. Copy the files

Copy the included `lib/` folder into your Flutter project's `lib/` folder, replacing the two matching Sudoku files. Copy the included `assets/` folder into the project root.

## 4. Run

```powershell
flutter pub get
flutter analyze
flutter run
```

## Feedback now wired
- Selecting a cell: light selection haptic.
- Correct entry: light haptic and soft pop.
- Incorrect entry: vibration and distinct low error tone.
- Completing a row, column or 3x3 box: chime, staggered cell flash and a brief completion banner.
- Hint: existing number-flight animation plus a rising whoosh tone.
- Win: victory chime, haptic and board celebration banner.
- Sound and vibration toggles remain in the game app bar.

Note: the supplied ZIP contains only the `lib/` source files, not your full Flutter project or `pubspec.yaml`. Merge the dependency and asset declaration into your actual project as described above. I have not been able to run `flutter analyze` or test on a device because the full project was not included.
