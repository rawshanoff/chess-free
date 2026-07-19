import 'dart:async';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_model.dart';
import '../services/puzzle_service.dart';
import '../widgets/chess_board.dart';

const _kBestScore = 'puzzle_rush_best';
const _rushSeconds = 120; // 2 minutes
const _maxLives = 3;

class PuzzleRushScreen extends StatefulWidget {
  const PuzzleRushScreen({super.key});

  @override
  State<PuzzleRushScreen> createState() => _PuzzleRushScreenState();
}

class _PuzzleRushScreenState extends State<PuzzleRushScreen> {
  // Game state
  bool _started = false;
  bool _gameOver = false;
  int _lives = _maxLives;
  int _score = 0;
  int _timeLeft = _rushSeconds;
  Timer? _timer;
  int _bestScore = 0;

  // Current puzzle state
  late List<Puzzle> _puzzles;
  int _puzzleIdx = 0;
  int _solutionStep = 0;
  late ch.Chess _game;
  String? _selectedSquare;
  List<String> _legalTargets = [];
  String? _lastFrom;
  String? _lastTo;
  bool _showingCorrect = false; // brief flash after wrong move

  @override
  void initState() {
    super.initState();
    _puzzles = List.from(PuzzleService.puzzles)..shuffle();
    _loadBest();
    _loadPuzzle(_puzzleIdx);
  }

  Future<void> _loadBest() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _bestScore = prefs.getInt(_kBestScore) ?? 0);
  }

  Future<void> _saveBest() async {
    final prefs = await SharedPreferences.getInstance();
    if (_score > _bestScore) {
      await prefs.setInt(_kBestScore, _score);
      setState(() => _bestScore = _score);
    }
  }

  void _loadPuzzle(int idx) {
    if (idx >= _puzzles.length) idx = 0;
    _puzzleIdx = idx;
    _solutionStep = 0;
    _game = ch.Chess.fromFEN(_puzzles[_puzzleIdx].fen);
    _selectedSquare = null;
    _legalTargets = [];
    _lastFrom = null;
    _lastTo = null;
    _showingCorrect = false;
  }

  void _startGame() {
    setState(() {
      _started = true;
      _lives = _maxLives;
      _score = 0;
      _timeLeft = _rushSeconds;
      _gameOver = false;
      _puzzles.shuffle();
      _puzzleIdx = 0;
      _loadPuzzle(0);
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _timeLeft--;
        if (_timeLeft <= 0) _endGame();
      });
    });
  }

  void _endGame() {
    _timer?.cancel();
    _saveBest();
    setState(() => _gameOver = true);
  }

  void _onTap(String square) {
    if (!_started || _gameOver || _showingCorrect) return;

    if (_selectedSquare == null) {
      final piece = _game.get(square);
      if (piece == null) return;
      final isWhiteTurn = _game.turn == ch.Color.WHITE;
      if ((piece.color == ch.Color.WHITE) != isWhiteTurn) return;
      final moves = _game.generate_moves({'square': square});
      if (moves.isEmpty) return;
      setState(() {
        _selectedSquare = square;
        _legalTargets = moves.map((m) => m.toAlgebraic).toList();
      });
    } else {
      final from = _selectedSquare!;
      final to = square;
      setState(() { _selectedSquare = null; _legalTargets = []; });
      _tryMove(from, to);
    }
  }

  void _tryMove(String from, String to) {
    final puzzle = _puzzles[_puzzleIdx];
    final expected = puzzle.solution[_solutionStep];
    final made = '$from$to';
    // Allow any promotion
    final correct = made == expected.substring(0, 4);

    final promotion = expected.length > 4 ? expected[4] : 'q';
    final moved = _game.move({'from': from, 'to': to, 'promotion': promotion});
    if (moved == null) return;

    setState(() {
      _lastFrom = from;
      _lastTo = to;
    });

    if (correct) {
      _solutionStep++;
      if (_solutionStep >= puzzle.solution.length) {
        // Puzzle solved
        setState(() => _score++);
        Future.delayed(const Duration(milliseconds: 400), () {
          if (!mounted) return;
          setState(() { _puzzleIdx++; _loadPuzzle(_puzzleIdx); });
        });
        return;
      }
      // Play opponent response after short delay
      Future.delayed(const Duration(milliseconds: 350), () {
        if (!mounted || _gameOver) return;
        final opp = puzzle.solution[_solutionStep];
        final of = opp.substring(0, 2);
        final ot = opp.substring(2, 4);
        final op = opp.length > 4 ? opp[4] : 'q';
        _game.move({'from': of, 'to': ot, 'promotion': op});
        _solutionStep++;
        setState(() { _lastFrom = of; _lastTo = ot; });
        if (_solutionStep >= puzzle.solution.length) {
          setState(() => _score++);
          Future.delayed(const Duration(milliseconds: 300), () {
            if (!mounted) return;
            setState(() { _puzzleIdx++; _loadPuzzle(_puzzleIdx); });
          });
        }
      });
    } else {
      // Wrong move
      setState(() { _lives--; _showingCorrect = true; });
      if (_lives <= 0) {
        Future.delayed(const Duration(milliseconds: 800), () { if (mounted) _endGame(); });
        return;
      }
      // Show correct move briefly then move to next puzzle
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() { _puzzleIdx++; _loadPuzzle(_puzzleIdx); });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Пазл-раш'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('Рекорд: $_bestScore',
                  style: const TextStyle(color: Colors.white54, fontSize: 13)),
            ),
          ),
        ],
      ),
      body: _gameOver
          ? _GameOverView(score: _score, best: _bestScore, onRestart: _startGame)
          : !_started
              ? _StartView(best: _bestScore, onStart: _startGame)
              : _RushView(
                  game: _game,
                  lives: _lives,
                  score: _score,
                  timeLeft: _timeLeft,
                  puzzle: _puzzles[_puzzleIdx],
                  selectedSquare: _selectedSquare,
                  legalTargets: _legalTargets,
                  lastFrom: _lastFrom,
                  lastTo: _lastTo,
                  onTap: _onTap,
                ),
    );
  }
}

// ── Start view ────────────────────────────────────────────────────────────────

class _StartView extends StatelessWidget {
  final int best;
  final VoidCallback onStart;
  const _StartView({required this.best, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⚡', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text('Пазл-раш', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Решай задачи за 2 минуты.\n3 ошибки — игра окончена.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
            if (best > 0) ...[
              const SizedBox(height: 16),
              Text('Ваш рекорд: $best',
                  style: const TextStyle(color: Color(0xFFFFD700), fontSize: 16, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: onStart,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6A1B9A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              ),
              child: const Text('Начать', style: TextStyle(fontSize: 17)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Rush game view ────────────────────────────────────────────────────────────

class _RushView extends StatelessWidget {
  final ch.Chess game;
  final int lives;
  final int score;
  final int timeLeft;
  final Puzzle puzzle;
  final String? selectedSquare;
  final List<String> legalTargets;
  final String? lastFrom;
  final String? lastTo;
  final Function(String) onTap;

  const _RushView({
    required this.game,
    required this.lives,
    required this.score,
    required this.timeLeft,
    required this.puzzle,
    required this.selectedSquare,
    required this.legalTargets,
    required this.lastFrom,
    required this.lastTo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isWhite = game.turn == ch.Color.WHITE;
    final mm = timeLeft ~/ 60;
    final ss = (timeLeft % 60).toString().padLeft(2, '0');
    final timeStr = '$mm:$ss';
    final isLow = timeLeft <= 20;

    return Column(
      children: [
        // Status bar
        Container(
          color: const Color(0xFF16213E),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              // Lives
              Row(
                children: List.generate(_maxLives, (i) => Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    i < lives ? '♥' : '♡',
                    style: TextStyle(
                      fontSize: 20,
                      color: i < lives ? const Color(0xFFF44336) : Colors.white24,
                    ),
                  ),
                )),
              ),
              const Spacer(),
              // Score
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF6A1B9A).withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$score', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const SizedBox(width: 12),
              // Timer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isLow
                      ? const Color(0xFFF44336).withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(timeStr,
                    style: TextStyle(
                      color: isLow ? const Color(0xFFF44336) : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    )),
              ),
            ],
          ),
        ),
        // Instruction
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          color: const Color(0xFF0F0E17),
          child: Text(
            '${isWhite ? "Белые" : "Чёрные"} делают ход',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFFC107), fontSize: 13),
          ),
        ),
        // Board
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: ChessBoardWidget(
                  game: game,
                  onTap: onTap,
                  selectedSquare: selectedSquare,
                  legalTargets: legalTargets,
                  flipped: !isWhite,
                  lastFrom: lastFrom,
                  lastTo: lastTo,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Game over ─────────────────────────────────────────────────────────────────

class _GameOverView extends StatelessWidget {
  final int score;
  final int best;
  final VoidCallback onRestart;
  const _GameOverView({required this.score, required this.best, required this.onRestart});

  @override
  Widget build(BuildContext context) {
    final isRecord = score >= best && score > 0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(isRecord ? '🏆' : '⏱', style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              isRecord ? 'Новый рекорд!' : 'Время вышло!',
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Решено задач: $score',
                style: const TextStyle(color: Color(0xFFFFD700), fontSize: 28, fontWeight: FontWeight.bold)),
            if (!isRecord && best > 0) ...[
              const SizedBox(height: 4),
              Text('Рекорд: $best', style: const TextStyle(color: Colors.white54, fontSize: 15)),
            ],
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: onRestart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6A1B9A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  ),
                  child: const Text('Ещё раз'),
                ),
                const SizedBox(width: 16),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white60,
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  ),
                  child: const Text('Выйти'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
