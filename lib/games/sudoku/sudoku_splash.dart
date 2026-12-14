import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'music_service.dart';
import 'sudoku_home.dart';

/// Launch animation.
///
/// Every piece of the logo arrives on its own: emblem, number tiles, owl, JUA,
/// crown, Sudoku, both ribbons and the stars. Tap to skip.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

const _backdrop = Color(0xFF011E5A); // Same colour as the system splash.

const _pieces = [
  'emblem',
  'owl',
  'jua',
  'crown',
  'sudoku',
  'play',
  'challenge',
  'stars',
];

AssetImage _asset(String name) => AssetImage('assets/images/launch_$name.png');

// The scene is laid out on this canvas and scaled to fit any screen.
const _sceneWidth = 1000.0;
const _sceneHeight = 1600.0;

class _SudokuSplashState extends State<SudokuSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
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
    for (final name in _pieces) {
      precacheImage(_asset(name), context);
    }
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

  // A gentle repeating wave, used to keep settled pieces alive.
  double _wave(double phase, [double speed = 3]) =>
      math.sin((_c.value * speed + phase) * 2 * math.pi);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backdrop,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final exit = _seg(0.92, 1, Curves.easeInCubic);
            return Opacity(
              opacity: 1 - exit,
              child: CustomPaint(
                painter: _RaysPainter(turn: _c.value, fade: _seg(0, 0.2)),
                child: SafeArea(
                  child: Center(
                    child: Transform.scale(
                      scale: 1 + 0.5 * exit,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: FittedBox(child: _scene()),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// One picture placed on the scene, with its own movement.
  Widget _piece(
    String name, {
    required double left,
    required double top,
    required double width,
    double opacity = 1,
    Offset offset = Offset.zero,
    double scaleX = 1,
    double scaleY = 1,
    double angle = 0,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: offset,
          child: Transform.rotate(
            angle: angle,
            child: Transform.scale(
              scaleX: scaleX,
              scaleY: scaleY,
              child: Image(image: _asset(name), fit: BoxFit.fitWidth),
            ),
          ),
        ),
      ),
    );
  }

  /// A number tile that flies in from [from] and then floats.
  Widget _tile(int i, String digit, Offset at, Offset from, Color color) {
    final start = 0.1 + i * 0.05;
    final fly = _seg(start, start + 0.2, Curves.easeOutBack);
    return Positioned(
      left: at.dx + from.dx * (1 - fly),
      top: at.dy + from.dy * (1 - fly) + 14 * _wave(i * 0.25),
      child: Opacity(
        opacity: _seg(start, start + 0.05),
        child: Transform.rotate(
          angle: (i.isEven ? -1 : 1) * (0.14 + (1 - fly) * 3),
          child: Container(
            width: 124,
            height: 124,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white70, width: 5),
              boxShadow: [BoxShadow(color: color, blurRadius: 30)],
            ),
            child: Text(
              digit,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 78,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scene() {
    final emblem = _seg(0.02, 0.24, Curves.easeOutBack);
    final owl = _seg(0.14, 0.36, Curves.easeOutBack);
    final jua = _seg(0.32, 0.48, Curves.elasticOut);
    final crown = _seg(0.44, 0.60, Curves.bounceOut);
    final sudoku = _seg(0.50, 0.66, Curves.easeOutBack);
    final play = _seg(0.60, 0.74, Curves.easeOutBack);
    final challenge = _seg(0.68, 0.82, Curves.easeOutBack);
    final stars = _seg(0.72, 0.86, Curves.easeOutBack);
    const blue = Color(0xFF1E6BE0);
    const purple = Color(0xFF7B33D6);

    return SizedBox(
      width: _sceneWidth,
      height: _sceneHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _piece('emblem',
              left: 120,
              top: 0,
              width: 760,
              opacity: _seg(0.02, 0.1),
              scaleX: emblem,
              scaleY: emblem,
              angle: (1 - emblem) * -2),
          _tile(0, '1', const Offset(60, 90), const Offset(-500, -300), blue),
          _tile(1, '9', const Offset(815, 70), const Offset(500, -300), purple),
          _tile(2, '6', const Offset(30, 620), const Offset(-500, 200), blue),
          _tile(3, '7', const Offset(845, 640), const Offset(500, 200), blue),
          _piece('owl',
              left: 270,
              top: 70,
              width: 460,
              opacity: _seg(0.14, 0.2),
              offset: Offset(0, (1 - owl) * 500 + 8 * _wave(0)),
              angle: 0.025 * _wave(0.25) * _seg(0.36, 0.5)),
          _piece('stars',
              left: 25,
              top: 370,
              width: 190,
              scaleX: stars,
              scaleY: stars,
              angle: 0.12 * _wave(0.1, 4)),
          _piece('stars',
              left: 785,
              top: 390,
              width: 190,
              scaleX: -stars,
              scaleY: stars,
              angle: -0.12 * _wave(0.6, 4)),
          _piece('jua',
              left: 180,
              top: 650,
              width: 640,
              opacity: _seg(0.32, 0.36),
              scaleX: jua,
              scaleY: jua),
          _piece('crown',
              left: 400,
              top: 545,
              width: 200,
              opacity: _seg(0.44, 0.47),
              offset: Offset(0, (crown - 1) * 650),
              angle: (1 - crown) * 0.8),
          _piece('sudoku',
              left: 120,
              top: 900,
              width: 760,
              opacity: _seg(0.50, 0.55),
              offset: Offset(0, (1 - sudoku) * 260)),
          _piece('play',
              left: 150,
              top: 1180,
              width: 700,
              opacity: _seg(0.60, 0.63),
              scaleX: play),
          _piece('challenge',
              left: 220,
              top: 1385,
              width: 560,
              opacity: _seg(0.68, 0.71),
              scaleX: challenge),
        ],
      ),
    );
  }
}

/// Slowly turning sun rays with a soft glow behind the owl.
class _RaysPainter extends CustomPainter {
  _RaysPainter({required this.turn, required this.fade});

  final double turn;
  final double fade;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.34);
    final r = size.height * 0.7;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF4FA8FF).withValues(alpha: 0.55 * fade),
          const Color(0x004FA8FF),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r * 0.6, paint);
    const rays = 16;
    for (var i = 0; i < rays; i++) {
      final a = turn * math.pi / 3 + i * 2 * math.pi / rays;
      final b = a + math.pi / rays;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + r * math.cos(a), c.dy + r * math.sin(a))
          ..lineTo(c.dx + r * math.cos(b), c.dy + r * math.sin(b))
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.turn != turn || old.fade != fade;
}
