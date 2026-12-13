import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'sudoku_engine.dart';

/// Daily puzzle and streak tracking. The puzzle for a date is generated from
/// that date, so every player gets the same puzzle on the same day.
class DailyProgress {
  static const SudokuDifficulty difficulty = SudokuDifficulty.medium;
  static const _solvedKey = 'daily_solved';
  static const _hintedKey = 'daily_hinted';

  final SharedPreferences _prefs;

  DailyProgress(this._prefs);

  static Future<DailyProgress> load() async =>
      DailyProgress(await SharedPreferences.getInstance());

  /// The puzzle for a given date, identical on every device.
  static SudokuPuzzle puzzleFor(DateTime date) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    return SudokuEngine(rng: Random(seed)).generate(difficulty);
  }

  /// Date as a yyyy-mm-dd string, used as the storage key.
  static String keyFor(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

  bool isSolved(DateTime date) =>
      (_prefs.getStringList(_solvedKey) ?? const []).contains(keyFor(date));

  /// True if the date was solved with a hint. Null if not solved.
  bool? usedHint(DateTime date) {
    if (!isSolved(date)) return null;
    return (_prefs.getStringList(_hintedKey) ?? const [])
        .contains(keyFor(date));
  }

  /// Records a solved day. The first result stands, so solving again
  /// or changing the hint choice later has no effect.
  Future<void> markSolved(DateTime date, {required bool usedHint}) async {
    if (isSolved(date)) return;
    final key = keyFor(date);
    final solved = [...(_prefs.getStringList(_solvedKey) ?? const <String>[]), key];
    await _prefs.setStringList(_solvedKey, solved);
    if (usedHint) {
      final hinted = [...(_prefs.getStringList(_hintedKey) ?? const <String>[]), key];
      await _prefs.setStringList(_hintedKey, hinted);
    }
  }

  /// Consecutive solved days ending today. If today isn't solved yet,
  /// the streak still counts back from yesterday, so it isn't lost mid-day.
  int currentStreak(DateTime today) {
    var day = _dayOnly(today);
    if (!isSolved(day)) {
      day = DateTime(day.year, day.month, day.day - 1);
    }
    var streak = 0;
    while (isSolved(day)) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }
}