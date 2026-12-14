import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'music_service.dart';
import 'sudoku_home.dart';

/// Launch animation.
///
/// The logo settles in on a calm backdrop, then letter tiles drop in one by one
/// to spell JUA SUDOKU while the app opens. Tap to skip.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

const _art = AssetImage('assets/images/launch_art.webp');
const _backdrop = Color(0xFF011E5A); // Matches the edges of the logo art.
const _gold = Color(0xFFFFC21A);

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
                      _word(math.min(logo * 0.92, box.maxWidth - 24)),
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

  Widget _word(double width) {
    final gap = width * 0.015;
    // Six tiles of SUDOKU fill the width. Rounding down avoids overflow.
    final size = ((width - 5 * gap) / 6).floorToDouble();

    Widget row(String word, int first, Color tile) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < word.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              _tile(word[i], first + i, size, tile),
            ],
          ],
        );

    return Semantics(
      label: 'JUA Sudoku',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row('JUA', 0, _gold),
          SizedBox(height: gap * 2),
          row('SUDOKU', 3, Colors.white),
        ],
      ),
    );
  }

  Widget _tile(String letter, int index, double size, Color color) {
    final start = 0.2 + index * 0.065;
    final drop = _seg(start, start + 0.18, Curves.bounceOut);

    return Opacity(
      opacity: _seg(start, start + 0.03),
      child: Transform.translate(
        offset: Offset(0, (drop - 1) * size * 3),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(size * 0.2),
          ),
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: _backdrop,
              fontSize: size * 0.66,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
