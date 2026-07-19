import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chess/chess.dart' as ch;
import '../models/game_model.dart';
import '../services/achievement_service.dart';
import '../services/daily_puzzle_service.dart';
import '../services/stats_service.dart';
import '../widgets/chess_board.dart';
import 'achievement_screen.dart';

class DailyPuzzleScreen extends StatefulWidget {
  const DailyPuzzleScreen({super.key});

  @override
  State<DailyPuzzleScreen> createState() => _DailyPuzzleScreenState();
}

class _DailyPuzzleScreenState extends State<DailyPuzzleScreen> {
  late ch.Chess _chess;
  DailyPuzzleStats? _stats;
  final _svc = DailyPuzzleService();

  String? _selectedSquare;
  List<String> _legalTargets = [];
  String? _lastFrom;
  String? _lastTo;
  int _moveIndex = 0;
  bool _solved = false;
  bool _failed = false;
  bool _waitingOpponent = false;

  @override
  void initState() {
    super.initState();
    _chess = ch.Chess.fromFEN(_svc.todayPuzzle.fen);
    // solution[0] is the opponent's setup move — auto-play it so player starts at index 1
    final setup = _svc.todayPuzzle.solution[0];
    final f = setup.substring(0, 2);
    final t = setup.substring(2, 4);
    final m = <String, String>{'from': f, 'to': t};
    if (setup.length > 4) m['promotion'] = setup[4];
    _chess.move(m);
    _moveIndex = 1;
    _lastFrom = f;
    _lastTo = t;
    _svc.loadStats().then((s) => setState(() => _stats = s));
  }

  void _onTap(String square) {
    if (_solved || _failed || _waitingOpponent) return;
    final puzzle = _svc.todayPuzzle;

    if (_selectedSquare == null) {
      final piece = _chess.get(square);
      if (piece == null || piece.color != _chess.turn) return;
      final moves   = _chess.generate_moves();
      final targets = moves
          .where((m) => _alg(m.from) == square)
          .map((m) => _alg(m.to))
          .toSet()
          .toList();
      setState(() { _selectedSquare = square; _legalTargets = targets; });
    } else if (_legalTargets.contains(square)) {
      final made     = '$_selectedSquare$square';
      final expected = puzzle.solution[_moveIndex];

      if (made == expected.substring(0, 4)) {
        final map = <String, String>{'from': _selectedSquare!, 'to': square};
        if (expected.length > 4) map['promotion'] = expected[4];
        _chess.move(map);
        _moveIndex++;
        setState(() {
          _lastFrom       = _selectedSquare;
          _lastTo         = square;
          _selectedSquare = null;
          _legalTargets   = [];
        });

        if (_moveIndex >= puzzle.solution.length) {
          _onSolved();
          return;
        }

        // Opponent's move
        _waitingOpponent = true;
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          final opp = puzzle.solution[_moveIndex];
          final f = opp.substring(0, 2);
          final t = opp.substring(2, 4);
          final m = <String, String>{'from': f, 'to': t};
          if (opp.length > 4) m['promotion'] = opp[4];
          _chess.move(m);
          _moveIndex++;
          setState(() {
            _lastFrom        = f;
            _lastTo          = t;
            _waitingOpponent = false;
          });
          if (_moveIndex >= puzzle.solution.length) _onSolved();
        });
      } else {
        setState(() { _failed = true; _selectedSquare = null; _legalTargets = []; });
      }
    } else {
      setState(() { _selectedSquare = null; _legalTargets = []; });
    }
  }

  Future<void> _onSolved() async {
    setState(() => _solved = true);
    if (_stats?.solvedToday == false) {
      await _svc.recordSolved();
      final newStats = await _svc.loadStats();
      if (mounted) setState(() => _stats = newStats);

      // Achievement checks
      final statMap = await StatsService().load();
      final achieved = await AchievementService().checkAfterPuzzle(
        totalSolved: statMap['puzzles'] ?? 0,
        streak: statMap['puzzle_streak'] ?? 0,
      );
      final daily = await AchievementService().checkAfterDailyPuzzle(
        dailyStreak: newStats.streak,
      );
      if (mounted) {
        if (daily != null) AchievementToast.show(context, daily);
        for (final a in achieved) {
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) AchievementToast.show(context, a);
        }
      }
    }
  }

  String _alg(int idx) => '${'abcdefgh'[idx & 7]}${8 - (idx >> 4)}';

  @override
  Widget build(BuildContext context) {
    final puzzle  = _svc.todayPuzzle;
    final flipped = _chess.turn != ch.Color.WHITE;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Задача дня'),
        actions: [
          if (_stats != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department,
                        color: Color(0xFFFF9800), size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${_stats!.streak}',
                      style: const TextStyle(
                          color: Color(0xFFFF9800), fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Header
          Container(
            color: const Color(0xFF0F0E17),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                const Text('📅', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        puzzle.title,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        puzzle.description,
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (_stats != null) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('🔥 Серия: ${_stats!.streak}',
                          style: const TextStyle(color: Color(0xFFFF9800), fontSize: 12)),
                      Text('🏆 Рекорд: ${_stats!.best}',
                          style: const TextStyle(color: Color(0xFFF6C90E), fontSize: 12)),
                    ],
                  ),
                ],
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
                    onTap: _onTap,
                    selectedSquare: _selectedSquare,
                    legalTargets: _legalTargets,
                    lastFrom: _lastFrom,
                    lastTo: _lastTo,
                    flipped: flipped,
                  ),
                ),
              ),
            ),
          ),
          // Status
          Container(
            width: double.infinity,
            color: const Color(0xFF0F0E17),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: _solved
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🎉 Задача решена!',
                          style: TextStyle(
                              color: Color(0xFF4CAF50),
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      if (_stats?.solvedToday == true) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Серия: ${_stats!.streak} ${_stats!.streak >= 7 ? "🔥" : ""}  •  Рекорд: ${_stats!.best}',
                          style: const TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.arrow_back, size: 18),
                          label: const Text('Назад'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2D4A7A),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  )
                : _failed
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('❌ Неверный ход!',
                              style: TextStyle(color: Colors.redAccent, fontSize: 16)),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                final fresh = ch.Chess.fromFEN(puzzle.fen);
                                final setup = puzzle.solution[0];
                                final f = setup.substring(0, 2);
                                final t = setup.substring(2, 4);
                                final mv = <String, String>{'from': f, 'to': t};
                                if (setup.length > 4) mv['promotion'] = setup[4];
                                fresh.move(mv);
                                setState(() {
                                  _chess     = fresh;
                                  _moveIndex = 1;
                                  _failed    = false;
                                  _lastFrom  = f;
                                  _lastTo    = t;
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4CAF50),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Попробовать снова'),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _chess.turn == ch.Color.WHITE ? 'Белые ходят' : 'Чёрные ходят',
                            style: const TextStyle(color: Colors.white, fontSize: 15),
                          ),
                          if (_stats?.solvedToday == true) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
                              ),
                              child: const Text('✅ Сегодня вы уже решили эту задачу!',
                                  style: TextStyle(color: Color(0xFF4CAF50), fontSize: 13)),
                            ),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
