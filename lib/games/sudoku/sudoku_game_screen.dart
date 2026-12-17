import 'dart:async';
import 'dart:ui' show FontFeature;
import 'music_service.dart';
import 'package:flutter/material.dart';
import 'sudoku_engine.dart';
import 'ad_service.dart';
import 'app_progress.dart';
import 'rate_prompt.dart';
import 'sudoku_feedback.dart';
import 'sudoku_hints.dart';
import 'sudoku_themes.dart';
import 'theme_selection_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SudokuGameScreen extends StatefulWidget {
  final SudokuDifficulty difficulty;
  /// Set for the daily puzzle: same puzzle every time, no 'New' option.
  final SudokuPuzzle? fixedPuzzle;
  final String? title;
  /// Called once when solved. True if a hint was used.
  final void Function(bool usedHint)? onSolved;

  const SudokuGameScreen({
    super.key,
    required this.difficulty,
    this.fixedPuzzle,
    this.title,
    this.onSolved,
  });

  @override
  State<SudokuGameScreen> createState() => _SudokuGameScreenState();
}

class _SudokuGameScreenState extends State<SudokuGameScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int _maxMistakes = 3;
  bool _unlimited = false;
  bool _recorded = false;
  bool _notesEnabled = true;
  bool _notesMode = false;
  final Map<(int, int), Set<int>> _notes = {};
  static const int maxHints = 3;
  static const double _bigSize = 96;
  static const TextStyle _flightStyle = TextStyle(
    fontSize: _bigSize,
    fontWeight: FontWeight.w900,
    color: Colors.white,
    shadows: [
      Shadow(color: Color(0xFF42A5F5), blurRadius: 24),
      Shadow(color: Color(0xFF0D47A1), offset: Offset(3, 4), blurRadius: 2),
    ],
  );

  SudokuThemeData _theme = SudokuThemes.all.first;
  final _engine = SudokuEngine();
  final _feedback = SudokuFeedback();
  late SudokuPuzzle _puzzle;
  late List<List<int>> _grid;
  int? _selRow;
  int? _selCol;
  int _mistakes = 0;
  int _hintsLeft = maxHints;
  int? _coins; // null until loaded
  final Set<(int, int)> _hinted = {};
  final Set<(int, int)> _sweep = {};
  bool _won = false;
  bool _lost = false;
  final List<List<List<int>>> _history = [];

  // ---- timer ----
  final Stopwatch _clock = Stopwatch();
  final ValueNotifier<int> _seconds = ValueNotifier<int>(0);
  Timer? _ticker;
  int _finalSeconds = 0;

  void _startClock() {
    _ticker?.cancel();
    if (_won || _lost) return;
    _clock.start();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _seconds.value = _clock.elapsed.inSeconds;
    });
  }

  void _pauseClock() {
    _clock.stop();
    _ticker?.cancel();
    _seconds.value = _clock.elapsed.inSeconds;
  }

  void _resetClock() {
    _ticker?.cancel();
    _clock
      ..stop()
      ..reset();
    _seconds.value = 0;
    _finalSeconds = 0;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startClock();
    } else {
      _pauseClock();
    }
  }


  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final AnimationController _celebration = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  String _celebrationText = '';
  bool _showCelebration = false;
  bool _flying = false;
  int _flR = 0;
  int _flC = 0;
  int _flV = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTheme();
    unawaited(_loadCoins());
    _flight.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _flying = false);
      }
    });
    _celebration.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _showCelebration = false);
      }
    });
    _newGame();
    _startClock();
    _loadSettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _seconds.dispose();
    _flight.dispose();
    _celebration.dispose();
    _feedback.dispose();
    super.dispose();
  }


  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('sudoku_theme_id') ?? 'classic';
    if (mounted) setState(() => _theme = SudokuThemes.byId(id));
  }

  Future<void> _chooseTheme() async {
    final chosen = await Navigator.push<SudokuThemeData>(context, MaterialPageRoute(builder: (_) => ThemeSelectionScreen(selected: _theme)));
    if (chosen == null || !mounted) return;
    setState(() => _theme = chosen);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sudoku_theme_id', chosen.id);
  }

  bool get _isDaily => widget.fixedPuzzle != null;

  String get _title {
    if (widget.title != null) return widget.title!;
    final name = widget.difficulty.name;
    return '${name[0].toUpperCase()}${name.substring(1)}';
  }

  void _newGame({bool samePuzzle = false}) {
    if (!samePuzzle) {
      _puzzle = widget.fixedPuzzle ?? _engine.generate(widget.difficulty);
    }
    _grid = [for (final r in _puzzle.puzzle) List<int>.from(r)];
    _selRow = null;
    _selCol = null;
    _mistakes = 0;
    _hintsLeft = maxHints;
    unawaited(_loadCoins());
    _hinted.clear();
    _sweep.clear();
    _won = false;
    _lost = false;
    _history.clear();
    _flying = false;
    _showCelebration = false;
    _celebrationText = '';
    _flight.reset();
    _celebration.reset();
    _recorded = false;
    _notes.clear();
    _notesMode = false;
    _resetClock();
    if (mounted) _startClock();
  }

  // ---- counting ----

  /// Index n (1 to 9) holds how many of that number are still to place.
  /// Only correct placements count, so a wrong entry doesn't use up a number.
  List<int> _remainingCounts() {
    final remaining = List<int>.filled(10, 9);
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        final v = _grid[r][c];
        if (v != 0 && v == _puzzle.solution[r][c]) remaining[v]--;
      }
    }
    return remaining;
  }

  // ---- unit helpers (row, column, box) ----

  List<List<(int, int)>> _unitsContaining(int r, int c) {
    final br = (r ~/ 3) * 3;
    final bc = (c ~/ 3) * 3;
    return [
      [for (var i = 0; i < 9; i++) (r, i)],
      [for (var i = 0; i < 9; i++) (i, c)],
      [
        for (var rr = br; rr < br + 3; rr++)
          for (var cc = bc; cc < bc + 3; cc++) (rr, cc),
      ],
    ];
  }

  bool _unitDone(List<(int, int)> cells) => cells.every(
        (p) => _grid[p.$1][p.$2] == _puzzle.solution[p.$1][p.$2],
      );

  void _sweepUnit(List<(int, int)> cells) {
    for (var i = 0; i < cells.length; i++) {
      final p = cells[i];
      Future.delayed(Duration(milliseconds: i * 35), () {
        if (!mounted) return;
        setState(() => _sweep.add(p));
        Future.delayed(const Duration(milliseconds: 650), () {
          if (mounted) setState(() => _sweep.remove(p));
        });
      });
    }
  }

  void _celebrateUnit(List<List<(int, int)>> completedUnits) {
    final allCells = <(int, int)>{};
    for (final unit in completedUnits) {
      allCells.addAll(unit);
    }
    _sweepUnit(allCells.toList());
    final labels = <String>[];
    for (final unit in completedUnits) {
      final first = unit.first;
      if (unit.every((p) => p.$1 == first.$1)) {
        labels.add('Row complete!');
      } else if (unit.every((p) => p.$2 == first.$2)) {
        labels.add('Column complete!');
      } else {
        labels.add('Box complete!');
      }
    }
    setState(() {
      _celebrationText = labels.toSet().join('  •  ');
      _showCelebration = true;
    });
    _celebration.forward(from: 0);
    _feedback.unitComplete();
  }

  void _celebrateWin() {
    setState(() {
      _celebrationText = 'Puzzle solved!';
      _showCelebration = true;
    });
    _celebration.forward(from: 0);
  }

  // ---- actions ----

  void _enter(int value) {
    if (_selRow == null || _won || _lost || _flying) return;
    final r = _selRow!;
    final c = _selCol!;
    if (_puzzle.puzzle[r][c] != 0) return; // pre-filled cells can't change
    if (_hinted.contains((r, c))) return; // hinted cells are permanent

    // Notes mode: pencil numbers into an empty square instead of placing them.
    if (_notesMode) {
      if (value != 0 && _grid[r][c] == 0) {
        setState(() {
          final set = _notes.putIfAbsent((r, c), () => <int>{});
          if (!set.remove(value)) set.add(value);
          if (set.isEmpty) _notes.remove((r, c));
        });
      } else if (value == 0) {
        setState(() => _notes.remove((r, c)));
      }
      return;
    }
    if (value != 0 && _grid[r][c] == value) return; // same number again: not a new move, no extra mistake
    if (value != 0 && _remainingCounts()[value] <= 0) return; // used up

    final units = _unitsContaining(r, c);
    final wasDone = [for (final u in units) _unitDone(u)];
    final wrongEntry = value != 0 && value != _puzzle.solution[r][c];

    setState(() {
      _history.add([for (final row in _grid) List<int>.from(row)]);
      _grid[r][c] = value;
      _notes.remove((r, c));
      if (wrongEntry) {
        _mistakes++;
        if (_mistakes >= _maxMistakes) _lost = true;
      }
      if (_engine.isComplete(_grid, _puzzle.solution)) _won = true;
    });
    if (_won || _lost) {
      _pauseClock();
      _finalSeconds = _clock.elapsed.inSeconds;
    }

    if (value != 0) {
      if (wrongEntry) {
        _feedback.mistake();
      } else if (_won) {
        _feedback.correct();
        _feedback.win();
        _celebrateWin();
      } else {
        _feedback.correct();
        final completed = <List<(int, int)>>[];
        for (var i = 0; i < units.length; i++) {
          if (!wasDone[i] && _unitDone(units[i])) completed.add(units[i]);
        }
        if (completed.isNotEmpty) _celebrateUnit(completed);
      }
    }

    _showEndIfNeeded();
  }

  Future<void> _buyHint() async {
    if (_won || _lost || _flying) return;
    final p = await AppProgress.load();
    if (!mounted) return;
    if (mounted) setState(() => _coins = p.coins);
    if (p.coins < hintPrice) {
      await _offerAdHint(p.coins);
      return;
    }
    final ok = await _confirm(
      title: 'Buy a hint?',
      message: 'Spend $hintPrice coins for one more hint. You have ${p.coins} coins.',
      yes: 'Buy ($hintPrice)',
      no: 'Not now',
    );
    if (!ok || !mounted) return;
    _startClock();
    if (!await p.spendCoins(hintPrice, 'Bought a hint')) return;
    setState(() => _hintsLeft = 1);
    unawaited(_loadCoins());
    _hint();
  }

  Future<void> _loadCoins() async {
    final p = await AppProgress.load();
    if (mounted) setState(() => _coins = p.coins);
  }

  /// Not enough coins: offer a free hint for watching a short video.
  Future<void> _offerAdHint(int coins) async {
    final watch = await _confirm(
      title: 'Not enough coins',
      message: 'A hint costs $hintPrice coins and you have $coins. '
          'Watch a short video to get a free hint, or win puzzles to earn more coins.',
      yes: 'Watch video',
      no: 'Not now',
    );
    if (!watch || !mounted) return;
    if (!await rewardedAds.isReady()) {
      _startClock();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No video is available right now. Try again in a moment.'),
      ));
      return;
    }
    final earned = await rewardedAds.show();
    if (!mounted) return;
    _startClock();
    if (!earned) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Watch the whole video to get the hint.'),
      ));
      return;
    }
    setState(() => _hintsLeft = 1);
    _hint();
  }

  void _hint() {
    if (_hintsLeft == 0 || _won || _lost || _flying) return;
    final hint = SudokuHintFinder(_engine).find(_grid, _puzzle.solution);
    if (hint == null) return;

    setState(() {
      _hintsLeft--;
      _grid[hint.row][hint.col] = hint.value;
      _hinted.add((hint.row, hint.col));
      _notes.remove((hint.row, hint.col));
      _history.clear(); // a hint can't be undone, and undo can't pass it
      _selRow = hint.row;
      _selCol = hint.col;
      _flying = true;
      _flR = hint.row;
      _flC = hint.col;
      _flV = hint.value;
      if (_engine.isComplete(_grid, _puzzle.solution)) _won = true;
    });

    _flight.forward(from: 0);
    if (_won) {
      _feedback.win();
      _celebrateWin();
    } else {
      _feedback.hint();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hint.explanation),
        duration: const Duration(seconds: 6),
      ),
    );
    _showEndIfNeeded();
  }

  void _undo() {
    if (_history.isEmpty || _won || _lost || _flying) return;
    setState(() => _grid = _history.removeLast());
  }

  /// True once the player has put something on the board and the game is not over.
  bool get _inProgress =>
      !_won && !_lost && (_history.isNotEmpty || _notes.isNotEmpty);

  Future<bool> _confirm({
    required String title,
    required String message,
    required String yes,
    String no = 'Keep playing',
  }) async {
    _pauseClock();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    if (mounted && !(ok ?? false)) _startClock();
    return ok ?? false;
  }

  Future<void> _askRestart() async {
    if (_flying) return;
    if (!_inProgress) {
      setState(() => _newGame(samePuzzle: true));
      return;
    }
    if (await _confirm(
      title: 'Restart this puzzle?',
      message: 'All your numbers and notes on this board will be cleared.',
      yes: 'Restart',
    )) {
      if (mounted) setState(() => _newGame(samePuzzle: true));
    }
  }

  Future<void> _askNewGame() async {
    if (_flying) return;
    if (!_inProgress ||
        await _confirm(
          title: 'Start a new puzzle?',
          message: 'Your current progress will be lost.',
          yes: 'New puzzle',
        )) {
      if (mounted) setState(_newGame);
    }
  }

  Future<void> _askExit() async {
    if (await _confirm(
      title: 'Leave this game?',
      message: 'Your progress on this puzzle will be lost.',
      yes: 'Leave',
      no: 'Stay',
    )) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _showEndIfNeeded() {
    if (_lost) {
      _record(won: false);
      _showEndDialog(
        title: 'Out of mistakes',
        message: 'You made $_maxMistakes mistakes. Try another puzzle?',
      );
    } else if (_won) {
      // Let the board's win animation finish before opening the result dialog.
      Future.delayed(const Duration(milliseconds: 1050), () async {
        if (!mounted || !_won) return;
        final before = (await AppProgress.load()).bestSeconds(widget.difficulty);
        await _record(won: true);
        if (!mounted) return;
        widget.onSolved?.call(_hinted.isNotEmpty);
        final noHints = _hinted.isEmpty;
        final newBest = noHints && _finalSeconds > 0 && (before == null || _finalSeconds < before);
        final time = formatPlayTime(_finalSeconds);
        final reward = AppProgress.coinsFor(
          difficulty: widget.difficulty,
          hints: _hinted.length,
          isDaily: _isDaily,
          unlimited: _unlimited,
        );
        // Beating your own record pays double. (A first-ever win has no record
        // to beat, so it pays the normal amount.)
        final brokeRecord = newBest && before != null && reward > 0;
        if (brokeRecord) {
          final p = await AppProgress.load();
          await p.addBonus(reward, 'New best time bonus (x2)');
        }
        if (!mounted) return;
        _showEndDialog(
          reward: brokeRecord ? reward * 2 : reward,
          recordBonus: brokeRecord,
          title: newBest ? 'New best time!' : 'Solved!',
          message: 'Time: $time\n'
              '${newBest ? 'Your fastest ${widget.difficulty.name} win without hints.\n' : (noHints && before != null ? 'Best: ${formatPlayTime(before)}\n' : '')}'
              'Mistakes: $_mistakes',
        );
      });
    }
  }

  Future<void> _loadSettings() async {
    final s = await AppSettings.load();
    if (!mounted) return;
    setState(() {
      _unlimited = s.mistakeLimit == 0;
      _maxMistakes = _unlimited ? 1 << 30 : s.mistakeLimit;
      _notesEnabled = s.notesEnabled;
    });
    _feedback.soundOn = s.sound;
    _feedback.vibrationOn = s.vibration;
  }

  /// Saves the finished game and shows any achievement it unlocked.
  Future<void> _record({required bool won}) async {
    if (_recorded) return;
    _recorded = true;
    final progress = await AppProgress.load();
    final unlocked = await progress.recordResult(
      difficulty: widget.difficulty,
      won: won,
      hints: _hinted.length,
      mistakes: _mistakes,
      isDaily: _isDaily,
      seconds: _finalSeconds,
      unlimited: _unlimited,
    );
    if (!mounted || unlocked.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Achievement unlocked: ${unlocked.map((a) => a.title).join(', ')}'),
      duration: const Duration(seconds: 4),
    ));
  }

  /// Shows the pencilled numbers for an empty square as a 3x3 mini grid.
  Widget _noteGrid(Set<int> notes) => Padding(
        padding: const EdgeInsets.all(1),
        child: GridView.count(
          crossAxisCount: 3,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var n = 1; n <= 9; n++)
              Center(
                child: Text(
                  notes.contains(n) ? '$n' : '',
                  style: const TextStyle(fontSize: 9, color: Colors.black54, height: 1),
                ),
              ),
          ],
        ),
      );

  void _showEndDialog({
    required String title,
    required String message,
    int reward = 0,
    bool recordBonus = false,
  }) {
    var tripled = false;
    var watching = false;
    String? adNote;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (reward > 0) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFB300)),
                  const SizedBox(width: 6),
                  Text(
                    tripled
                        ? '+${reward * 3} coins (x3)'
                        : recordBonus
                            ? '+$reward coins (record x2)'
                            : '+$reward coins',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (_unlimited)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Unlimited mode pays half coins. Pick 3 or 5 mistakes in Settings for full rewards.',
                      style: TextStyle(fontSize: 12)),
                ),
              if (!tripled) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
                    onPressed: watching
                        ? null
                        : () async {
                            setDialog(() {
                              watching = true;
                              adNote = null;
                            });
                            if (!await rewardedAds.isReady()) {
                              setDialog(() {
                                watching = false;
                                adNote = 'No video is available right now. Try again in a moment.';
                              });
                              return;
                            }
                            final earned = await rewardedAds.show();
                            if (earned) {
                              final p = await AppProgress.load();
                              await p.addBonus(reward * 2, 'Watched an ad (x3 reward)');
                              tripled = true;
                            } else {
                              adNote = 'Watch the whole video to get the bonus.';
                            }
                            setDialog(() => watching = false);
                          },
                    icon: const Text('🎬', style: TextStyle(fontSize: 18)),
                    label: Text('Watch x3 (+${reward * 2} more)'),
                  ),
                ),
                if (adNote != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(adNote!, style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final solved = _won;
              final asked = solved && await maybeAskForRating(context);
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              Navigator.pop(context);
              if (solved && !asked) unawaited(showAdAfterPuzzle());
            },
            child: const Text('Menu'),
          ),
          if (!_isDaily)
            FilledButton(
              onPressed: () async {
                final solved = _won;
                final asked = solved && await maybeAskForRating(context);
                if (!mounted || !ctx.mounted) return;
                Navigator.pop(ctx);
                if (solved && !asked) await showAdAfterPuzzle();
                if (mounted) setState(_newGame);
              },
              child: const Text('New game'),
            ),
          if (_isDaily && _lost)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(_newGame);
              },
              child: const Text('Try again'),
            ),
        ],
      )),
    );
  }

  // ---- widgets ----

  Widget _hintOverlay(double side) {
    final cell = side / 9;
    final target = Offset((_flC + 0.5) * cell, (_flR + 0.5) * cell);
    final center = Offset(side / 2, side / 2);

    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _flight,
        builder: (context, _) {
          final t = _flight.value;
          final entry = Curves.easeOutBack.transform((t / 0.35).clamp(0.0, 1.0));
          final fly =
              Curves.easeInOutCubic.transform(((t - 0.45) / 0.55).clamp(0.0, 1.0));
          final pos = Offset.lerp(center, target, fly)!;
          final scale = entry + (0.25 - entry) * fly;
          final dim = entry.clamp(0.0, 1.0) * (1 - fly) * 0.35;

          return Stack(
            children: [
              IgnorePointer(
                child: Container(color: Color.fromRGBO(0, 0, 0, dim)),
              ),
              Positioned(
                left: pos.dx - _bigSize / 2,
                top: pos.dy - _bigSize / 2,
                width: _bigSize,
                height: _bigSize,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: entry.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: scale,
                      child: Center(child: Text('$_flV', style: _flightStyle)),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _celebrationOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _celebration,
          builder: (context, _) {
            final t = _celebration.value;
            final opacity = 1 - ((t - 0.72) / 0.28).clamp(0.0, 1.0);
            final scale = 0.75 + (0.25 * Curves.easeOutBack.transform(
              (t / 0.28).clamp(0.0, 1.0),
            ));
            return Align(
              alignment: Alignment.topCenter,
              child: Opacity(
                opacity: opacity,
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1976D2), Color(0xFF673AB7)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x663F51B5),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Text(
                      _celebrationText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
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

  Widget _cell(int r, int c) {
    final scheme = Theme.of(context).colorScheme;
    final given = _puzzle.puzzle[r][c] != 0;
    final hinted = _hinted.contains((r, c));
    final value = _grid[r][c];
    final selected = r == _selRow && c == _selCol;
    final wrong = value != 0 && value != _puzzle.solution[r][c];
    final conflict = value != 0 && _engine.conflicts(_grid, r, c, value);
    final selectedValue =
        _selRow == null ? 0 : _grid[_selRow!][_selCol!];
    final sameAsSelected =
        selectedValue != 0 && value == selectedValue && !selected;

    // Priority: selected > sweep > hinted > same number > wrong/conflict.
    Color bg = _theme.board;
    if (selected) {
      bg = _theme.selected;
    } else if (_sweep.contains((r, c))) {
      bg = _theme.selected;
    } else if (hinted) {
      bg = const Color(0xFFC8E6C9);
    } else if (sameAsSelected) {
      bg = _theme.highlight;
    } else if (wrong || conflict) {
      bg = scheme.errorContainer;
    }

    Color textColor = _theme.playerNumber;
    if (given) {
      textColor = _theme.givenNumber;
    } else if (hinted) {
      textColor = const Color(0xFF1B5E20);
    }

    final flyingHere = _flying && r == _flR && c == _flC;
    final text = (value == 0 || flyingHere) ? '' : '$value';

    return GestureDetector(
      onTap: () {
        _feedback.tap();
        setState(() {
          _selRow = r;
          _selCol = c;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: bg,
          border: Border(
            right: BorderSide(
              width: (c == 2 || c == 5) ? 2 : 0.5,
              color: _theme.grid,
            ),
            bottom: BorderSide(
              width: (r == 2 || r == 5) ? 2 : 0.5,
              color: _theme.grid,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: (value == 0 && (_notes[(r, c)] ?? const <int>{}).isNotEmpty)
            ? _noteGrid(_notes[(r, c)]!)
            : Text(
          text,
          style: TextStyle(
            fontSize: 24,
            fontWeight: (given || hinted) ? FontWeight.bold : FontWeight.normal,
            color: textColor,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _won
        ? 'Solved!'
        : _lost
            ? 'Out of mistakes'
            : (_unlimited ? 'Mistakes $_mistakes' : 'Mistakes $_mistakes/$_maxMistakes');
    final canHint = _hintsLeft > 0 && !_won && !_lost && !_flying;
    // Out of free hints and too poor to buy one: the button becomes "watch".
    final needsAd = _hintsLeft == 0 && _coins != null && _coins! < hintPrice;
    final remaining = _remainingCounts();
    final canType = !_won && !_lost && !_flying;

    return PopScope(
      canPop: !_inProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askExit();
      },
      child: Scaffold(
      backgroundColor: _theme.background,
      appBar: AppBar(
        backgroundColor: _theme.header,
        foregroundColor: _theme.headerText,
        title: Text(_title),
        actions: [
          IconButton(tooltip: 'Themes', icon: const Icon(Icons.palette_outlined), onPressed: _chooseTheme),
          ValueListenableBuilder<bool>(
            valueListenable: MusicService.instance.enabled,
            builder: (context, on, _) => IconButton(
              tooltip: 'Background music',
              icon: Icon(on ? Icons.volume_up : Icons.volume_off),
              onPressed: () => MusicService.instance.setEnabled(!on),
            ),
          ),
          IconButton(
            tooltip: 'Vibration',
            icon: Icon(
              Icons.vibration,
              color: _feedback.vibrationOn ? null : Colors.grey,
            ),
            onPressed: () =>
                setState(() => _feedback.vibrationOn = !_feedback.vibrationOn),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Gradient base, used if the scene image is missing.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_theme.bgTop, _theme.bgBottom],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          // Scenic background for this theme (assets/images/bg_<id>.jpg).
          Image.asset(
            'assets/images/bg_${_theme.id}.jpg',
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          // Soft tint so the board and numbers stay readable.
          ColoredBox(color: _theme.background.withValues(alpha: 0.2)),
          SafeArea(
        child: Column(
          children: [
            // The info strip has its own solid background, so the text stays
            // readable on every scenic theme background.
            Container(
              margin: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _theme.header,
                borderRadius: BorderRadius.circular(14),
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: _theme.headerText),
                child: IconTheme(
                  data: IconThemeData(color: _theme.headerText),
                  child: Row(
                    children: [
                      // Never cut off: shrinks slightly on narrow phones instead.
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(status, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              const SizedBox(width: 12),
                              const Icon(Icons.timer_outlined, size: 18),
                              const SizedBox(width: 3),
                              ValueListenableBuilder<int>(
                                valueListenable: _seconds,
                                builder: (_, v, _) => Text(
                                  formatPlayTime(v),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _theme.header,
                          disabledBackgroundColor: Colors.white54,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: canHint
                            ? _hint
                            : (_hintsLeft == 0 && !_won && !_lost && !_flying ? _buyHint : null),
                        icon: Icon(needsAd ? Icons.play_circle_fill_rounded : Icons.lightbulb_outline, size: 18),
                        label: Text(_hintsLeft > 0
                            ? 'Hint ($_hintsLeft)'
                            : needsAd
                                ? '🎬 Watch'
                                : 'Hint · $hintPrice'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: _theme.board,
                  border: Border.all(color: _theme.strongGrid, width: 2),
                  boxShadow: [BoxShadow(color: _theme.accent.withValues(alpha: 0.35), blurRadius: 18, spreadRadius: 1)],
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final side = box.maxWidth;
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: Column(
                            children: [
                              for (var r = 0; r < 9; r++)
                                Expanded(
                                  child: Row(
                                    children: [
                                      for (var c = 0; c < 9; c++)
                                        Expanded(child: _cell(r, c)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (_flying) _hintOverlay(side),
                        if (_showCelebration) _celebrationOverlay(),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var n = 1; n <= 9; n++)
                  SizedBox(
                    width: 44,
                    height: 52,
                    child: _GlossyKey(
                      theme: _theme,
                      onPressed: (canType && remaining[n] > 0)
                          ? () => _enter(n)
                          : null,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$n',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${remaining[n]} left',
                            style: const TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _ActionBtn(theme: _theme, icon: Icons.backspace_outlined, label: 'Erase', onPressed: () => _enter(0)),
                _ActionBtn(theme: _theme, icon: Icons.undo, label: 'Undo', onPressed: _undo),
                if (_notesEnabled)
                  _ActionBtn(
                    theme: _theme,
                    icon: Icons.edit_rounded,
                    label: _notesMode ? 'Notes on' : 'Notes',
                    active: _notesMode,
                    onPressed: () => setState(() => _notesMode = !_notesMode),
                  ),
                _ActionBtn(theme: _theme, icon: Icons.restart_alt, label: 'Restart', onPressed: _askRestart),
                if (!_isDaily)
                  _ActionBtn(theme: _theme, icon: Icons.refresh, label: 'New', onPressed: _askNewGame),
              ],
            ),
          ],
        ),
      ),
        ],
      ),
    ),
    );
  }
}

/// A number key with a glossy gradient, soft shadow and press effect.
class _GlossyKey extends StatelessWidget {
  final SudokuThemeData theme;
  final VoidCallback? onPressed;
  final Widget child;

  const _GlossyKey({required this.theme, required this.onPressed, required this.child});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final top = Color.lerp(theme.keypad, Colors.white, 0.45)!;
    final bottom = Color.lerp(theme.keypad, theme.accent, 0.12)!;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            colors: [top, bottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          border: Border.all(color: theme.accent.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: theme.accent.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onPressed,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: theme.playerNumber),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}


/// Compact action button: icon over label, shares the row width equally so five
/// buttons fit on a narrow phone without overflowing.
class _ActionBtn extends StatelessWidget {
  final SudokuThemeData theme;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool active;

  const _ActionBtn({
    required this.theme,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: active ? theme.accent : theme.keypad,
            foregroundColor: active ? Colors.white : theme.buttonText,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.accent.withValues(alpha: 0.8)),
            ),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: const TextStyle(fontSize: 12), maxLines: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
