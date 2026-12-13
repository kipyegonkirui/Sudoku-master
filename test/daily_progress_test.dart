import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku_app/games/sudoku/daily_progress.dart';

void main() {
  final today = DateTime(2026, 11, 19);

  test('same date gives the same puzzle', () {
    final a = DailyProgress.puzzleFor(today);
    final b = DailyProgress.puzzleFor(today);
    expect(a.solution, equals(b.solution));
    expect(a.puzzle, equals(b.puzzle));
  });

  test('different dates give different puzzles', () {
    final a = DailyProgress.puzzleFor(today);
    final b = DailyProgress.puzzleFor(DateTime(2026, 11, 20));
    expect(a.solution, isNot(equals(b.solution)));
  });

  test('streak counts consecutive solved days ending today', () async {
    SharedPreferences.setMockInitialValues({
      'daily_solved': ['2026-11-17', '2026-11-18', '2026-11-19'],
    });
    final progress = await DailyProgress.load();
    expect(progress.currentStreak(today), 3);
  });

  test('streak still counts from yesterday if today is not solved yet', () async {
    SharedPreferences.setMockInitialValues({
      'daily_solved': ['2026-11-17', '2026-11-18'],
    });
    final progress = await DailyProgress.load();
    expect(progress.currentStreak(today), 2);
  });

  test('a missed day breaks the streak', () async {
    SharedPreferences.setMockInitialValues({
      'daily_solved': ['2026-11-16', '2026-11-18', '2026-11-19'],
    });
    final progress = await DailyProgress.load();
    expect(progress.currentStreak(today), 2);
  });

  test('marking a day solved records the hint flag', () async {
    SharedPreferences.setMockInitialValues({});
    final progress = await DailyProgress.load();
    await progress.markSolved(today, usedHint: true);
    expect(progress.isSolved(today), isTrue);
    expect(progress.usedHint(today), isTrue);
  });
}