import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'music_service.dart';
import 'sudoku_home.dart';

/// Loading screen.
///
/// The owl logo bounces in over the scenery. While the bar fills, the player can
/// solve a one-square warm-up or tap the owl for tips. When loading ends the
/// bar turns into a Play button.
class SudokuSplash extends StatefulWidget {
  const SudokuSplash({super.key});

  @override
  State<SudokuSplash> createState() => _SudokuSplashState();
}

const _navy = Color(0xFF0A2E7A);
const _background = AssetImage('assets/images/launch_background.jpg');
const _logo = AssetImage('assets/images/launch_logo.png');

class _SudokuSplashState extends State<SudokuSplash>
    with TickerProviderStateMixin {
  static const _tips = [
    'Tap me for tips!',
    'Use hints wisely to keep your streak alive!',
    'Tap a number to see where else it appears.',
    'Finish a row, column or box to light it up.',
  ];

  // Loading and entrance.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );
  // Repeats: owl bob and twinkling stars.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  // Owl jump when tapped.
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  // Warm-up: one 3x3 box with a single number missing.
  final List<int> _box = List.generate(9, (i) => i + 1)..shuffle();
  final int _gap = math.Random().nextInt(9);
  late final List<int> _choices = [
    _box[_gap],
    _box[(_gap + 3) % 9],
    _box[(_gap + 5) % 9],
  ]..shuffle();
  int? _picked;
  int _tip = 0;

  bool get _solved => _picked == _box[_gap];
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
      // Reduce motion: show everything at once, without movement.
      _c.value = 1;
    } else {
      _c.forward();
      _idle.repeat();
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
    _idle.dispose();
    _hop.dispose();
    super.dispose();
  }

  void _tapOwl() {
    HapticFeedback.lightImpact();
    setState(() => _tip = (_tip + 1) % _tips.length);
    _hop.forward(from: 0);
  }

  void _pick(int n) {
    if (_solved) return;
    setState(() => _picked = n);
    if (_solved) {
      HapticFeedback.mediumImpact();
      _hop.forward(from: 0);
    } else {
      HapticFeedback.vibrate();
    }
  }

  double _seg(double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((_c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1267D8),
      body: AnimatedBuilder(
        animation: Listenable.merge([_c, _idle, _hop]),
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            const Image(
              image: _background,
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    _bubble(),
                    Expanded(child: Center(child: _owlLogo())),
                    _warmUp(),
                    const SizedBox(height: 12),
                    SizedBox(height: 56, child: _bottom()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble() {
    final text = _solved ? 'Well done! You are ready.' : _tips[_tip];
    return Opacity(
      opacity: _seg(0.25, 0.4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _navy, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _owlLogo() {
    final enter = _seg(0.04, 0.34, Curves.easeOutBack);
    final bob = math.sin(_idle.value * 2 * math.pi) * 4;
    final jump = math.sin(_hop.value * math.pi);

    return Semantics(
      button: true,
      label: 'Jua the owl. Tap for a tip.',
      child: GestureDetector(
        onTap: _tapOwl,
        child: Transform.translate(
          offset: Offset(0, bob - jump * 24),
          child: Transform.scale(
            scale: (0.3 + 0.7 * enter) * (1 + 0.04 * jump),
            child: AspectRatio(
              aspectRatio: 741 / 893,
              child: CustomPaint(
                foregroundPainter: _StarsPainter(
                  time: _idle.value,
                  visible: _seg(0.3, 0.4),
                ),
                child: const Image(image: _logo, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _warmUp() {
    final wrong = _picked != null && !_solved;
    return Opacity(
      opacity: _seg(0.2, 0.35),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _navy.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFD54A), width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 108,
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
                children: [for (var i = 0; i < 9; i++) _cell(i)],
              ),
            ),
            const SizedBox(width: 14),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _solved
                        ? 'Correct!'
                        : wrong
                            ? '$_picked is already there'
                            : 'Which number is missing?',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final n in _choices) _choice(n)],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(int i) {
    final gap = i == _gap;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: !gap
            ? Colors.white
            : _solved
                ? const Color(0xFF66D16F)
                : const Color(0xFFFFD54A),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        gap && !_solved ? '?' : '${_box[i]}',
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          color: _navy,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _choice(int n) {
    return SizedBox.square(
      dimension: 44,
      child: FilledButton(
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: Colors.white,
          foregroundColor: _navy,
        ),
        onPressed: () => _pick(n),
        child: Text(
          '$n',
          textScaler: TextScaler.noScaling,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _bottom() {
    if (_c.isCompleted) {
      return SizedBox.expand(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFFFC21A),
            foregroundColor: _navy,
          ),
          onPressed: _finish,
          icon: const Icon(Icons.play_arrow_rounded, size: 32),
          label: const Text(
            'PLAY',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ),
      );
    }
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: _c.value,
          minHeight: 20,
          color: const Color(0xFFFFC21A),
          backgroundColor: _navy,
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
