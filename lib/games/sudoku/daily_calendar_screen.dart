import 'package:flutter/material.dart';
import 'daily_progress.dart';
import 'sudoku_game_screen.dart';

const _green = Color(0xFF55FF8A);
const _amber = Color(0xFFFFC857);
const _neon = Color(0xFF42E5FF);

/// Month view of daily puzzles. Green = solved, amber = solved with a hint.
class DailyCalendarScreen extends StatefulWidget {
  const DailyCalendarScreen({super.key});

  @override
  State<DailyCalendarScreen> createState() => _DailyCalendarScreenState();
}

class _DailyCalendarScreenState extends State<DailyCalendarScreen> {
  DailyProgress? _progress;
  late DateTime _month;
  final _today = DateTime.now();

  @override
  void initState() {
    super.initState();
    _month = DateTime(_today.year, _today.month);
    _load();
  }

  Future<void> _load() async {
    final p = await DailyProgress.load();
    if (mounted) setState(() => _progress = p);
  }

  bool get _canGoForward => _month.isBefore(DateTime(_today.year, _today.month));

  void _shift(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  DateTime _day(int d) => DateTime(_month.year, _month.month, d);

  bool _isToday(DateTime d) => d.year == _today.year && d.month == _today.month && d.day == _today.day;

  void _tapDay(DateTime day) {
    final p = _progress;
    if (p == null) return;
    final future = day.isAfter(DateTime(_today.year, _today.month, _today.day));
    if (future) return;
    if (p.isSolved(day)) {
      final hint = p.usedHint(day) ?? false;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(hint ? 'Solved with a hint.' : 'Solved without a hint. Nice!'),
      ));
      return;
    }
    if (!_isToday(day)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This daily puzzle was not solved.')),
      );
      return;
    }
    // Today's puzzle, not solved yet: open it.
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SudokuGameScreen(
          difficulty: DailyProgress.difficulty,
          fixedPuzzle: DailyProgress.puzzleFor(day),
          title: 'Daily puzzle',
          onSolved: (usedHint) {
            p.markSolved(day, usedHint: usedHint);
          },
        ),
      ),
    ).then((_) => _load());
  }

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final p = _progress;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = _month.weekday - 1; // Monday-first grid
    final solvedThisMonth = p == null
        ? 0
        : [for (var d = 1; d <= days; d++) if (p.isSolved(_day(d))) d].length;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1A3F),
      appBar: AppBar(
        title: const Text('Daily calendar'),
        backgroundColor: const Color(0xFF0B1A3F),
        foregroundColor: Colors.white,
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                      onPressed: () => _shift(-1),
                    ),
                    Text('${_months[_month.month - 1]} ${_month.year}',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: Icon(Icons.chevron_right, color: _canGoForward ? Colors.white : Colors.white24),
                      onPressed: _canGoForward ? () => _shift(1) : null,
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final w in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                      Expanded(
                        child: Center(
                          child: Text(w, style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  children: [
                    for (var i = 0; i < lead; i++) const SizedBox.shrink(),
                    for (var d = 1; d <= days; d++) _dayCell(p, d),
                  ],
                ),
                const SizedBox(height: 16),
                _legend(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _stat('Solved this month', '$solvedThisMonth')),
                    const SizedBox(width: 12),
                    Expanded(child: _stat('Current streak', '${p.currentStreak(_today)} days')),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _dayCell(DailyProgress p, int d) {
    final day = _day(d);
    final future = day.isAfter(DateTime(_today.year, _today.month, _today.day));
    final solved = p.isSolved(day);
    final hinted = solved && (p.usedHint(day) ?? false);
    final today = _isToday(day);

    Color bg = const Color(0xFF10275D);
    if (solved) bg = hinted ? _amber : _green;

    return GestureDetector(
      onTap: future ? null : () => _tapDay(day),
      child: Container(
        decoration: BoxDecoration(
          color: future ? const Color(0xFF10275D).withValues(alpha: 0.4) : bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: today ? _neon : Colors.transparent, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(
          '$d',
          style: TextStyle(
            color: solved ? Colors.black87 : (future ? Colors.white24 : Colors.white),
            fontWeight: today || solved ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _legend() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        children: const [
          _Legend(color: _green, label: 'Solved'),
          _Legend(color: _amber, label: 'Solved with hint'),
          _Legend(color: Color(0xFF10275D), label: 'Not solved'),
        ],
      );

  Widget _stat(String label, String value) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF10275D),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _neon.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      );
}
