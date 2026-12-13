import 'package:flutter/material.dart';
import 'daily_progress.dart';
import 'app_progress.dart';
import 'app_screens.dart';
import 'settings_screen.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'daily_reminders.dart';
import 'sudoku_engine.dart';
import 'sudoku_game_screen.dart';

class SudokuHome extends StatefulWidget {
  const SudokuHome({super.key});

  @override
  State<SudokuHome> createState() => _SudokuHomeState();
}

class _SudokuHomeState extends State<SudokuHome> {
  DailyProgress? _progress;
  int _coins = 0;
  SudokuDifficulty _default = SudokuDifficulty.medium;

  @override
  void initState() {
    super.initState();
    _loadProgress();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRunReminderPrompt());
  }

  /// First launch only: offer daily reminders. Stays off if the player declines
  /// (or if they refuse Android's notification permission).
  Future<void> _firstRunReminderPrompt() async {
    final prefs = await SharedPreferences.getInstance();
    final settings = await AppSettings.load();
    if (prefs.getBool('reminder_prompted') ?? false) {
      // Not first run: keep an enabled reminder scheduled (survives updates).
      if (settings.remindersEnabled) {
        final ok = await DailyReminders.reschedule(settings.reminderHour);
        if (!ok) {
          settings.remindersEnabled = false;
          await settings.save();
        }
      }
      return;
    }
    await prefs.setBool('reminder_prompted', true);
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101D48),
        title: const Text('Daily puzzle reminder?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Get a friendly reminder every day at ${_hourText(settings.reminderHour)} so you never lose your streak. '
          'You can change the time or turn it off anytime in Settings.',
          style: const TextStyle(color: Color(0xFFD5E5FF)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No thanks')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, remind me')),
        ],
      ),
    );
    if (yes != true) return;
    final granted = await DailyReminders.enable(settings.reminderHour);
    settings.remindersEnabled = granted;
    await settings.save();
  }

  String _hourText(int h) {
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '$hour12:00 ${h < 12 ? 'AM' : 'PM'}';
  }

  Future<void> _loadProgress() async {
    final p = await DailyProgress.load();
    final ap = await AppProgress.load();
    final st = await AppSettings.load();
    if (mounted) {
      setState(() {
        _progress = p;
        _coins = ap.coins;
        _default = st.defaultDifficulty;
      });
    }
  }

  void _openDaily() {
    final today = DateTime.now();
    final progress = _progress;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SudokuGameScreen(
          difficulty: DailyProgress.difficulty,
          fixedPuzzle: DailyProgress.puzzleFor(today),
          title: 'Daily puzzle',
          onSolved: (usedHint) {
            progress?.markSolved(today, usedHint: usedHint);
          },
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  Widget _quickPlay() {
    final name = '${_default.name[0].toUpperCase()}${_default.name.substring(1)}';
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF42E5FF),
          foregroundColor: const Color(0xFF0B1A3F),
        ),
        onPressed: () => _openLevel(_default),
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text('Quick play · $name',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  void _openLevel(SudokuDifficulty d) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SudokuGameScreen(difficulty: d)),
    );
  }

  static const _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];

  String _formatDate(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final progress = _progress;
    final solvedToday = progress?.isSolved(today) ?? false;
    final usedHint = progress?.usedHint(today) ?? false;
    final streak = progress?.currentStreak(today) ?? 0;
    final status = progress == null
        ? 'Loading your progress...'
        : solvedToday
            ? (usedHint ? 'Solved today with a hint' : 'Solved today — well done!')
            : 'Ready when you are';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
      backgroundColor: const Color(0xFF070D27),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 390;
          return ListView(
            padding: EdgeInsets.fromLTRB(compact ? 12 : 16, 8, compact ? 12 : 16, 18),
            children: [
              // Compact branded header with real UI controls.
              Row(
                children: [
                  _NeonIconButton(icon: Icons.menu_rounded, onTap: () => _showInfo(context, 'Menu', 'More game options will be available here.')),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Center(child: Image.asset('assets/images/logo_sudoku.png', height: compact ? 76 : 88, fit: BoxFit.contain)),
                  ),
                  _CoinPill(coins: _coins),
                  const SizedBox(width: 6),
                  _NeonIconButton(icon: Icons.settings_rounded, onTap: _openSettings),
                ],
              ),
              const SizedBox(height: 8),
              _DailyCard(
                dateLabel: _formatDate(today),
                streak: streak,
                status: status,
                solvedToday: solvedToday,
                onPressed: progress == null ? null : _openDaily,
              ),
              const SizedBox(height: 12),
              const _HomeAdBannerSlot(),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.sports_esports_rounded, color: Color(0xFF49DFFF), size: 22),
                  const SizedBox(width: 8),
                  const Text('PRACTICE', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const Spacer(),
                  const Text('Choose your challenge', style: TextStyle(color: Color(0xFF7CEBFF), fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 10),
              _quickPlay(),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _DifficultyImage(asset: 'assets/images/btn_easy.png', onTap: () => _openLevel(SudokuDifficulty.easy))),
                  SizedBox(width: compact ? 6 : 10),
                  Expanded(child: _DifficultyImage(asset: 'assets/images/btn_medium.png', onTap: () => _openLevel(SudokuDifficulty.medium))),
                  SizedBox(width: compact ? 6 : 10),
                  Expanded(child: _DifficultyImage(asset: 'assets/images/btn_hard.png', onTap: () => _openLevel(SudokuDifficulty.hard))),
                ],
              ),
              const SizedBox(height: 14),
              _BottomQuickLinks(onTap: _onQuickLink),
              const SizedBox(height: 8),
              const Center(child: Text('THINK  •  SOLVE  •  WIN', style: TextStyle(color: Color(0xFF6E8FCB), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800))),
            ],
          );
        }),
      ),
    ),
    );
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101D48),
        title: const Text('Exit Jua Sudoku?', style: TextStyle(color: Colors.white)),
        content: const Text('Your progress is saved. See you soon!', style: TextStyle(color: Color(0xFFD5E5FF))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Exit')),
        ],
      ),
    );
    if (leave == true) SystemNavigator.pop();
  }

  void _openSettings() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))
        .then((_) => _loadProgress());
  }

  void _onQuickLink(String label) {
    final Widget page = switch (label) {
      'Rewards' => const RewardsScreen(),
      'Achievements' => const AchievementsScreen(),
      'Stats' => const StatsScreen(),
      _ => const AboutScreen(),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => page))
        .then((_) => _loadProgress());
  }

  void _showInfo(BuildContext context, String title, String message) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF101D48),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      content: Text(message, style: const TextStyle(color: Color(0xFFD5E5FF))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ));
  }

}

class _DailyCard extends StatelessWidget {
  final String dateLabel;
  final int streak;
  final String status;
  final bool solvedToday;
  final VoidCallback? onPressed;

  const _DailyCard({
    required this.dateLabel,
    required this.streak,
    required this.status,
    required this.solvedToday,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF102B71), Color(0xFF21105D), Color(0xFF38136A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFF43DFFF), width: 1.3),
        boxShadow: const [BoxShadow(color: Color(0x5531BFFF), blurRadius: 16, spreadRadius: 1)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -22,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x223B7CFF)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 106,
                    child: Image.asset('assets/images/owl_mascot.png', height: 145, fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_month_rounded, color: Color(0xFF46DFFF), size: 16),
                            const SizedBox(width: 5),
                            Expanded(child: Text(dateLabel, style: const TextStyle(color: Color(0xFFBDD9FF), fontSize: 11, fontWeight: FontWeight.w600))),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text("Today's puzzle", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFFC344), size: 20),
                            const SizedBox(width: 4),
                            Expanded(child: Text(streak == 0 ? 'Start your streak!' : '$streak day streak', style: const TextStyle(color: Color(0xFFFFD54F), fontSize: 12, fontWeight: FontWeight.w800))),
                          ],
                        ),
                        Text(status, style: const TextStyle(color: Color(0xFFBFEAFF), fontSize: 11)),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: onPressed,
                            icon: const Icon(Icons.play_arrow_rounded, size: 24),
                            label: Text(solvedToday ? 'VIEW' : 'PLAY', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD500),
                              foregroundColor: const Color(0xFF171D69),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              elevation: 6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeonIconButton extends StatelessWidget {
  final IconData icon; final VoidCallback onTap;
  const _NeonIconButton({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFF11275E),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF35DFFF)),
            boxShadow: const [BoxShadow(color: Color(0x4435DFFF), blurRadius: 8)],
          ),
          child: Icon(icon, color: Colors.white, size: 21),
        ),
      ),
    );
  }
}

class _CoinPill extends StatelessWidget {
  final int coins;
  const _CoinPill({required this.coins});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF10275D),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF42E5FF)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFD54F), size: 17),
          const SizedBox(width: 4),
          Text('$coins', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        ]),
      );
}

class _BottomQuickLinks extends StatelessWidget {
  final void Function(String) onTap;
  const _BottomQuickLinks({required this.onTap});

  static const _entries = <(IconData, String)>[
    (Icons.card_giftcard_rounded, 'Rewards'),
    (Icons.emoji_events_rounded, 'Achievements'),
    (Icons.bar_chart_rounded, 'Stats'),
    (Icons.info_rounded, 'About'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1D49),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF246AC9)),
      ),
      child: Row(
        children: _entries.map((entry) {
          final icon = entry.$1;
          final label = entry.$2;
          return Expanded(
            child: InkWell(
              onTap: () => onTap(label),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: const Color(0xFF52DEFF), size: 22),
                  const SizedBox(height: 3),
                  Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DifficultyImage extends StatelessWidget {
  final String asset;
  final VoidCallback onTap;

  const _DifficultyImage({required this.asset, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Image.asset(asset, fit: BoxFit.contain),
      ),
    );
  }
}


/// Reserved banner space. Replace the child with an AdMob adaptive banner widget
/// when ad units are configured; this slot prevents the home layout shifting.
class _HomeAdBannerSlot extends StatelessWidget {
  const _HomeAdBannerSlot();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF101B48), Color(0xFF29115B)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF4A9BFF)),
        boxShadow: const [BoxShadow(color: Color(0x332A9EFF), blurRadius: 8)],
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.campaign_rounded, color: Color(0xFF58DFFF), size: 26),
          SizedBox(width: 9),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ADVERTISEMENT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
              Text('Banner slot • Adaptive ad space', style: TextStyle(color: Color(0xFFB6CFFF), fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}
