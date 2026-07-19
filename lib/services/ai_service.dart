import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/foundation.dart';

class ChessAI {
  static Future<Map<String, String>?> getBestMove(String fen, int level) {
    return compute(_computeMove, {'fen': fen, 'level': level});
  }
}

// Depth per level — kept low for mobile speed
const _depths = [1, 1, 2, 2, 2, 3, 3, 3];

Map<String, String>? _computeMove(Map<String, dynamic> args) {
  final fen = args['fen'] as String;
  final level = args['level'] as int;
  final depth = _depths[(level - 1).clamp(0, 7)];

  final game = ch.Chess.fromFEN(fen);
  final moves = game.generate_moves();
  if (moves.isEmpty) return null;

  // Level 1-2: mostly random
  if (level == 1 || (level == 2 && Random().nextDouble() < 0.6)) {
    return _fmt(moves[Random().nextInt(moves.length)]);
  }

  _sortMoves(moves);

  final isWhite = game.turn == ch.Color.WHITE;
  ch.Move? bestMove;
  int bestScore = isWhite ? -999999 : 999999;

  for (final move in moves) {
    game.make_move(move);
    final score = _ab(game, depth - 1, -999999, 999999, !isWhite);
    game.undo_move();

    if ((isWhite && score > bestScore) || (!isWhite && score < bestScore)) {
      bestScore = score;
      bestMove = move;
    }
  }

  return _fmt(bestMove ?? moves.first);
}

int _ab(ch.Chess game, int depth, int alpha, int beta, bool maximizing) {
  if (depth == 0 || game.game_over) return _eval(game);

  final moves = game.generate_moves();
  if (moves.isEmpty) return _eval(game);
  _sortMoves(moves);

  if (maximizing) {
    int best = -999999;
    for (final m in moves) {
      game.make_move(m);
      final s = _ab(game, depth - 1, alpha, beta, false);
      game.undo_move();
      if (s > best) best = s;
      if (best > alpha) alpha = best;
      if (beta <= alpha) break;
    }
    return best;
  } else {
    int best = 999999;
    for (final m in moves) {
      game.make_move(m);
      final s = _ab(game, depth - 1, alpha, beta, true);
      game.undo_move();
      if (s < best) best = s;
      if (best < beta) beta = best;
      if (beta <= alpha) break;
    }
    return best;
  }
}

void _sortMoves(List<ch.Move> moves) {
  moves.sort((a, b) => _mvvLva(b) - _mvvLva(a));
}

// Most Valuable Victim - Least Valuable Attacker
int _mvvLva(ch.Move m) {
  if (m.captured == null) return 0;
  return _pieceVal[m.captured!.shift] * 10 - _pieceVal[m.piece.shift];
}

// Indexed by PieceType.shift: PAWN=0, KNIGHT=1, BISHOP=2, ROOK=3, QUEEN=4, KING=5
const _pieceVal = [100, 320, 330, 500, 900, 20000];

int _eval(ch.Chess game) {
  if (game.in_checkmate) return game.turn == ch.Color.WHITE ? -100000 : 100000;
  if (game.in_draw) return 0;

  int score = 0;
  for (final sq in ch.Chess.SQUARES.keys) {
    final p = game.get(sq);
    if (p != null) {
      final v = _pieceVal[p.type.shift];
      score += p.color == ch.Color.WHITE ? v : -v;
    }
  }
  return score;
}

Map<String, String> _fmt(ch.Move m) {
  final map = <String, String>{'from': m.fromAlgebraic, 'to': m.toAlgebraic};
  if (m.promotion != null) map['promotion'] = m.promotion!.name;
  return map;
}
