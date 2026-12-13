import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'background_music.dart';
import 'logo_animation.dart';
import 'sudoku_home.dart';

/// Loading screen: the owl slides in, the logo bounces in, Sudoku digits drift
/// around it, and a gold progress bar fills with a star. Tips rotate, then the
/// screen fades into the home screen.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

class _SudokuSplashState extends State<SudokuSplash> with TickerProviderStateMixin {
  static const _tips = [
    'Tip: Use hints wisely to keep your streak alive!',
    'Tip: Tap a number to see every square where it matches.',
    'Tip: Check the "left" count to plan your next move.',
    'Tip: Finishing a row, column or box lights it up.',
    'Tip: Undo cannot reverse a hint, so think first.',
  ];

  // Digits that drift around the logo: (digit, x fraction, y fraction, phase).
  static const _digits = [
    (5, 0.08, 0.16, 0.0),
    (3, 0.82, 0.12, 1.3),
    (7, 0.10, 0.36, 2.1),
    (1, 0.84, 0.34, 3.4),
    (9, 0.46, 0.03, 4.2),
    (4, 0.70, 0.40, 5.0),
  ];

  late final AnimationController _owlIn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final AnimationController _logoIn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  // Repeats forever: drives the owl's squash, and the digits' drift.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  Timer? _tipTimer;
  int _tip = 0;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _logoIn.forward();
    });
    _progress.forward();
    BackgroundMusic.instance.start();
    _progress.addStatusListener((status) {
      if (status == AnimationStatus.completed) _goHome();
    });
    _tipTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (mounted) setState(() => _tip = (_tip + 1) % _tips.length);
    });
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _owlIn.dispose();
    _logoIn.dispose();
    _idle.dispose();
    _progress.dispose();
    super.dispose();
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => const SudokuHome(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2F8BFF),
      body: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final logoW = w * 0.80;
          final owlH = h * 0.30;
          final owlW = owlH * (680 / 914);

          return Stack(
            children: [
              // Sky gradient, matching the artwork's blue.
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF2F8BFF), Color(0xFFB7E3FF), Color(0xFF2A56C6)],
                      stops: [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),

              // Floating Sudoku digits around the logo.
              for (final d in _digits)
                Positioned(
                  left: d.$2 * w,
                  top: d.$3 * h,
                  child: AnimatedBuilder(
                    animation: _idle,
                    builder: (context, child) {
                      final a = _idle.value * 2 * pi + d.$4;
                      return Transform.translate(
                        offset: Offset(sin(a) * 10, cos(a) * 8),
                        child: Opacity(opacity: 0.45 + 0.35 * sin(a).abs(), child: child),
                      );
                    },
                    child: Text(
                      '${d.$1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        shadows: [Shadow(color: Color(0xFF0D47A1), blurRadius: 10)],
                      ),
                    ),
                  ),
                ),

              // Logo: bounces in from 60% scale.
              Positioned(
                top: h * 0.07,
                left: (w - logoW) / 2,
                width: logoW,
                child: AnimatedBuilder(
                  animation: _logoIn,
                  builder: (context, child) => Transform.scale(
                    scale: 0.6 + 0.4 * Curves.elasticOut.transform(_logoIn.value),
                    child: child,
                  ),
                  child: const JuaLogoAnimation(),
                ),
              ),

              // Owl: slides in from the left, then gives a short squash
              // every few seconds (a stand-in for a blink).
              Positioned(
                top: h * 0.42,
                left: w * 0.02,
                width: owlW,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_owlIn, _idle]),
                  builder: (context, child) {
                    final slide = Curves.easeOutBack.transform(_owlIn.value);
                    final t = _idle.value;
                    final squash = (t > 0.90 && t < 1.0) ? sin((t - 0.90) / 0.10 * pi) : 0.0;
                    return Opacity(
                      opacity: _owlIn.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(-(owlW + w * 0.02) * (1 - slide), 0),
                        child: Transform.scale(scaleY: 1 - 0.06 * squash, child: child),
                      ),
                    );
                  },
                  child: Image.asset('assets/images/owl_mascot_transparent.png'),
                ),
              ),

              // Bottom panel: loading text, progress bar and tips.
              Align(
                alignment: Alignment.bottomCenter,
                child: _panel(MediaQuery.paddingOf(context).bottom),
              ),
            ],
          );
        },
      ),
    );
  }

  // Height follows the content, so tips never overflow on small screens.
  Widget _panel(double bottomInset) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, 20, 24, 16 + bottomInset),
      decoration: const BoxDecoration(
        color: Color(0xE6101E4A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Loading your game...',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: _progress,
            builder: (context, _) => _ProgressBar(value: _progress.value),
          ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: _progress,
            builder: (context, _) => Text(
              '${(_progress.value * 100).round()}%',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _TipCard(key: ValueKey(_tip), text: _tips[_tip]),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final fill = w * value;
        return SizedBox(
          height: 30,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2F7A),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFF5C7CFA)),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: fill,
                    height: 30,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFFFFD54F), Color(0xFFFFB300)]),
                    ),
                  ),
                ),
              ),
              // Glowing star riding the end of the bar.
              Positioned(
                left: (fill - 20).clamp(0.0, w - 40),
                top: -6,
                child: const Icon(
                  Icons.star,
                  color: Colors.amberAccent,
                  size: 40,
                  shadows: [Shadow(color: Colors.amber, blurRadius: 18)],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TipCard extends StatelessWidget {
  final String text;
  const _TipCard({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb, color: Color(0xFFFFB300), size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF1B2F7A),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
