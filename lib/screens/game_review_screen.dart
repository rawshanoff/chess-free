import 'dart:async';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import '../models/game_model.dart';
import '../services/stockfish_service.dart';
import '../widgets/chess_board.dart';

// ── Classification thresholds (centipawns) ───────────────────────────────────
// We compare eval before a move vs eval after (from the moving player's POV).
// Drop in centipawns → label.
const _threshBrilliant = -30; // eval improved significantly
const _threshGood       = 20;  // within margin
const _threshInaccuracy = 60;
const _threshMistake    = 120;
// anything worse → blunder

enum MoveQuality { brilliant, good, inaccuracy, mistake, blunder }

extension MoveQualityExt on MoveQuality {
  String get symbol {
    switch (this) {
      case MoveQuality.brilliant:  return '!!';
      case MoveQuality.good:       return '!';
      case MoveQuality.inaccuracy: return '?!';
      case MoveQuality.mistake:    return '?';
      case MoveQuality.blunder:    return '??';
    }
  }

  Color get color {
    switch (this) {
      case MoveQuality.brilliant:  return const Color(0xFF00BCD4);
      case MoveQuality.good:       return const Color(0xFF4CAF50);
      case MoveQuality.inaccuracy: return const Color(0xFFFF9800);
      case MoveQuality.mistake:    return const Color(0xFFFF5722);
      case MoveQuality.blunder:    return const Color(0xFFF44336);
    }
  }

  String get label {
    switch (this) {
      case MoveQuality.brilliant:  return 'Блестяще';
      case MoveQuality.good:       return 'Хорошо';
      case MoveQuality.inaccuracy: return 'Неточность';
      case MoveQuality.mistake:    return 'Ошибка';
      case MoveQuality.blunder:    return 'Зевок';
    }
  }
}

class MoveReview {
  final int index;       // half-move index (0 = first move)
  final String san;      // e.g. "e4"
  final MoveQuality quality;
  final int evalBefore;  // cp from white's POV
  final int evalAfter;

  const MoveReview({
    required this.index,
    required this.san,
    required this.quality,
    required this.evalBefore,
    required this.evalAfter,
  });

  bool get isWhiteMove => index % 2 == 0;
  int get moveNumber => index ~/ 2 + 1;
}

// ── Screen ────────────────────────────────────────────────────────────────────

class GameReviewScreen extends StatefulWidget {
  final List<String> fens;
  final List<String> moves;
  final bool playerIsWhite;
  final bool isVsAI;

  const GameReviewScreen({
    super.key,
    required this.fens,
    required this.moves,
    required this.playerIsWhite,
    required this.isVsAI,
  });

  @override
  State<GameReviewScreen> createState() => _GameReviewScreenState();
}

class _GameReviewScreenState extends State<GameReviewScreen> {
  List<int?> _evals = [];         // cp per position (null = not yet computed)
  List<MoveReview> _reviews = [];
  bool _analyzing = false;
  bool _done = false;
  int _viewIndex = 0;             // which position is shown on board
  int _analyzed = 0;

  @override
  void initState() {
    super.initState();
    _evals = List.filled(widget.fens.length, null);
    _viewIndex = widget.fens.length - 1;
    _startAnalysis();
  }

  Future<void> _startAnalysis() async {
    if (widget.fens.length < 2) { setState(() => _done = true); return; }
    setState(() => _analyzing = true);

    // Evaluate every position sequentially (Stockfish is single-threaded anyway)
    for (int i = 0; i < widget.fens.length; i++) {
      if (!mounted) return;
      // Use a mid-strength analysis (skill 20, 600ms per position)
      final result = await StockfishService().getBestMove(widget.fens[i], 8);
      final score = StockfishService().latestScore;
      if (mounted) {
        setState(() {
          _evals[i] = score ?? 0;
          _analyzed = i + 1;
        });
      }
      // Small delay to avoid hammering the engine
      await Future.delayed(const Duration(milliseconds: 50));
    }

    if (!mounted) return;
    _buildReviews();
    setState(() { _analyzing = false; _done = true; });
  }

  void _buildReviews() {
    final reviews = <MoveReview>[];
    for (int i = 0; i < widget.moves.length; i++) {
      final evBefore = _evals[i] ?? 0;
      final evAfter  = _evals[i + 1] ?? 0;
      final isWhite  = i % 2 == 0;

      // Drop from moving player's perspective
      final drop = isWhite
          ? evBefore - evAfter  // white wants high score
          : evAfter - evBefore; // black wants low score

      MoveQuality q;
      if (drop < _threshBrilliant) {
        q = MoveQuality.brilliant;
      } else if (drop <= _threshGood) {
        q = MoveQuality.good;
      } else if (drop <= _threshInaccuracy) {
        q = MoveQuality.inaccuracy;
      } else if (drop <= _threshMistake) {
        q = MoveQuality.mistake;
      } else {
        q = MoveQuality.blunder;
      }

      reviews.add(MoveReview(
        index: i,
        san: widget.moves[i],
        quality: q,
        evalBefore: evBefore,
        evalAfter: evAfter,
      ));
    }
    _reviews = reviews;
  }

  // ── Summary counts ──────────────────────────────────────────────────────────

  Map<MoveQuality, int> _countFor(bool white) {
    final counts = <MoveQuality, int>{};
    for (final r in _reviews) {
      if (r.isWhiteMove == white) {
        counts[r.quality] = (counts[r.quality] ?? 0) + 1;
      }
    }
    return counts;
  }

  // ── UI ──────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final game = ch.Chess.fromFEN(
        _viewIndex < widget.fens.length ? widget.fens[_viewIndex] : widget.fens.last);

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Разбор партии'),
        actions: [
          if (_analyzing)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  'Анализ $_analyzed/${widget.fens.length}...',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Board
          AspectRatio(
            aspectRatio: 1,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: ChessBoardWidget(
                game: game,
                onTap: (_) {},
                flipped: !widget.playerIsWhite,
              ),
            ),
          ),

          // Move navigator
          _MoveNavigator(
            viewIndex: _viewIndex,
            total: widget.fens.length,
            onChanged: (i) => setState(() => _viewIndex = i),
          ),

          // Progress bar while analyzing
          if (_analyzing)
            LinearProgressIndicator(
              value: _analyzed / widget.fens.length,
              backgroundColor: Colors.white12,
              color: const Color(0xFF4CAF50),
            ),

          // Content
          Expanded(
            child: _done
                ? _ReviewContent(
                    reviews: _reviews,
                    viewIndex: _viewIndex,
                    playerIsWhite: widget.playerIsWhite,
                    isVsAI: widget.isVsAI,
                    countFor: _countFor,
                    onMoveTap: (i) => setState(() => _viewIndex = i + 1),
                  )
                : _analyzing
                    ? _LoadingPlaceholder(analyzed: _analyzed, total: widget.fens.length)
                    : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

// ── Move navigator ────────────────────────────────────────────────────────────

class _MoveNavigator extends StatelessWidget {
  final int viewIndex;
  final int total;
  final void Function(int) onChanged;

  const _MoveNavigator({
    required this.viewIndex,
    required this.total,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.first_page, color: Colors.white54),
          onPressed: viewIndex > 0 ? () => onChanged(0) : null,
        ),
        IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.white54),
          onPressed: viewIndex > 0 ? () => onChanged(viewIndex - 1) : null,
        ),
        Text(
          viewIndex == 0 ? 'Начало' : 'Ход ${(viewIndex + 1) ~/ 2}${viewIndex % 2 == 1 ? "" : "..."}',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right, color: Colors.white54),
          onPressed: viewIndex < total - 1 ? () => onChanged(viewIndex + 1) : null,
        ),
        IconButton(
          icon: const Icon(Icons.last_page, color: Colors.white54),
          onPressed: viewIndex < total - 1 ? () => onChanged(total - 1) : null,
        ),
      ],
    );
  }
}

// ── Loading placeholder ───────────────────────────────────────────────────────

class _LoadingPlaceholder extends StatelessWidget {
  final int analyzed;
  final int total;
  const _LoadingPlaceholder({required this.analyzed, required this.total});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: Color(0xFF4CAF50)),
          const SizedBox(height: 16),
          Text(
            'Анализируем ходы...\n$analyzed из $total',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

// ── Review content ────────────────────────────────────────────────────────────

class _ReviewContent extends StatelessWidget {
  final List<MoveReview> reviews;
  final int viewIndex;
  final bool playerIsWhite;
  final bool isVsAI;
  final Map<MoveQuality, int> Function(bool) countFor;
  final void Function(int) onMoveTap;

  const _ReviewContent({
    required this.reviews,
    required this.viewIndex,
    required this.playerIsWhite,
    required this.isVsAI,
    required this.countFor,
    required this.onMoveTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      children: [
        // Summary cards
        if (isVsAI) ...[
          _SummaryRow(
            label: 'Вы (${playerIsWhite ? "Белые" : "Чёрные"})',
            counts: countFor(playerIsWhite),
          ),
          const SizedBox(height: 4),
          _SummaryRow(
            label: 'ИИ (${playerIsWhite ? "Чёрные" : "Белые"})',
            counts: countFor(!playerIsWhite),
          ),
        ] else ...[
          _SummaryRow(label: 'Белые', counts: countFor(true)),
          const SizedBox(height: 4),
          _SummaryRow(label: 'Чёрные', counts: countFor(false)),
        ],
        const SizedBox(height: 12),
        const Text('Все ходы',
            style: TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 6),
        // Move list
        ...reviews.map((r) {
          final isActive = viewIndex == r.index + 1;
          return _MoveRow(
            review: r,
            isActive: isActive,
            onTap: () => onMoveTap(r.index),
          );
        }),
      ],
    );
  }
}

// ── Summary row ───────────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final String label;
  final Map<MoveQuality, int> counts;

  const _SummaryRow({required this.label, required this.counts});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
          for (final q in MoveQuality.values)
            if ((counts[q] ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Row(
                  children: [
                    Text(q.symbol,
                        style: TextStyle(
                            color: q.color,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(width: 2),
                    Text('${counts[q]}',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// ── Move row ──────────────────────────────────────────────────────────────────

class _MoveRow extends StatelessWidget {
  final MoveReview review;
  final bool isActive;
  final VoidCallback onTap;

  const _MoveRow({
    required this.review,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = review;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: isActive ? Colors.white30 : Colors.transparent),
        ),
        child: Row(
          children: [
            // Move number
            SizedBox(
              width: 36,
              child: Text(
                '${r.moveNumber}${r.isWhiteMove ? "." : "..."}',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ),
            // SAN
            Text(
              r.san,
              style: const TextStyle(
                  color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 6),
            // Quality badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: r.quality.color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: r.quality.color.withValues(alpha: 0.5)),
              ),
              child: Text(
                '${r.quality.symbol} ${r.quality.label}',
                style: TextStyle(
                    color: r.quality.color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const Spacer(),
            // Eval delta
            Text(
              _evalText(r),
              style: TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                  fontFamily: 'monospace'),
            ),
          ],
        ),
      ),
    );
  }

  String _evalText(MoveReview r) {
    final v = r.evalAfter;
    if (v.abs() > 9000) return v > 0 ? '+M' : '-M';
    final s = (v / 100).toStringAsFixed(1);
    return v >= 0 ? '+$s' : s;
  }
}
