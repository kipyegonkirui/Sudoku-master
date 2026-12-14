import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'music_service.dart';
import 'sudoku_home.dart';

/// Launch animation.
///
/// The logo settles in on a calm backdrop, then the numbers of a 3x3 box pop in
/// one by one while the app opens. Tap to skip.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

const _art = AssetImage('assets/images/launch_art.webp');
const _backdrop = Color(0xFF011E5A); // Matches the edges of the logo art.
const _gold = Color(0xFFFFC21A);

// A valid box, and the order in which its cells appear (diagonal sweep).
const _numbers = [5, 3, 7, 6, 1, 9, 8, 2, 4];
const _order = [0, 1, 3, 2, 4, 6, 5, 7, 8];

class _SudokuSplashState extends State<SudokuSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
  bool _started = false;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Start the background music (it respects the saved Music setting).
    unawaited(MusicService.instance.init());
    precacheImage(_art, context);
    if (MediaQuery.of(context).disableAnimations) {
      // Reduce motion: show the finished logo briefly, without movement.
      _c.value = 0.9;
      Future<void>.delayed(const Duration(milliseconds: 700), _finish);
    } else {
      _c.forward();
    }
  }

  void _finish() {
    if (!mounted || _finished) return;
    _finished = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const SudokuHome(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _seg(double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((_c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backdrop,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Opacity(
              opacity: 1 - _seg(0.93, 1),
              child: LayoutBuilder(
                builder: (context, box) {
                  final logo = math.min(box.maxWidth, box.maxHeight * 0.62);
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Opacity(
                        opacity: _seg(0, 0.18),
                        child: Transform.scale(
                          scale: 0.9 + 0.1 * _seg(0, 0.3, Curves.easeOutCubic),
                          child: Image(image: _art, width: logo, height: logo),
                        ),
                      ),
                      SizedBox(height: box.maxHeight * 0.05),
                      _grid(math.min(logo * 0.4, box.maxHeight * 0.22)),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(double side) {
    final gap = side * 0.04;
    final cell = (side - 2 * gap) / 3;
    return Opacity(
      opacity: _seg(0.1, 0.25),
      child: SizedBox.square(
        dimension: side,
        child: Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (var i = 0; i < 9; i++) _cell(i, cell)],
        ),
      ),
    );
  }

  Widget _cell(int i, double size) {
    final start = 0.24 + _order[i] * 0.065;
    final pop = _seg(start, start + 0.14, Curves.easeOutBack);
    // The last cell turns gold: loading is done.
    final last = i == 8 ? _seg(0.8, 0.88) : 0.0;

    return Container(
      // Rounding down keeps three cells on every row.
      width: size.floorToDouble(),
      height: size.floorToDouble(),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color.lerp(Colors.white.withValues(alpha: 0.12), _gold, last),
        borderRadius: BorderRadius.circular(size * 0.2),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Transform.scale(
        scale: pop,
        child: Text(
          '${_numbers[i]}',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: Color.lerp(Colors.white, _backdrop, last),
            fontSize: size * 0.6,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
      ),
    );
  }
}
