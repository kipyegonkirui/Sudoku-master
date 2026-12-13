import 'package:flutter/material.dart';
import 'app_progress.dart';
import 'sudoku_themes.dart';

/// Number of cards per row. Use 3 for a wider look on tablets.
const int _columns = 2;

/// Sample puzzle shown on every card, so the themes can be compared.
const _sampleRows = [
  '530070000', '600195000', '098000060', '800060003', '400803001',
  '700020006', '060000280', '000419005', '000080079',
];

class ThemeSelectionScreen extends StatefulWidget {
  final SudokuThemeData selected;
  const ThemeSelectionScreen({super.key, required this.selected});

  @override
  State<ThemeSelectionScreen> createState() => _ThemeSelectionScreenState();
}

class _ThemeSelectionScreenState extends State<ThemeSelectionScreen> {
  late SudokuThemeData _current = widget.selected;
  AppProgress? _progress;

  @override
  void initState() {
    super.initState();
    AppProgress.load().then((p) {
      if (mounted) setState(() => _progress = p);
    });
  }

  bool _locked(SudokuThemeData t) => _progress != null && !_progress!.isThemeUnlocked(t.id);

  Future<void> _tap(SudokuThemeData t) async {
    final p = _progress;
    if (p == null || !_locked(t)) {
      setState(() => _current = t);
      return;
    }
    final price = themePrices[t.id] ?? 0;
    final buy = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Unlock ${t.name}?'),
        content: Text(p.coins >= price
            ? 'Spend $price coins to unlock this theme forever. You have ${p.coins} coins.'
            : 'This theme costs $price coins. You have ${p.coins}. Win puzzles to earn more.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          if (p.coins >= price)
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Unlock ($price)')),
        ],
      ),
    );
    if (buy != true || !mounted) return;
    if (await p.unlockTheme(t.id)) {
      final fresh = await AppProgress.load();
      if (mounted) {
        setState(() {
          _progress = fresh;
          _current = t;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select your theme')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'Personalize your Sudoku experience',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: GridView.count(
              crossAxisCount: _columns,
              padding: const EdgeInsets.all(12),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.66,
              children: [
                for (final t in SudokuThemes.all)
                  _ThemeCard(
                    theme: t,
                    selected: t.id == _current.id,
                    locked: _locked(t),
                    price: themePrices[t.id],
                    onTap: () => _tap(t),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _current.accent),
                onPressed: () => Navigator.pop(context, _current),
                icon: const Icon(Icons.palette),
                label: const Text('Apply theme', style: TextStyle(fontSize: 17)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final SudokuThemeData theme;
  final bool selected;
  final bool locked;
  final int? price;
  final VoidCallback onTap;

  const _ThemeCard({
    required this.theme,
    required this.selected,
    required this.onTap,
    this.locked = false,
    this.price,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFF43A047) : Colors.white,
            width: selected ? 3 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: t.accent.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [t.bgTop, t.bgBottom],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Image.asset(
                      'assets/images/bg_${t.id}.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: _MiniBoard(theme: t),
                    ),
                    if (selected)
                      const Positioned(top: 8, right: 8, child: _CheckBadge()),
                    if (locked)
                      Positioned.fill(
                        child: ColoredBox(
                          color: Colors.black54,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.lock_rounded, color: Colors.white, size: 36),
                              const SizedBox(height: 6),
                              Text('${price ?? 0} coins',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                color: t.header,
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                child: Text(
                  t.name,
                  style: TextStyle(
                    color: t.headerText,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBoard extends StatelessWidget {
  final SudokuThemeData theme;
  const _MiniBoard({required this.theme});

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: t.board.withValues(alpha: 0.92),
            border: Border.all(color: t.strongGrid, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              for (var r = 0; r < 9; r++)
                Expanded(
                  child: Row(
                    children: [
                      for (var c = 0; c < 9; c++)
                        Expanded(
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(
                                  width: (c == 2 || c == 5) ? 1.2 : 0.3,
                                  color: t.strongGrid,
                                ),
                                bottom: BorderSide(
                                  width: (r == 2 || r == 5) ? 1.2 : 0.3,
                                  color: t.strongGrid,
                                ),
                              ),
                            ),
                            child: Text(
                              _sampleRows[r][c] == '0' ? '' : _sampleRows[r][c],
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: t.givenNumber,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckBadge extends StatelessWidget {
  const _CheckBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      padding: const EdgeInsets.all(2),
      child: const Icon(Icons.check_circle, color: Color(0xFF43A047), size: 28),
    );
  }
}
