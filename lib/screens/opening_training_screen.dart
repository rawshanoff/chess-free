import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as ch;
import '../services/achievement_service.dart';
import '../services/opening_training_service.dart';
import '../widgets/chess_board.dart';
import 'achievement_screen.dart';

class OpeningListScreen extends StatelessWidget {
  const OpeningListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Изучение дебютов'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: OpeningTrainingService.openings.length,
        itemBuilder: (_, i) {
          final op = OpeningTrainingService.openings[i];
          return GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => OpeningTrainingScreen(opening: op))),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E2A4A), Color(0xFF16213E)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Text(op.emoji, style: const TextStyle(fontSize: 36)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              op.name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2D4A7A),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                op.eco,
                                style: const TextStyle(color: Colors.white60, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          op.description,
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${op.playerMoveCount} ваших ходов',
                          style: const TextStyle(color: Color(0xFF4CAF50), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class OpeningTrainingScreen extends StatefulWidget {
  final OpeningLine opening;
  const OpeningTrainingScreen({super.key, required this.opening});

  @override
  State<OpeningTrainingScreen> createState() => _OpeningTrainingScreenState();
}

class _OpeningTrainingScreenState extends State<OpeningTrainingScreen> {
  late ch.Chess _chess;
  int _stepIndex = 0;
  String? _selectedSquare;
  List<String> _legalTargets = [];
  String? _lastFrom;
  String? _lastTo;
  String? _feedback;
  bool _showComment = false;
  bool _completed = false;
  bool _waitingAuto = false;

  @override
  void initState() {
    super.initState();
    _chess = ch.Chess();
    _processAutoMoves();
  }

  OpeningStep get _currentStep => widget.opening.steps[_stepIndex];

  bool get _isPlayerTurn =>
      _stepIndex < widget.opening.steps.length && _currentStep.isPlayerMove;

  void _processAutoMoves() {
    if (_stepIndex >= widget.opening.steps.length) {
      setState(() => _completed = true);
      _onComplete();
      return;
    }
    if (!_currentStep.isPlayerMove) {
      _waitingAuto = true;
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        _makeMove(_currentStep.uci, showComment: true);
      });
    }
  }

  void _makeMove(String uci, {bool showComment = false}) {
    final from = uci.substring(0, 2);
    final to   = uci.substring(2, 4);
    final map  = <String, String>{'from': from, 'to': to};
    if (uci.length > 4) map['promotion'] = uci[4];

    final result = _chess.move(map);
    if (result == null || result == false) return;

    setState(() {
      _lastFrom       = from;
      _lastTo         = to;
      _selectedSquare = null;
      _legalTargets   = [];
      _waitingAuto    = false;
      if (showComment) {
        _feedback    = _currentStep.comment;
        _showComment = true;
      }
      _stepIndex++;
    });

    if (_showComment) {
      Future.delayed(const Duration(milliseconds: 1800), () {
        if (!mounted) return;
        setState(() => _showComment = false);
        _processAutoMoves();
      });
    } else {
      _processAutoMoves();
    }
  }

  void _onSquareTap(String square) {
    if (!_isPlayerTurn || _waitingAuto || _showComment || _completed) return;

    if (_selectedSquare == null) {
      final piece = _chess.get(square);
      if (piece == null) return;
      final isWhitePiece = piece.color == ch.Color.WHITE;
      if ((_chess.turn == ch.Color.WHITE) != isWhitePiece) return;

      final moves = _chess.generate_moves();
      final targets = moves
          .where((m) => _alg(m.from) == square)
          .map((m) => _alg(m.to))
          .toSet()
          .toList();
      setState(() {
        _selectedSquare = square;
        _legalTargets   = targets;
        _feedback       = null;
      });
    } else if (_legalTargets.contains(square)) {
      final uci      = '$_selectedSquare$square';
      final expected = _currentStep.uci;
      if (uci == expected || (expected.length > 4 && uci == expected.substring(0, 4))) {
        // Correct move
        setState(() {
          _feedback    = _currentStep.comment;
          _showComment = true;
        });
        _makeMove(expected, showComment: false);
        Future.delayed(const Duration(milliseconds: 1800), () {
          if (!mounted) return;
          setState(() => _showComment = false);
        });
      } else {
        // Wrong move
        setState(() {
          _feedback       = '❌ Не то! Попробуйте другой ход.';
          _selectedSquare = null;
          _legalTargets   = [];
        });
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _feedback = null);
        });
      }
    } else {
      setState(() {
        _selectedSquare = null;
        _legalTargets   = [];
      });
    }
  }

  Future<void> _onComplete() async {
    final a = await AchievementService().checkOpening();
    if (a != null && mounted) AchievementToast.show(context, a);
  }

  String _alg(int idx) => '${'abcdefgh'[idx & 7]}${8 - (idx >> 4)}';

  @override
  Widget build(BuildContext context) {
    final steps   = widget.opening.steps;
    final progress = _stepIndex / steps.length;
    final isWhiteToMove = _chess.turn == ch.Color.WHITE;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: Text(widget.opening.name, style: const TextStyle(fontSize: 15)),
      ),
      body: Column(
        children: [
          // Progress
          LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: Colors.white12,
            valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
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
                    flipped: !isWhiteToMove && _stepIndex == 0
                        ? false
                        : !widget.opening.steps.first.isPlayerMove,
                  ),
                ),
              ),
            ),
          ),
          // Comment / instruction panel
          _InfoPanel(
            opening: widget.opening,
            stepIndex: _stepIndex,
            feedback: _feedback,
            showComment: _showComment,
            completed: _completed,
            isPlayerTurn: _isPlayerTurn && !_waitingAuto,
            onRestart: () {
              setState(() {
                _chess          = ch.Chess();
                _stepIndex      = 0;
                _selectedSquare = null;
                _legalTargets   = [];
                _lastFrom       = null;
                _lastTo         = null;
                _feedback       = null;
                _showComment    = false;
                _completed      = false;
                _waitingAuto    = false;
              });
              _processAutoMoves();
            },
            onBack: () => Navigator.pop(context, _completed),
          ),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final OpeningLine opening;
  final int stepIndex;
  final String? feedback;
  final bool showComment;
  final bool completed;
  final bool isPlayerTurn;
  final VoidCallback onRestart;
  final VoidCallback onBack;

  const _InfoPanel({
    required this.opening,
    required this.stepIndex,
    required this.feedback,
    required this.showComment,
    required this.completed,
    required this.isPlayerTurn,
    required this.onRestart,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      color: const Color(0xFF0F0E17),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: completed
          ? _CompletedView(opening: opening, onRestart: onRestart, onBack: onBack)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ход ${stepIndex + 1} из ${opening.steps.length}',
                  style: const TextStyle(color: Colors.white30, fontSize: 12),
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: (showComment && feedback != null)
                      ? _CommentBox(key: const ValueKey('comment'), text: feedback!)
                      : (feedback != null && feedback!.startsWith('❌'))
                          ? _ErrorBox(key: const ValueKey('error'), text: feedback!)
                          : Text(
                              key: const ValueKey('hint'),
                              isPlayerTurn ? 'Ваш ход — сделайте ход на доске' : 'Противник думает...',
                              style: TextStyle(
                                color: isPlayerTurn ? const Color(0xFF4CAF50) : Colors.white54,
                                fontSize: 14,
                                fontWeight: isPlayerTurn ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                ),
              ],
            ),
    );
  }
}

class _CommentBox extends StatelessWidget {
  final String text;
  const _CommentBox({super.key, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0D2137),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF58A6FF).withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('💡 ', style: TextStyle(fontSize: 16)),
            Expanded(
              child: Text(text,
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ),
          ],
        ),
      );
}

class _ErrorBox extends StatelessWidget {
  final String text;
  const _ErrorBox({super.key, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
        ),
        child: Text(text,
            style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
      );
}

class _CompletedView extends StatelessWidget {
  final OpeningLine opening;
  final VoidCallback onRestart;
  final VoidCallback onBack;

  const _CompletedView({
    required this.opening,
    required this.onRestart,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text('🎉', style: TextStyle(fontSize: 24)),
            SizedBox(width: 10),
            Text('Дебют изучен!',
                style: TextStyle(
                    color: Color(0xFF4CAF50),
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          opening.description,
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Повторить'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D4A7A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: onRestart,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: const Text('Готово'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: onBack,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
