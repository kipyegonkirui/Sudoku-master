import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sudoku_engine.dart';

/// Themes everyone starts with. The rest are bought with coins.
const Set<String> freeThemeIds = {'classic', 'sky', 'sunset', 'forest'};

/// Coin price of each locked theme.
const Map<String, int> themePrices = {
  'lavender': 100,
  'ocean': 120,
  'zen': 120,
  'candy': 150,
  'midnight': 200,
};

/// Price of one extra hint once the free hints are used.
const int hintPrice = 20;

/// User settings, saved on the device and read by every screen.
class AppSettings {
  bool sound;
  bool music;
  bool vibration;
  /// Mistakes allowed before a game is lost. 0 means unlimited.
  int mistakeLimit;
  SudokuDifficulty defaultDifficulty;
  bool notesEnabled;
  bool remindersEnabled;
  /// Hour of the day (0-23) for the daily reminder.
  int reminderHour;

  AppSettings({
    required this.sound,
    required this.music,
    required this.vibration,
    required this.mistakeLimit,
    required this.defaultDifficulty,
    required this.notesEnabled,
    required this.remindersEnabled,
    required this.reminderHour,
  });

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettings(
      sound: p.getBool('set_sound') ?? true,
      music: p.getBool('set_music') ?? true,
      vibration: p.getBool('set_vibration') ?? true,
      mistakeLimit: p.getInt('set_mistake_limit') ?? 3,
      defaultDifficulty: SudokuDifficulty.values.byName(
        p.getString('set_default_difficulty') ?? 'medium',
      ),
      notesEnabled: p.getBool('set_notes') ?? true,
      remindersEnabled: p.getBool('set_reminders') ?? false,
      reminderHour: p.getInt('set_reminder_hour') ?? 9,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('set_sound', sound);
    await p.setBool('set_music', music);
    await p.setBool('set_vibration', vibration);
    await p.setInt('set_mistake_limit', mistakeLimit);
    await p.setString('set_default_difficulty', defaultDifficulty.name);
    await p.setBool('set_notes', notesEnabled);
    await p.setBool('set_reminders', remindersEnabled);
    await p.setInt('set_reminder_hour', reminderHour);
  }
}

enum AchievementId { firstSolve, explorer, sharpMind, streakMaster, champion }

class AchievementDef {
  final AchievementId id;
  final String title;
  final String description;
  final IconData icon;
  final int target;
  final int Function(AppProgress p) progress;

  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.target,
    required this.progress,
  });
}

/// Achievements are earned from real game results.
final achievementDefs = <AchievementDef>[
  AchievementDef(
    id: AchievementId.firstSolve,
    title: 'First Solve',
    description: 'Complete your first puzzle',
    icon: Icons.emoji_events_rounded,
    target: 1,
    progress: (p) => p.wins,
  ),
  AchievementDef(
    id: AchievementId.explorer,
    title: 'Puzzle Explorer',
    description: 'Complete 5 puzzles',
    icon: Icons.explore_rounded,
    target: 5,
    progress: (p) => p.wins,
  ),
  AchievementDef(
    id: AchievementId.sharpMind,
    title: 'Sharp Mind',
    description: 'Solve a puzzle without using hints',
    icon: Icons.psychology_rounded,
    target: 1,
    progress: (p) => p.noHintWins,
  ),
  AchievementDef(
    id: AchievementId.streakMaster,
    title: 'Streak Master',
    description: 'Win 3 puzzles in a row',
    icon: Icons.local_fire_department_rounded,
    target: 3,
    progress: (p) => p.bestWinStreak,
  ),
  AchievementDef(
    id: AchievementId.champion,
    title: 'Sudoku Champion',
    description: 'Solve a Hard puzzle',
    icon: Icons.workspace_premium_rounded,
    target: 1,
    progress: (p) => p.winsOf(SudokuDifficulty.hard),
  ),
];

class RewardEntry {
  final String date;
  final String text;
  final int amount;
  const RewardEntry(this.date, this.text, this.amount);
}

/// Real progress: results, coins, streaks and achievements, stored on the device.
class AppProgress {
  final SharedPreferences _p;
  AppProgress._(this._p);

  static Future<AppProgress> load() async =>
      AppProgress._(await SharedPreferences.getInstance());

  int _i(String key) => _p.getInt(key) ?? 0;

  int get coins => _i('coins');
  int get played => _i('st_played');
  int get wins => _i('st_won');
  int get losses => _i('st_lost');
  int get noHintWins => _i('st_nohint_wins');
  int get hintsUsed => _i('st_hints_used');
  int get mistakesTotal => _i('st_mistakes');
  int get winStreak => _i('st_win_streak');
  int get bestWinStreak => _i('st_best_streak');
  int get dailyWins => _i('st_daily_wins');
  int winsOf(SudokuDifficulty d) => _i('st_wins_${d.name}');
  /// Fastest no-hint win in seconds for a difficulty, or null if none yet.
  int? bestSeconds(SudokuDifficulty d) {
    final v = _p.getInt('st_best_time_${d.name}');
    return (v == null || v <= 0) ? null : v;
  }

  double get winRate => played == 0 ? 0 : wins / played;
  double get avgMistakes => played == 0 ? 0 : mistakesTotal / played;

  bool isUnlocked(AchievementId id) =>
      (_p.getStringList('ach_unlocked') ?? const []).contains(id.name);

  /// Newest first. Each stored line is "date|amount|text".
  List<RewardEntry> get history {
    final lines = _p.getStringList('rewards_log') ?? const [];
    return [
      for (final line in lines)
        if (line.split('|').length >= 3)
          RewardEntry(
            line.split('|')[0],
            line.split('|').sublist(2).join('|'),
            int.tryParse(line.split('|')[1]) ?? 0,
          ),
    ];
  }

  Future<void> _add(String key, int delta) => _p.setInt(key, _i(key) + delta);

  Future<void> _logReward(DateTime when, int amount, String text) async {
    final lines = [..._p.getStringList('rewards_log') ?? const <String>[]];
    lines.insert(0, '${_dayKey(when)}|$amount|$text');
    if (lines.length > 50) lines.removeRange(50, lines.length);
    await _p.setStringList('rewards_log', lines);
  }

  /// Coins a finished win pays out (matches what [recordResult] credits).
  static int coinsFor({
    required SudokuDifficulty difficulty,
    required int hints,
    required bool isDaily,
    bool unlimited = false,
  }) {
    final base = switch (difficulty) {
      SudokuDifficulty.easy => 10,
      SudokuDifficulty.medium => 20,
      SudokuDifficulty.hard => 35,
    };
    final total = base + (hints == 0 ? 5 : 0) + (isDaily ? 25 : 0);
    // Unlimited-mistakes mode pays half (rounded up).
    return unlimited ? (total + 1) ~/ 2 : total;
  }

  /// Adds extra coins (for example the watch-an-ad bonus).
  Future<void> addBonus(int amount, String text) => _credit(DateTime.now(), amount, text);

  /// Spends coins. Returns false (and changes nothing) if there are not enough.
  Future<bool> spendCoins(int amount, String text) async {
    if (amount <= 0 || coins < amount) return false;
    await _p.setInt('coins', coins - amount);
    await _logReward(DateTime.now(), -amount, text);
    return true;
  }

  Set<String> get unlockedThemes =>
      {...freeThemeIds, ...(_p.getStringList('unlocked_themes') ?? const <String>[])};

  bool isThemeUnlocked(String id) => unlockedThemes.contains(id);

  Future<bool> unlockTheme(String id) async {
    final price = themePrices[id];
    if (price == null || isThemeUnlocked(id)) return true;
    if (!await spendCoins(price, 'Unlocked theme')) return false;
    await _p.setStringList('unlocked_themes', [...unlockedThemes, id].toList());
    return true;
  }

  Future<void> _credit(DateTime when, int amount, String text) async {
    await _p.setInt('coins', coins + amount);
    await _logReward(when, amount, text);
  }

  /// Returns true if the daily bonus was claimed now, false if already claimed today.
  Future<bool> claimDailyReward(DateTime now) async {
    final today = _dayKey(now);
    if (_p.getString('reward_claim_day') == today) return false;
    await _p.setString('reward_claim_day', today);
    await _credit(now, 20, 'Daily login bonus');
    return true;
  }

  bool get dailyRewardAvailable =>
      _p.getString('reward_claim_day') != _dayKey(DateTime.now());

  /// Saves one finished game and returns any achievements it unlocked.
  Future<List<AchievementDef>> recordResult({
    required SudokuDifficulty difficulty,
    required bool won,
    required int hints,
    required int mistakes,
    required bool isDaily,
    int seconds = 0,
    bool unlimited = false,
  }) async {
    final now = DateTime.now();
    await _add('st_played', 1);
    await _add('st_mistakes', mistakes);
    await _add('st_hints_used', hints);

    if (!won) {
      await _add('st_lost', 1);
      await _p.setInt('st_win_streak', 0);
    } else {
      await _add('st_won', 1);
      await _add('st_wins_${difficulty.name}', 1);
      if (hints == 0) await _add('st_nohint_wins', 1);
      if (hints == 0 && seconds > 0) {
        final best = bestSeconds(difficulty);
        if (best == null || seconds < best) {
          await _p.setInt('st_best_time_${difficulty.name}', seconds);
        }
      }
      if (isDaily) await _add('st_daily_wins', 1);

      final streak = winStreak + 1;
      await _p.setInt('st_win_streak', streak);
      if (streak > bestWinStreak) await _p.setInt('st_best_streak', streak);

      final reward = coinsFor(
        difficulty: difficulty,
        hints: hints,
        isDaily: isDaily,
        unlimited: unlimited,
      );
      await _credit(
        now,
        reward,
        'Solved ${difficulty.name}${isDaily ? ' (daily)' : ''}${unlimited ? ' - unlimited mode, half coins' : ''}',
      );
    }

    // Unlock any achievements this result earned.
    final unlocked = <AchievementDef>[];
    final ids = [...(_p.getStringList('ach_unlocked') ?? const <String>[])];
    for (final def in achievementDefs) {
      if (ids.contains(def.id.name)) continue;
      if (def.progress(this) >= def.target) {
        ids.add(def.id.name);
        unlocked.add(def);
      }
    }
    await _p.setStringList('ach_unlocked', ids);
    return unlocked;
  }

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Formats seconds as m:ss (or h:mm:ss for long games).
String formatPlayTime(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
}
