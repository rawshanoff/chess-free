import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import '../services/game_history_service.dart';
import '../services/stockfish_service.dart';
import '../widgets/chess_board.dart';

// A blunder position extracted from a historical game
class _BlunderPos {
  final String fenBefore;  // position before the mistake
  final String bestFrom;   // best move from
  final String bestTo;     // best move to
  final String? bestProm;
  final int evalDrop;      // cp drop

  const _BlunderPos({
    required this.fenBefore,
    required this.bestFrom,
    required this.bestTo,
    this.bestProm,
    required this.evalDrop,
  });
}

// ── Entry screen ──────────────────────────────────────────────────────────────

class BlunderTrainerScreen extends StatefulWidget {
  const BlunderTrainerScreen({super.key});

  @override
  State<BlunderTrainerScreen> createState() => _BlunderTrainerScreenState();
}

class _BlunderTrainerScreenState extends State<BlunderTrainerScreen> {
  List<_BlunderPos> _blunders = [];
  bool _loading = true;
  String _status = 'Загружаем историю партий...';
  int _analyzed = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final games = await GameHistoryService().load();
    // Only vs-AI games record which color the player was — twoPlayers games
    // can't be attributed to "the player", so they're excluded here.
    final vsAiGames = games.where((g) => g.mode == 'vsAI' && g.playerColor != null).toList();
    if (vsAiGames.isEmpty) {
      if (mounted) setState(() { _loading = false; _status = 'нет партий'; });
      return;
    }

    // Limit to last 5 games to keep analysis time reasonable
    final recent = vsAiGames.take(5).toList();
    final allPositions = <_AnalysisPos>[];

    for (final g in recent) {
      final positions = _replayPgn(g.pgn, g.playerColor == 'white');
      allPositions.addAll(positions);
    }

    if (mounted) setState(() { _total = allPositions.length; _status = 'Анализируем позиции...'; });

    // Evaluate each position with Stockfish
    final evals = <int>[];
    for (int i = 0; i < allPositions.length; i++) {
      if (!mounted) return;
      await StockfishService().getBestMove(allPositions[i].fen, 8);
      final score = StockfishService().latestScore ?? 0;
      evals.add(score);
      if (mounted) setState(() => _analyzed = i + 1);
      await Future.delayed(const Duration(milliseconds: 30));
    }

    // Find blunders: positions where the PLAYER's own move dropped eval by
    // 150cp+ (evals are normalized to white's perspective by StockfishService).
    final blunders = <_BlunderPos>[];
    for (int i = 0; i < allPositions.length - 1; i++) {
      final pos = allPositions[i];
      if (pos.isWhiteToMove != pos.playerIsWhite) continue; // not the player's move
      final evBefore = evals[i];
      final evAfter  = evals[i + 1];
      final drop = pos.isWhiteToMove ? evBefore - evAfter : evAfter - evBefore;

      if (drop >= 150) {
        // Get best move for this position
        final move = await StockfishService().getBestMove(pos.fen, 8);
        if (move != null) {
          blunders.add(_BlunderPos(
            fenBefore: pos.fen,
            bestFrom: move['from']!,
            bestTo: move['to']!,
            bestProm: move['promotion'],
            evalDrop: drop,
          ));
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _blunders = blunders;
      _loading = false;
      _status = blunders.isEmpty ? 'зевков нет' : '';
    });
  }

  List<_AnalysisPos> _replayPgn(String pgn, bool playerIsWhite) {
    final positions = <_AnalysisPos>[];
    final game = ch.Chess();
    positions.add(_AnalysisPos(fen: game.fen, isWhiteToMove: true, playerIsWhite: playerIsWhite));

    // Parse simple PGN: "1. e4 e5 2. Nf3 ..."
    final tokens = pgn.replaceAll(RegExp(r'\d+\.'), '').trim().split(RegExp(r'\s+'));
    for (final token in tokens) {
      if (token.isEmpty || token == '*') continue;
      final moved = game.move(token);
      if (moved == null) break;
      positions.add(_AnalysisPos(
        fen: game.fen,
        isWhiteToMove: game.turn == ch.Color.WHITE,
        playerIsWhite: playerIsWhite,
      ));
    }
    return positions;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Найди зевок'),
      ),
      body: _loading
          ? _LoadingView(status: _status, analyzed: _analyzed, total: _total)
          : _blunders.isEmpty
              ? _EmptyView()
              : _BlunderList(blunders: _blunders),
    );
  }
}

class _AnalysisPos {
  final String fen;
  final bool isWhiteToMove;
  final bool playerIsWhite;
  const _AnalysisPos({required this.fen, required this.isWhiteToMove, required this.playerIsWhite});
}

// ── Loading ───────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  final String status;
  final int analyzed;
  final int total;
  const _LoadingView({required this.status, required this.analyzed, required this.total});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔍', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            Text(status, style: const TextStyle(color: Colors.white70, fontSize: 15)),
            if (total > 0) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: analyzed / total,
                backgroundColor: Colors.white12,
                color: const Color(0xFFF44336),
              ),
              const SizedBox(height: 8),
              Text('$analyzed / $total позиций',
                  style: const TextStyle(color: Colors.white38, fontSize: 12)),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: CircularProgressIndicator(color: Color(0xFFF44336)),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🎉', style: TextStyle(fontSize: 64)),
            SizedBox(height: 16),
            Text('Зевков не найдено!',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('В последних партиях серьёзных ошибок нет.\nСыграйте ещё несколько партий.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}

// ── Blunder list ──────────────────────────────────────────────────────────────

class _BlunderList extends StatelessWidget {
  final List<_BlunderPos> blunders;
  const _BlunderList({required this.blunders});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Найдено ${blunders.length} зевков',
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
        const SizedBox(height: 8),
        ...blunders.asMap().entries.map((e) => _BlunderCard(
              index: e.key + 1,
              pos: e.value,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => _BlunderPuzzleScreen(pos: e.value, number: e.key + 1),
                ),
              ),
            )),
      ],
    );
  }
}

class _BlunderCard extends StatelessWidget {
  final int index;
  final _BlunderPos pos;
  final VoidCallback onTap;
  const _BlunderCard({required this.index, required this.pos, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF2A1A1A), Color(0xFF16213E)]),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF44336).withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF44336).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text('??',
                    style: TextStyle(
                        color: const Color(0xFFF44336),
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Зевок #$index',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  Text('Потеря: ~${(pos.evalDrop / 100).toStringAsFixed(1)} пешки',
                      style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }
}

// ── Puzzle screen for a single blunder ───────────────────────────────────────

class _BlunderPuzzleScreen extends StatefulWidget {
  final _BlunderPos pos;
  final int number;
  const _BlunderPuzzleScreen({required this.pos, required this.number});

  @override
  State<_BlunderPuzzleScreen> createState() => _BlunderPuzzleScreenState();
}

class _BlunderPuzzleScreenState extends State<_BlunderPuzzleScreen> {
  late ch.Chess _game;
  String? _selectedSquare;
  List<String> _legalTargets = [];
  bool _solved = false;
  bool _failed = false;
  String? _lastFrom;
  String? _lastTo;

  @override
  void initState() {
    super.initState();
    _game = ch.Chess.fromFEN(widget.pos.fenBefore);
  }

  void _onTap(String square) {
    if (_solved || _failed) return;

    if (_selectedSquare == null) {
      final piece = _game.get(square);
      if (piece == null) return;
      final isWhiteTurn = _game.turn == ch.Color.WHITE;
      if ((piece.color == ch.Color.WHITE) != isWhiteTurn) return;
      final moves = _game.generate_moves({'square': square});
      setState(() {
        _selectedSquare = square;
        _legalTargets = moves.map((m) => m.toAlgebraic).toList();
      });
    } else {
      final from = _selectedSquare!;
      final to = square;
      setState(() { _selectedSquare = null; _legalTargets = []; });

      final isCorrect = from == widget.pos.bestFrom && to == widget.pos.bestTo;
      final move = _game.move({'from': from, 'to': to,
        if (widget.pos.bestProm != null && isCorrect) 'promotion': widget.pos.bestProm});

      if (move == null) return;

      setState(() {
        _lastFrom = from;
        _lastTo = to;
        _solved = isCorrect;
        _failed = !isCorrect;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWhite = _game.turn == ch.Color.WHITE;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: Text('Зевок #${widget.number}'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _solved
                  ? '✅ Верно! Это был лучший ход.'
                  : _failed
                      ? '❌ Не то. Лучший ход: ${widget.pos.bestFrom}–${widget.pos.bestTo}'
                      : '${isWhite ? "Белые" : "Чёрные"} допустили зевок. Найдите лучший ход!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _solved
                    ? const Color(0xFF4CAF50)
                    : _failed
                        ? const Color(0xFFF44336)
                        : Colors.white70,
                fontSize: 15,
              ),
            ),
          ),
          AspectRatio(
            aspectRatio: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ChessBoardWidget(
                game: _game,
                onTap: _onTap,
                selectedSquare: _selectedSquare,
                legalTargets: _legalTargets,
                flipped: !isWhite,
                lastFrom: _lastFrom,
                lastTo: _lastTo,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_solved || _failed)
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _solved ? const Color(0xFF4CAF50) : const Color(0xFF2D4A7A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              ),
              child: Text(_solved ? 'Следующий' : 'Понятно'),
            ),
        ],
      ),
    );
  }
}
