import 'dart:async';
import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'package:stockfish/stockfish.dart';

class StockfishService {
  static final StockfishService _instance = StockfishService._();
  factory StockfishService() => _instance;
  StockfishService._();

  Stockfish? _engine;
  bool _ready = false;
  bool _starting = false;

  Completer<Map<String, String>?>? _pendingMove;
  StreamSubscription<String>? _sub;

  /// Latest centipawn score (from white's perspective). null = unknown.
  int? _latestScore;
  int? get latestScore => _latestScore;
  void Function(int)? onScoreUpdate;

  /// Side to move in the position currently being searched.
  /// UCI engines report `score cp` relative to the side to move, not always
  /// white — this is used to normalize the score to white's perspective.
  bool _searchIsWhiteToMove = true;

  /// Fired while engine is searching with the current best move (from, to).
  void Function(String from, String to)? onMovePreview;

  Future<void> warmUp() => _ensureReady();

  Future<void> _ensureReady() async {
    if (_ready) return;
    if (_starting) {
      while (_starting) await Future.delayed(const Duration(milliseconds: 30));
      return;
    }
    _starting = true;

    try {
      _engine = await stockfishAsync();

      final readyCompleter = Completer<void>();

      _sub = _engine!.stdout.listen((line) {
        if (!readyCompleter.isCompleted && line.trim() == 'readyok') {
          readyCompleter.complete();
        }
        // Parse evaluation from info lines: "info depth N score cp X ..."
        if (line.startsWith('info') && line.contains('score cp')) {
          final match = RegExp(r'score cp (-?\d+)').firstMatch(line);
          if (match != null) {
            final cp = int.tryParse(match.group(1) ?? '');
            if (cp != null) {
              // UCI reports score relative to the side to move — normalize to white.
              final whiteCp = _searchIsWhiteToMove ? cp : -cp;
              _latestScore = whiteCp;
              onScoreUpdate?.call(whiteCp);
            }
          }
        }
        // Preview best move from "info ... pv <move> ..." lines
        if (line.startsWith('info') && line.contains(' pv ')) {
          final pvIdx = line.indexOf(' pv ');
          final firstMove = line.substring(pvIdx + 4).trim().split(' ').first;
          if (firstMove.length >= 4) {
            onMovePreview?.call(firstMove.substring(0, 2), firstMove.substring(2, 4));
          }
        }
        if (line.startsWith('bestmove')) {
          final c = _pendingMove;
          _pendingMove = null;
          c?.complete(_parseBestMove(line));
        }
      });

      _engine!.stdin = 'uci';
      _engine!.stdin = 'isready';

      await readyCompleter.future.timeout(const Duration(seconds: 20));
      _ready = true;
    } catch (_) {
      _engine = null;
      _ready = false;
    } finally {
      _starting = false;
    }
  }

  Future<Map<String, String>?> getBestMove(String fen, int level) async {
    // Level 1: fully random, no engine needed
    if (level == 1) return _randomMove(fen);

    await _ensureReady();
    if (_engine == null || !_ready) return null;

    // Cancel previous search if any
    if (_pendingMove != null && !_pendingMove!.isCompleted) {
      _cancelCurrent();
    }

    final fenParts = fen.trim().split(' ');
    _searchIsWhiteToMove = fenParts.length < 2 || fenParts[1] != 'b';

    final p = _params(level);
    _pendingMove = Completer<Map<String, String>?>();

    if (p.elo != null) {
      // ELO-limited mode (levels 2–4): realistic weak play
      _engine!.stdin = 'setoption name UCI_LimitStrength value true';
      _engine!.stdin = 'setoption name UCI_Elo value ${p.elo}';
      _engine!.stdin = 'setoption name Skill Level value 20';
    } else {
      // Skill-level mode (levels 5–8)
      _engine!.stdin = 'setoption name UCI_LimitStrength value false';
      _engine!.stdin = 'setoption name Skill Level value ${p.skill}';
    }
    _engine!.stdin = 'position fen $fen';
    _engine!.stdin = 'go movetime ${p.ms}';

    return _pendingMove!.future.timeout(
      Duration(milliseconds: p.ms + 15000),
      onTimeout: () {
        stop();
        return null;
      },
    );
  }

  static Map<String, String>? _randomMove(String fen) {
    final game = ch.Chess.fromFEN(fen);
    final moves = game.generate_moves();
    if (moves.isEmpty) return null;
    final m = moves[Random().nextInt(moves.length)];
    return {
      'from': m.fromAlgebraic,
      'to': m.toAlgebraic,
      if (m.promotion != null) 'promotion': m.promotion!.name,
    };
  }

  void stop() {
    try {
      if (_ready) _engine?.stdin = 'stop';
    } catch (_) {}
    _cancelCurrent();
  }

  void _cancelCurrent() {
    final c = _pendingMove;
    _pendingMove = null;
    if (c != null && !c.isCompleted) c.complete(null);
  }

  static _LevelParams _params(int level) {
    // Level 1 is handled separately (random move, no engine)
    const table = [
      _LevelParams(skill: 0,  ms: 0,    elo: null), // 1 — unused (random)
      _LevelParams(skill: 20, ms: 300,  elo: 1350), // 2
      _LevelParams(skill: 20, ms: 400,  elo: 1500), // 3
      _LevelParams(skill: 20, ms: 600,  elo: 1700), // 4
      _LevelParams(skill: 10, ms: 800,  elo: null), // 5
      _LevelParams(skill: 14, ms: 1500, elo: null), // 6
      _LevelParams(skill: 17, ms: 3000, elo: null), // 7
      _LevelParams(skill: 20, ms: 5000, elo: null), // 8
    ];
    return table[(level - 1).clamp(0, 7)];
  }
}

class _LevelParams {
  final int skill;
  final int ms;
  final int? elo;
  const _LevelParams({required this.skill, required this.ms, required this.elo});
}

// Extension to keep _parseBestMove inside StockfishService scope
extension _Parse on StockfishService {
  Map<String, String>? _parseBestMove(String line) {
    final parts = line.trim().split(' ');
    if (parts.length < 2) return null;
    final mv = parts[1];
    if (mv == '(none)' || mv.length < 4) return null;
    return {
      'from': mv.substring(0, 2),
      'to': mv.substring(2, 4),
      if (mv.length > 4) 'promotion': mv[4],
    };
  }
}
