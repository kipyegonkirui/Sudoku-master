import 'dart:math';

import 'package:flutter/material.dart';

/// The JUA Sudoku logo, built from its separate pieces. Each piece enters in
/// turn, then the stars twinkle and the grid halo turns slowly behind it.
class JuaLogoAnimation extends StatefulWidget {
  const JuaLogoAnimation({super.key});

  @override
  State<JuaLogoAnimation> createState() => _JuaLogoAnimationState();
}

class _JuaLogoAnimationState extends State<JuaLogoAnimation> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..forward();

  late final AnimationController _twinkle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void dispose() {
    _intro.dispose();
    _twinkle.dispose();
    _spin.dispose();
    super.dispose();
  }

  /// Progress of one piece's entrance, from 0 (hidden) to 1 (in place).
  double _p(double begin, double end, Curve curve) =>
      Interval(begin, end, curve: curve).transform(_intro.value);

  Widget _img(String file, double width) =>
      Image.asset('assets/images/$file', width: width, fit: BoxFit.contain);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return AnimatedBuilder(
          animation: Listenable.merge([_intro, _twinkle, _spin]),
          builder: (context, _) {
            final crown = _p(0.0, 0.35, Curves.bounceOut);
            final jua = _p(0.15, 0.5, Curves.easeOutBack);
            final sudoku = _p(0.35, 0.7, Curves.easeOutCubic);
            final ribbon = _p(0.55, 0.85, Curves.easeOutCubic);
            final challenge = _p(0.75, 1.0, Curves.easeOutCubic);
            final stars = _p(0.5, 0.8, Curves.easeOutBack).clamp(0.0, 1.0);
            final glow = 0.6 + 0.4 * _twinkle.value;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Grid halo behind the logo, turning slowly.
                Opacity(
                  opacity: 0.22,
                  child: Transform.rotate(
                    angle: _spin.value * 2 * pi,
                    child: _img('blue_grid_emblem.png', w * 0.9),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.translate(
                      offset: Offset(0, -w * 0.25 * (1 - crown)),
                      child: Opacity(opacity: crown.clamp(0.0, 1.0), child: _img('crown.png', w * 0.34)),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Opacity(opacity: stars * glow, child: _img('gold_stars.png', w * 0.14)),
                        SizedBox(width: w * 0.02),
                        Transform.scale(
                          scale: jua.clamp(0.0, 1.2),
                          child: Opacity(opacity: jua.clamp(0.0, 1.0), child: _img('jua_wordmark.png', w * 0.6)),
                        ),
                        SizedBox(width: w * 0.02),
                        Opacity(opacity: stars * glow, child: _img('gold_stars.png', w * 0.14)),
                      ],
                    ),
                    Transform.translate(
                      offset: Offset(w * 0.4 * (1 - sudoku), 0),
                      child: Opacity(opacity: sudoku.clamp(0.0, 1.0), child: _img('sudoku_wordmark.png', w * 0.74)),
                    ),
                    Transform.scale(
                      scaleX: 0.1 + 0.9 * ribbon,
                      child: Opacity(opacity: ribbon.clamp(0.0, 1.0), child: _img('play_think_win_ribbon.png', w * 0.75)),
                    ),
                    Transform.translate(
                      offset: Offset(0, w * 0.06 * (1 - challenge)),
                      child: Opacity(
                        opacity: challenge.clamp(0.0, 1.0),
                        child: _img('challenge_your_mind_ribbon.png', w * 0.58),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
