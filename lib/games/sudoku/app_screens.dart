import 'package:flutter/material.dart';
import 'app_progress.dart';
import 'policy_links.dart';
import 'rate_prompt.dart';
import 'daily_progress.dart';
import 'daily_calendar_screen.dart';
import 'sudoku_engine.dart';

const _neonBlue = Color(0xFF42E5FF);
const _cardBg = Color(0xFF10275D);

/// Shared dark-neon card used across the app's secondary screens.
class NeonCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  const NeonCard({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: margin,
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _neonBlue.withValues(alpha: 0.5)),
          boxShadow: [BoxShadow(color: _neonBlue.withValues(alpha: 0.15), blurRadius: 12)],
        ),
        child: child,
      );
}

class _Scaffold extends StatelessWidget {
  final String title;
  final Widget body;
  const _Scaffold({required this.title, required this.body});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0B1A3F),
        appBar: AppBar(
          title: Text(title),
          backgroundColor: const Color(0xFF0B1A3F),
          foregroundColor: Colors.white,
        ),
        body: body,
      );
}

// ---------------------------------------------------------------- Stats

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  AppProgress? _p;
  int _dailyStreak = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await AppProgress.load();
    final daily = await DailyProgress.load();
    if (mounted) {
      setState(() {
        _p = p;
        _dailyStreak = daily.currentStreak(DateTime.now());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return _Scaffold(
      title: 'Your stats',
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (p.played == 0)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Play a puzzle to start tracking your progress.',
                        style: TextStyle(color: Colors.white70)),
                  ),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    _tile(Icons.grid_on_rounded, 'Puzzles played', '${p.played}'),
                    _tile(Icons.emoji_events_rounded, 'Wins', '${p.wins}'),
                    _tile(Icons.percent_rounded, 'Win rate', '${(p.winRate * 100).round()}%'),
                    _tile(Icons.local_fire_department_rounded, 'Daily streak', '$_dailyStreak days'),
                    _tile(Icons.trending_up_rounded, 'Best win streak', '${p.bestWinStreak}'),
                    _tile(Icons.psychology_rounded, 'No-hint wins', '${p.noHintWins}'),
                    _tile(Icons.lightbulb_rounded, 'Hints used', '${p.hintsUsed}'),
                    _tile(Icons.close_rounded, 'Avg mistakes', p.avgMistakes.toStringAsFixed(1)),
                  ],
                ),
                NeonCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month_rounded, color: _neonBlue),
                    title: const Text('Daily calendar', style: TextStyle(color: Colors.white)),
                    subtitle: const Text('See your solved days', style: TextStyle(color: Colors.white70)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.white70),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DailyCalendarScreen()),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Best times (no hints)',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (final d in SudokuDifficulty.values)
                  NeonCard(
                    child: Row(
                      children: [
                        const Icon(Icons.timer_rounded, color: _neonBlue),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(d.name[0].toUpperCase() + d.name.substring(1),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                        Text(
                          p.bestSeconds(d) == null ? '--:--' : formatPlayTime(p.bestSeconds(d)!),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                const Text('Wins by difficulty',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                for (final d in SudokuDifficulty.values) _difficultyBar(p, d),
              ],
            ),
    );
  }

  Widget _tile(IconData icon, String label, String value) => NeonCard(
        margin: EdgeInsets.zero,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _neonBlue, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      );

  Widget _difficultyBar(AppProgress p, SudokuDifficulty d) {
    final wins = p.winsOf(d);
    final most = SudokuDifficulty.values.map(p.winsOf).reduce((a, b) => a > b ? a : b);
    return NeonCard(
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(d.name[0].toUpperCase() + d.name.substring(1),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: most == 0 ? 0 : wins / most,
              minHeight: 10,
              borderRadius: BorderRadius.circular(6),
              backgroundColor: Colors.white12,
              color: _neonBlue,
            ),
          ),
          const SizedBox(width: 12),
          Text('$wins', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// --------------------------------------------------------- Achievements

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  AppProgress? _p;

  @override
  void initState() {
    super.initState();
    AppProgress.load().then((p) {
      if (mounted) setState(() => _p = p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final unlocked = p == null ? 0 : achievementDefs.where((a) => p.isUnlocked(a.id)).length;
    return _Scaffold(
      title: 'Achievements',
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                NeonCard(
                  child: Row(
                    children: [
                      const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD54F), size: 36),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text('$unlocked of ${achievementDefs.length} unlocked',
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                for (final a in achievementDefs) _achievement(p, a),
              ],
            ),
    );
  }

  Widget _achievement(AppProgress p, AchievementDef a) {
    final done = p.isUnlocked(a.id);
    final value = (a.progress(p) / a.target).clamp(0.0, 1.0);
    return NeonCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: done
                  ? const LinearGradient(colors: [Color(0xFFFFD54F), Color(0xFFFFA000)])
                  : null,
              color: done ? null : Colors.white12,
            ),
            child: Icon(a.icon, color: done ? Colors.white : Colors.white60, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title,
                    style: TextStyle(
                        color: done ? Colors.white : Colors.white70,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                Text(a.description, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: done ? 1 : value,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: Colors.white12,
                  color: done ? const Color(0xFF55FF8A) : _neonBlue,
                ),
              ],
            ),
          ),
          if (done)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.check_circle, color: Color(0xFF55FF8A)),
            ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------- Rewards

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  AppProgress? _p;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await AppProgress.load();
    if (mounted) setState(() => _p = p);
  }

  Future<void> _claim() async {
    final p = _p;
    if (p == null) return;
    final claimed = await p.claimDailyReward(DateTime.now());
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(claimed ? '+20 coins added!' : 'You already claimed today.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return _Scaffold(
      title: 'Rewards',
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                NeonCard(
                  child: Row(
                    children: [
                      const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFD54F), size: 40),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Your coins', style: TextStyle(color: Colors.white70)),
                          Text('${p.coins}',
                              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
                NeonCard(
                  child: Row(
                    children: [
                      const Icon(Icons.card_giftcard_rounded, color: _neonBlue, size: 32),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Daily login bonus\n+20 coins',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                      FilledButton(
                        onPressed: p.dailyRewardAvailable ? _claim : null,
                        child: Text(p.dailyRewardAvailable ? 'Claim' : 'Claimed'),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 8, 4, 8),
                  child: Text(
                    'Earn coins by solving puzzles: Easy 10, Medium 20, Hard 35. Spend them on extra hints and new themes. Unlimited-mistakes mode pays half. '
                    'No-hint solves add 5 more, and daily puzzles add 25.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Reward history',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                if (p.history.isEmpty)
                  const Text('No rewards yet. Solve a puzzle to earn your first coins.',
                      style: TextStyle(color: Colors.white70)),
                for (final e in p.history)
                  NeonCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.text, style: const TextStyle(color: Colors.white)),
                              Text(e.date, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text(e.amount >= 0 ? '+${e.amount}' : '${e.amount}',
                            style: TextStyle(
                                color: e.amount >= 0 ? const Color(0xFF55FF8A) : const Color(0xFFFFB35A),
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------- About

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => _Scaffold(
        title: 'About',
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Image.asset(
                'assets/images/jua_sudoku_logo_transparent.png',
                height: 130,
                errorBuilder: (_, _, _) => const Icon(Icons.grid_on, size: 96, color: _neonBlue),
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text('JUA Sudoku',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            ),
            const Center(child: Text('Play • Think • Win', style: TextStyle(color: Color(0xFFFFD54F)))),
            const SizedBox(height: 4),
            const Center(child: Text('Version 1.0.0', style: TextStyle(color: Colors.white70))),
            const SizedBox(height: 24),
            const NeonCard(
              child: Text(
                'Your puzzles, stats, coins and settings are stored only on this device. '
                'The app needs no account. It shows ads from Google AdMob, which use your '
                'device\'s advertising ID. See the privacy policy below.',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
            ),
            const NeonCard(
              child: Text(
                'Credits\nArtwork: JUA Sudoku owl mascot, logo and theme backgrounds.\nBuilt with Flutter.',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
            ),
            const NeonCard(
              child: Text(
                'Support\ngtechtechnologies.ke@gmail.com',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
            ),
            const PolicyLinks(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => rateApp(storePage: true),
                icon: const Icon(Icons.star_rounded),
                label: const Text('Rate JUA Sudoku'),
              ),
            ),
          ],
        ),
      );
}
