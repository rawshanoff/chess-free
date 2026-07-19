import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as ch;
import '../services/achievement_service.dart';
import '../services/endgame_service.dart';
import '../services/stockfish_service.dart';
import '../widgets/chess_board.dart';
import 'achievement_screen.dart';

class EndgameListScreen extends StatelessWidget {
  const EndgameListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Эндшпиль'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: EndgameService.lessons.length,
        itemBuilder: (_, i) {
          final lesson = EndgameService.lessons[i];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => EndgameTrainingScreen(lesson: lesson)),
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A2A1A), Color(0xFF16213E)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Text(lesson.emoji, style: const TextStyle(fontSize: 36)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lesson.title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(lesson.description,
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('Цель: ${lesson.goal}',
                            style: const TextStyle(
                                color: Color(0xFF4CAF50), fontSize: 11)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios,
                      color: Colors.white24, size: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class EndgameTrainingScreen extends StatefulWidget {
  final EndgameLesson lesson;
  const EndgameTrainingScreen({super.key, required this.lesson});

  @override
  State<EndgameTrainingScreen> createState() => _EndgameTrainingScreenState();
}

class _EndgameTrainingScreenState extends State<EndgameTrainingScreen> {
  late ch.Chess _chess;
  String? _selectedSquare;
  List<String> _legalTargets = [];
  String? _lastFrom;
  String? _lastTo;
  bool _aiThinking = false;
  bool _completed = false;
  bool _success = false;
  int _moveCount = 0;
  int _currentTipIndex = 0;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _reset();
    StockfishService().warmUp();
  }

  void _reset() {
    setState(() {
      _chess          = ch.Chess.fromFEN(widget.lesson.fen);
      _selectedSquare = null;
      _legalTargets   = [];
      _lastFrom       = null;
      _lastTo         = null;
      _aiThinking     = false;
      _completed      = false;
      _success        = false;
      _moveCount      = 0;
      _currentTipIndex = 0;
      _statusMsg      = null;
    });
  }

  bool get _playerIsWhite => _chess.turn == ch.Color.WHITE;

  void _onSquareTap(String square) {
    if (_aiThinking || _completed || _chess.in_checkmate || _chess.in_stalemate) return;

    if (_selectedSquare == null) {
      final piece = _chess.get(square);
      if (piece == null) return;
      if (piece.color != _chess.turn) return;

      final moves   = _chess.generate_moves();
      final targets = moves
          .where((m) => _alg(m.from) == square)
          .map((m) => _alg(m.to))
          .toSet()
          .toList();
      setState(() {
        _selectedSquare = square;
        _legalTargets   = targets;
      });
    } else if (_legalTargets.contains(square)) {
      _executeMove(_selectedSquare!, square);
    } else {
      setState(() {
        _selectedSquare = null;
        _legalTargets   = [];
      });
    }
  }

  void _executeMove(String from, String to, [String? prom]) {
    final map = <String, String>{'from': from, 'to': to};
    // Auto-promote to queen
    final piece = _chess.get(from);
    if (piece?.type == ch.PieceType.PAWN) {
      final rank = int.tryParse(to[1]) ?? 0;
      if (rank == 8 || rank == 1) map['promotion'] = prom ?? 'q';
    }

    final result = _chess.move(map);
    if (result == null || result == false) {
      setState(() { _selectedSquare = null; _legalTargets = []; });
      return;
    }

    _moveCount++;
    setState(() {
      _lastFrom       = from;
      _lastTo         = to;
      _selectedSquare = null;
      _legalTargets   = [];
      // Cycle tips
      _currentTipIndex = (_currentTipIndex + 1) % widget.lesson.tips.length;
    });

    if (_chess.in_checkmate) {
      setState(() {
        _completed = true;
        _success   = true;
        _statusMsg = '🎉 Мат! Урок завершён за $_moveCount ходов';
      });
      _onComplete();
      return;
    }
    if (_chess.in_stalemate || _chess.in_draw) {
      setState(() => _statusMsg = '😬 Пат! Будьте осторожнее. Попробуйте снова.');
      return;
    }

    // Check if goal achieved (pawn promoted)
    if (_chess.history.isNotEmpty) {
      final lastSan = _chess.history.last.move.flags;
      if (lastSan & 0x20 != 0) { // promotion flag
        setState(() {
          _completed = true;
          _success   = true;
          _statusMsg = '🎉 Пешка прошла! Урок завершён за $_moveCount ходов';
        });
        _onComplete();
        return;
      }
    }

    // AI responds (opponent — level 5 is fair but not perfect for teaching)
    _triggerAI();
  }

  void _triggerAI() {
    setState(() => _aiThinking = true);
    StockfishService().getBestMove(_chess.fen, 5).then((move) {
      if (!mounted) return;
      if (move == null) {
        setState(() => _aiThinking = false);
        return;
      }
      final result = _chess.move(move);
      if (result == null || result == false) {
        setState(() => _aiThinking = false);
        return;
      }
      _moveCount++;
      setState(() {
        _lastFrom   = move['from'];
        _lastTo     = move['to'];
        _aiThinking = false;
      });

      if (_chess.in_checkmate) {
        setState(() {
          _completed = true;
          _statusMsg = '❌ Вам поставили мат. Попробуйте снова!';
        });
      }
    });
  }

  Future<void> _onComplete() async {
    final a = await AchievementService().checkEndgame();
    if (a != null && mounted) AchievementToast.show(context, a);
  }

  String _alg(int idx) => '${'abcdefgh'[idx & 7]}${8 - (idx >> 4)}';

  @override
  Widget build(BuildContext context) {
    final tip = widget.lesson.tips[_currentTipIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: Text(widget.lesson.title, style: const TextStyle(fontSize: 15)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Начать заново',
            onPressed: _reset,
          ),
        ],
      ),
      body: Column(
        children: [
          // Goal banner
          Container(
            width: double.infinity,
            color: const Color(0xFF0D1117),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(widget.lesson.emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  'Цель: ${widget.lesson.goal}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  'Ход $_moveCount',
                  style: const TextStyle(color: Colors.white30, fontSize: 12),
                ),
              ],
            ),
          ),
          // Board
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChessBoardWidget(
                    game: _chess,
                    onTap: _onSquareTap,
                    selectedSquare: _selectedSquare,
                    legalTargets: _legalTargets,
                    lastFrom: _lastFrom,
                    lastTo: _lastTo,
                    flipped: !_playerIsWhite,
                  ),
                ),
              ),
            ),
          ),
          // Tips / status
          Container(
            width: double.infinity,
            color: const Color(0xFF0F0E17),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: _completed
                ? _CompletedPanel(
                    msg: _statusMsg ?? '🎉 Урок завершён!',
                    onRestart: _reset,
                    onBack: () => Navigator.pop(context, _success),
                  )
                : _aiThinking
                    ? const Row(
                        children: [
                          SizedBox(width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4CAF50))),
                          SizedBox(width: 10),
                          Text('Противник думает...',
                              style: TextStyle(color: Colors.white54, fontSize: 13)),
                        ],
                      )
                    : _statusMsg != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_statusMsg!,
                                  style: const TextStyle(color: Colors.redAccent, fontSize: 14)),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: _reset,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF4CAF50),
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Попробовать снова'),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('💡 Совет:',
                                  style: TextStyle(
                                      color: Color(0xFFF6C90E),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(tip,
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 13)),
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}

class _CompletedPanel extends StatelessWidget {
  final String msg;
  final VoidCallback onRestart;
  final VoidCallback onBack;

  const _CompletedPanel({required this.msg, required this.onRestart, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(msg, style: const TextStyle(color: Color(0xFF4CAF50), fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onRestart,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white24),
                ),
                child: const Text('Ещё раз'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: onBack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Готово'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
