import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'music_service.dart';
import 'sudoku_home.dart';

/// Loading screen: the owl floats in, the wordmark pops up, and nine Sudoku
/// tiles (1 to 9) light up gold one by one. Then it fades into the home screen.
/// The layout is sized from the screen, so it cannot overflow on small phones.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

class _SudokuSplashState extends State<SudokuSplash> with TickerProviderStateMixin {
  static const _navyTop = Color(0xFF16348F);
  static const _navyBottom = Color(0xFF0B1F5E);
  static const _gold = Color(0xFFFFC21A);

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  // Repeats: gentle owl bob.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  // 0 -> 1 over the loading time; drives the tiles.
  late final AnimationController _load = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2900),
  );

  @override
  void initState() {
    super.initState();
    // Start the background music (it respects the saved Music setting).
    unawaited(MusicService.instance.init());
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _load.forward();
    });
    _load.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 250), _goHome);
      }
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _idle.dispose();
    _load.dispose();
    super.dispose();
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const SudokuHome(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navyBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_navyTop, _navyBottom],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final h = c.maxHeight;
              // Owl never takes more than 40% of the height or 70% of the width.
              final owl = min(h * 0.40, w * 0.70);
              final wordW = min(w * 0.72, h * 0.30 * (1200 / 560));
              final tile = min((w - 48) / 9 - 6, 34.0);
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: Listenable.merge([_intro, _idle]),
                    builder: (context, child) {
                      final t = Curves.easeOutBack.transform(_intro.value.clamp(0.0, 1.0));
                      final bob = sin(_idle.value * pi) * 6;
                      return Opacity(
                        opacity: _intro.value.clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, (1 - t) * 40 - bob),
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      'assets/images/app_icon_foreground.png',
                      width: owl,
                      height: owl,
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(height: h * 0.01),
                  AnimatedBuilder(
                    animation: _intro,
                    builder: (context, child) {
                      final t = Curves.elasticOut.transform(
                        ((_intro.value - 0.3) / 0.7).clamp(0.0, 1.0),
                      );
                      return Opacity(
                        opacity: ((_intro.value - 0.3) / 0.4).clamp(0.0, 1.0),
                        child: Transform.scale(scale: 0.7 + 0.3 * t, child: child),
                      );
                    },
                    child: Image.asset(
                      'assets/images/jua_sudoku_wordmark.png',
                      width: wordW,
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(height: h * 0.035),
                  AnimatedBuilder(
                    animation: _load,
                    builder: (context, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 9; i++)
                          _Tile(
                            digit: i + 1,
                            size: tile,
                            lit: _load.value * 9 >= i + 0.5,
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: h * 0.02),
                  const Text(
                    'Loading...',
                    style: TextStyle(
                      color: Color(0xFFB9C8FF),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final int digit;
  final double size;
  final bool lit;
  const _Tile({required this.digit, required this.size, required this.lit});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      width: size,
      height: size,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: lit ? _SudokuSplashState._gold : const Color(0xFF1B3A9E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: lit ? const Color(0xFFFFE28A) : const Color(0xFF3F63D6),
          width: 1.5,
        ),
        boxShadow: lit
            ? const [BoxShadow(color: Color(0x88FFC21A), blurRadius: 12)]
            : const [],
      ),
      child: Text(
        '$digit',
        style: TextStyle(
          color: lit ? const Color(0xFF0B1F5E) : const Color(0xFF8FA6F0),
          fontSize: size * 0.55,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
