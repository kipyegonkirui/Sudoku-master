import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'music_service.dart';
import 'sudoku_home.dart';

/// Loading screen.
///
/// The owl logo bounces in over the scenery, stars twinkle and the bar fills,
/// then it fades into the home screen. Tap to skip.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

const _navy = Color(0xFF0A2E7A);
const _background = AssetImage('assets/images/launch_background.jpg');
const _logo = AssetImage('assets/images/launch_logo.png');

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
    precacheImage(_background, context);
    precacheImage(_logo, context);
    if (MediaQuery.of(context).disableAnimations) {
      // Reduce motion: show the finished logo briefly, without movement.
      _c.value = 0.9;
      Future<void>.delayed(const Duration(milliseconds: 600), _finish);
    } else {
      _c.forward();
    }
  }

  void _finish() {
    if (!mounted || _finished) return;
    _finished = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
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
      backgroundColor: const Color(0xFF1267D8),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(
                scale: 1 + 0.06 * _c.value,
                child: const Image(
                  image: _background,
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                ),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final width = math.min(
                      math.min(box.maxWidth * 0.9, box.maxHeight * 0.52),
                      460.0,
                    );
                    return Column(
                      children: [
                        const Spacer(flex: 2),
                        _animatedLogo(width),
                        const Spacer(),
                        _progress(width * 0.82),
                        const Spacer(flex: 2),
                        _tip(width),
                        const SizedBox(height: 20),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _animatedLogo(double width) {
    final enter = _seg(0.04, 0.34, Curves.easeOutBack);
    final bob = math.sin(_c.value * math.pi * 4) * width * 0.012;

    return SizedBox(
      width: width,
      height: width * 893 / 741,
      child: Opacity(
        opacity: _seg(0.04, 0.16),
        child: Transform.translate(
          offset: Offset(0, bob),
          child: Transform.scale(
            scale: 0.3 + 0.7 * enter,
            child: CustomPaint(
              foregroundPainter: _StarsPainter(
                time: _c.value,
                visible: _seg(0.3, 0.4),
              ),
              child: const Image(image: _logo, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  Widget _progress(double width) {
    final value = _seg(0.15, 0.92, Curves.easeInOut);
    const label = TextStyle(
      color: _navy,
      fontSize: 16,
      fontWeight: FontWeight.w900,
      shadows: [Shadow(color: Colors.white, blurRadius: 8)],
    );

    return Opacity(
      opacity: _seg(0.12, 0.25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Loading your game...', style: label),
          const SizedBox(height: 8),
          Container(
            width: width,
            height: 22,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: value,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFE082), Color(0xFFFFB300)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text('${(value * 100).round()}%', style: label),
        ],
      ),
    );
  }

  Widget _tip(double width) {
    return Opacity(
      opacity: _seg(0.3, 0.45),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Tip: use hints wisely to keep your streak alive!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _navy,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Small four-point stars twinkling around the logo.
class _StarsPainter extends CustomPainter {
  _StarsPainter({required this.time, required this.visible});

  final double time;
  final double visible;

  // (x, y) as fractions of the logo box, and a phase offset.
  static const _spots = [
    (0.10, 0.18, 0.0),
    (0.90, 0.22, 0.35),
    (0.02, 0.45, 0.6),
    (0.98, 0.50, 0.15),
    (0.20, 0.34, 0.8),
    (0.82, 0.06, 0.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, phase) in _spots) {
      final k = math.max(0.0, math.sin((time * 2 + phase) * 2 * math.pi));
      final r = size.width * 0.045 * k * visible;
      if (r <= 0) continue;
      final c = Offset(size.width * x, size.height * y);
      final path = Path()..moveTo(c.dx, c.dy - r);
      for (var i = 1; i < 8; i++) {
        final a = -math.pi / 2 + i * math.pi / 4;
        final d = i.isEven ? r : r * 0.28;
        path.lineTo(c.dx + d * math.cos(a), c.dy + d * math.sin(a));
      }
      canvas.drawPath(path..close(), Paint()..color = const Color(0xFFFFF176));
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) =>
      old.time != time || old.visible != visible;
}
