import 'dart:async';

import 'package:flutter/material.dart';

/// Full-screen loading page for Jua Sudoku.
///
/// It uses the same blue as the native splash (#2F8BFF), so the hand-over from
/// the system splash to this page has no colour flash. Call
/// [JuaLoadingScreen.precache] once (for example in `main()` after
/// `WidgetsFlutterBinding.ensureInitialized()` or in a first `didChangeDependencies`)
/// so the logo is already decoded and never pops in late.
///
/// Pass [progress] (0.0 to 1.0) when you know real progress. Leave it null and
/// the bar fills smoothly toward 90% until you replace this page.
class JuaLoadingScreen extends StatefulWidget {
  const JuaLoadingScreen({
    super.key,
    this.progress,
    this.message = 'Loading your game...',
    this.tips = _defaultTips,
  });

  /// Real progress from 0.0 to 1.0, or null for an automatic fill.
  final double? progress;

  /// Line shown above the bar.
  final String message;

  /// Tips that rotate every few seconds at the bottom.
  final List<String> tips;

  static const String logoAsset = 'assets/images/jua_sudoku_logo_transparent.png';
  static const String owlAsset = 'assets/images/owl_mascot_transparent.png';

  static const List<String> _defaultTips = <String>[
    'Use hints wisely to keep your streak alive!',
    'Scan a row, a column and a box before you guess.',
    'Start with the numbers that appear most often.',
    'Mistakes add up. Take a moment to think first.',
  ];

  /// Decodes the two pictures ahead of time so they appear on the first frame.
  static Future<void> precache(BuildContext context) async {
    await Future.wait<void>(<Future<void>>[
      precacheImage(const AssetImage(logoAsset), context),
      precacheImage(const AssetImage(owlAsset), context),
    ]);
  }

  @override
  State<JuaLoadingScreen> createState() => _JuaLoadingScreenState();
}

class _JuaLoadingScreenState extends State<JuaLoadingScreen> with SingleTickerProviderStateMixin {
  static const Color _skyTop = Color(0xFF2F8BFF);
  static const Color _skyBottom = Color(0xFF8FD0FF);
  static const Color _ink = Color(0xFF14246B);

  late final AnimationController _auto;
  Timer? _tipTimer;
  int _tip = 0;

  @override
  void initState() {
    super.initState();
    _auto = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
    if (widget.progress == null) {
      _auto.animateTo(0.9, curve: Curves.easeOutCubic);
    }
    _tipTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || widget.tips.length < 2) return;
      setState(() => _tip = (_tip + 1) % widget.tips.length);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(JuaLoadingScreen.precache(context).catchError((Object _) {}));
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _auto.dispose();
    super.dispose();
  }

  double _target() => (widget.progress ?? _auto.value).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final logoWidth = (size.width * 0.80).clamp(220.0, 420.0);
    final owlHeight = (size.height * 0.26).clamp(120.0, 300.0);

    return Scaffold(
      backgroundColor: _skyTop,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[_skyTop, _skyBottom],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: <Widget>[
                const Spacer(flex: 2),
                Image.asset(
                  JuaLoadingScreen.owlAsset,
                  height: owlHeight,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  semanticLabel: 'Jua Sudoku owl',
                ),
                const SizedBox(height: 4),
                Image.asset(
                  JuaLoadingScreen.logoAsset,
                  width: logoWidth,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  semanticLabel: 'Jua Sudoku',
                ),
                const Spacer(flex: 2),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                _bar(),
                const SizedBox(height: 28),
                _tipCard(),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar() {
    return AnimatedBuilder(
      animation: _auto,
      builder: (BuildContext context, Widget? _) {
        final value = _target();
        final percent = (value * 100).round();
        return Semantics(
          label: 'Loading',
          value: '$percent percent',
          child: ExcludeSemantics(
            child: Column(
              children: <Widget>[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: value),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                    builder: (BuildContext context, double v, Widget? _) {
                      return Container(
                        height: 26,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: _ink,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: v.clamp(0.04, 1.0),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: const LinearGradient(
                                  colors: <Color>[Color(0xFFFFD43B), Color(0xFFFFA800)],
                                ),
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$percent%',
                  style: const TextStyle(color: _ink, fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tipCard() {
    final tip = widget.tips.isEmpty ? '' : widget.tips[_tip % widget.tips.length];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              const Icon(Icons.lightbulb_rounded, color: Color(0xFFFFB300), size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    'Tip: $tip',
                    key: ValueKey<String>(tip),
                    style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w700),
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
