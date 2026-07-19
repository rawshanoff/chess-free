import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chess/chess.dart' as ch;
import '../models/game_model.dart';
import '../services/puzzle_service.dart';
import '../widgets/chess_board.dart';

class PuzzleListScreen extends StatelessWidget {
  /// Global indices into [PuzzleService.puzzles] to show. Null = show all.
  final List<int>? indices;
  /// When true, this screen pops with `true` as soon as the user solves any
  /// puzzle from the (filtered) list — used by the campaign to detect real
  /// completion instead of just "the user navigated back".
  final bool completionMode;
  final String? title;

  const PuzzleListScreen({super.key, this.indices, this.completionMode = false, this.title});

  @override
  Widget build(BuildContext context) {
    final shownIndices = indices ?? List.generate(PuzzleService.puzzles.length, (i) => i);
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: Text(title ?? 'Тактические задачи'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: shownIndices.length,
        itemBuilder: (context, i) {
          final globalIndex = shownIndices[i];
          final puzzle = PuzzleService.puzzles[globalIndex];
          return _PuzzleCard(
            index: i,
            puzzle: puzzle,
            onTap: () async {
              context.read<GameModel>().startPuzzle(globalIndex);
              final solved = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => PuzzleGameScreen(popResultOnSolve: completionMode),
                ),
              );
              if (completionMode && solved == true && context.mounted) {
                Navigator.pop(context, true);
              }
            },
          );
        },
      ),
    );
  }
}

class _PuzzleCard extends StatelessWidget {
  final int index;
  final Puzzle puzzle;
  final VoidCallback onTap;

  const _PuzzleCard({required this.index, required this.puzzle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF16213E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF6A1B9A).withOpacity(0.7),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    puzzle.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    puzzle.description,
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white30, size: 16),
          ],
        ),
      ),
    );
  }
}

class PuzzleGameScreen extends StatelessWidget {
  final bool popResultOnSolve;
  const PuzzleGameScreen({super.key, this.popResultOnSolve = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: Consumer<GameModel>(
          builder: (_, model, __) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(model.currentPuzzle.title, style: const TextStyle(fontSize: 15)),
              Text(
                '${model.puzzleIndex + 1} / ${model.puzzleCount}',
                style: const TextStyle(fontSize: 12, color: Colors.white54),
              ),
            ],
          ),
        ),
        actions: [
          Consumer<GameModel>(
            builder: (_, model, __) => IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Попробовать снова',
              onPressed: model.retryPuzzle,
            ),
          ),
        ],
      ),
      body: Consumer<GameModel>(
        builder: (context, model, _) {
          return Column(
            children: [
              _PuzzleHeader(model: model),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChessBoardWidget(
                        game: model.chess,
                        onTap: model.onSquareTap,
                        selectedSquare: model.selectedSquare,
                        legalTargets: model.legalTargets,
                        flipped: model.boardFlipped,
                        lastFrom: model.lastFrom,
                        lastTo: model.lastTo,
                      ),
                    ),
                  ),
                ),
              ),
              _PuzzleControls(model: model, popResultOnSolve: popResultOnSolve),
            ],
          );
        },
      ),
    );
  }
}

class _PuzzleHeader extends StatelessWidget {
  final GameModel model;

  const _PuzzleHeader({required this.model});

  @override
  Widget build(BuildContext context) {
    final side = model.chess.turn == ch.Color.WHITE ? 'Белые' : 'Чёрные';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      color: const Color(0xFF16213E),
      child: Column(
        children: [
          Text(
            model.currentPuzzle.description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            '$side делают ход',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFFC107),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PuzzleControls extends StatelessWidget {
  final GameModel model;
  final bool popResultOnSolve;

  const _PuzzleControls({required this.model, this.popResultOnSolve = false});

  @override
  Widget build(BuildContext context) {
    if (model.puzzleSolved) {
      return _ResultPanel(
        icon: '🎉',
        title: 'Отлично! Задача решена!',
        color: const Color(0xFF2E7D32),
        children: [
          ElevatedButton.icon(
            icon: const Text('→'),
            label: const Text('Следующая задача'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: model.puzzleIndex < model.puzzleCount - 1
                ? () => model.nextPuzzle()
                : null,
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.list, size: 18),
            label: const Text('К списку'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white70,
              side: const BorderSide(color: Colors.white30),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(context, popResultOnSolve ? true : null),
          ),
        ],
      );
    }

    if (model.puzzleFailed) {
      return _ResultPanel(
        icon: '❌',
        title: 'Неверный ход. Попробуйте ещё раз!',
        color: const Color(0xFF7B1818),
        children: [
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Попробовать снова'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: model.retryPuzzle,
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      color: const Color(0xFF0F0E17),
      child: const Text(
        'Найдите лучший ход',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white54, fontSize: 14),
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  final String icon;
  final String title;
  final Color color;
  final List<Widget> children;

  const _ResultPanel({
    required this.icon,
    required this.title,
    required this.color,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: color.withOpacity(0.85),
      child: Column(
        children: [
          Text('$icon $title',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: children,
          ),
        ],
      ),
    );
  }
}
