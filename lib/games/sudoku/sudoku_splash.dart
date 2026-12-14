import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'music_service.dart';
import 'sudoku_home.dart';

/// Launch animation.
///
/// The name plate springs up, the owl rises from behind it, the ribbon unfurls,
/// a shine sweeps across and the logo zooms into the home screen. Tap to skip.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

const _background = AssetImage('assets/images/launch_background.jpg');
const _owl = AssetImage('assets/images/launch_owl.png');
const _title = AssetImage('assets/images/launch_title.png');
const _ribbon = AssetImage('assets/images/launch_ribbon.png');

// Size of each logo layer. All three stack exactly on top of each other.
const _logoWidth = 741.0;
const _logoHeight = 893.0;

class _SudokuSplashState extends State<SudokuSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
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
    for (final image in [_background, _owl, _title, _ribbon]) {
      precacheImage(image, context);
    }
    if (MediaQuery.of(context).disableAnimations) {
      // Reduce motion: show the finished logo briefly, without movement.
      _c.value = 0.85;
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
      backgroundColor: const Color(0xFF1267D8),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final exit = _seg(0.9, 1, Curves.easeInCubic);
            return Stack(
              fit: StackFit.expand,
              children: [
                Transform.scale(
                  scale: 1 + 0.08 * _c.value,
                  child: const Image(
                    image: _background,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
                SafeArea(
                  child: Align(
                    alignment: const Alignment(0, -0.35),
                    child: FractionallySizedBox(
                      widthFactor: 0.92,
                      heightFactor: 0.75,
                      child: Opacity(
                        opacity: 1 - exit,
                        child: Transform.scale(
                          scale: 1 + 0.7 * exit,
                          child: FittedBox(child: _logo()),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _logo() {
    final plate = _seg(0.04, 0.26, Curves.easeOutBack);
    // No overshoot here: the owl must not lift off the plate that hides it.
    final rise = _seg(0.24, 0.46, Curves.easeOutCubic);
    final ribbon = _seg(0.46, 0.62, Curves.easeOutBack);
    final shine = _seg(0.64, 0.84, Curves.easeInOut);

    final layers = SizedBox(
      width: _logoWidth,
      height: _logoHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: _seg(0.24, 0.28),
            child: Transform.translate(
              offset: Offset(0, (1 - rise) * 320),
              // Hidden below the plate while it rises.
              child: ClipRect(
                clipper: _AboveLine(540 - (1 - rise) * 320),
                child: const Image(image: _owl),
              ),
            ),
          ),
          Transform.scale(
            scale: plate,
            alignment: const Alignment(0, 0.35),
            child: const Image(image: _title),
          ),
          Opacity(
            opacity: _seg(0.46, 0.5),
            child: Transform.scale(
              scaleX: 0.2 + 0.8 * ribbon,
              alignment: const Alignment(0, 0.82),
              child: const Image(image: _ribbon),
            ),
          ),
        ],
      ),
    );

    return SizedBox(
      width: _logoWidth,
      height: _logoHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RaysPainter(spin: _c.value, fade: _seg(0.1, 0.4)),
            ),
          ),
          // A band of light that sweeps across the logo only.
          ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final x = -0.3 + 1.6 * shine;
              return LinearGradient(
                begin: const Alignment(-1, -0.4),
                end: const Alignment(1, 0.4),
                colors: const [
                  Color(0x00FFFFFF),
                  Color(0xB3FFFFFF),
                  Color(0x00FFFFFF),
                ],
                stops: [
                  (x - 0.12).clamp(0.0, 1.0),
                  x.clamp(0.0, 1.0),
                  (x + 0.12).clamp(0.0, 1.0),
                ],
              ).createShader(bounds);
            },
            child: layers,
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _StarsPainter(time: _c.value, visible: _seg(0.5, 0.6)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps only the part of a layer above [y].
class _AboveLine extends CustomClipper<Rect> {
  _AboveLine(this.y);

  final double y;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -size.height, size.width, y);

  @override
  bool shouldReclip(_AboveLine old) => old.y != y;
}

class _RaysPainter extends CustomPainter {
  _RaysPainter({required this.spin, required this.fade});

  final double spin;
  final double fade;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.45);
    final r = size.width * 0.75;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFF3B0).withValues(alpha: 0.75 * fade),
          const Color(0x00FFF3B0),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    const rays = 14;
    for (var i = 0; i < rays; i++) {
      final a = spin * math.pi / 3 + i * 2 * math.pi / rays;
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
  bool shouldRepaint(_RaysPainter old) => old.spin != spin || old.fade != fade;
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
      final r = size.width * 0.05 * k * visible;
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
