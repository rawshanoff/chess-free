import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as ch;
import 'package:flutter_svg/flutter_svg.dart';
import '../models/game_model.dart' show PieceTheme, PieceRender;
// ignore_for_file: unrelated_type_equality_checks

const _selectedColor = Color(0xFFF6F669);
const _checkColor = Color(0xFFFF4444);

class ChessBoardWidget extends StatefulWidget {
  final ch.Chess game;
  final String? selectedSquare;
  final List<String> legalTargets;
  final bool flipped;
  final String? lastFrom;
  final String? lastTo;
  final String? hintFrom;
  final String? hintTo;
  final String? arrowFrom;   // AI thinking preview arrow
  final String? arrowTo;
  final Color lightSquare;
  final Color darkSquare;
  final PieceTheme pieceTheme;
  final Function(String) onTap;

  const ChessBoardWidget({
    super.key,
    required this.game,
    required this.onTap,
    this.selectedSquare,
    this.legalTargets = const [],
    this.flipped = false,
    this.lastFrom,
    this.lastTo,
    this.hintFrom,
    this.hintTo,
    this.arrowFrom,
    this.arrowTo,
    this.lightSquare = const Color(0xFFEEEED2),
    this.darkSquare = const Color(0xFF769656),
    this.pieceTheme = PieceTheme.cburnett,
  });

  @override
  State<ChessBoardWidget> createState() => _ChessBoardWidgetState();
}

class _ChessBoardWidgetState extends State<ChessBoardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  ch.Piece? _animPiece;
  String? _animFrom;
  String? _animTo;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
    );
    _ctrl.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(ChessBoardWidget old) {
    super.didUpdateWidget(old);
    if (widget.lastFrom != null &&
        widget.lastTo != null &&
        (widget.lastFrom != old.lastFrom || widget.lastTo != old.lastTo)) {
      // Capture the piece now at the destination (move already applied to game)
      final piece = widget.game.get(widget.lastTo!);
      if (piece != null) {
        _animPiece = piece;
        _animFrom = widget.lastFrom;
        _animTo = widget.lastTo;
        _ctrl.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool get _animating => _ctrl.isAnimating;

  Offset _squareTopLeft(String sq, double squareSize) {
    final file = sq.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final rank = int.parse(sq[1]);
    final col = widget.flipped ? 7 - file : file;
    final row = widget.flipped ? rank - 1 : 8 - rank;
    return Offset(col * squareSize, row * squareSize);
  }

  String _squareAt(int row, int col) {
    final rank = widget.flipped ? row + 1 : 8 - row;
    final fileIdx = widget.flipped ? 7 - col : col;
    return '${'abcdefgh'[fileIdx]}$rank';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.maxWidth.clamp(0.0, constraints.maxHeight);
      final sq = size / 8;

      // Interpolated position of the flying piece
      Offset? animPos;
      if (_animating && _animFrom != null && _animTo != null) {
        final fromOff = _squareTopLeft(_animFrom!, sq);
        final toOff = _squareTopLeft(_animTo!, sq);
        final t = Curves.easeOut.transform(_ctrl.value);
        animPos = Offset(
          lerpDouble(fromOff.dx, toOff.dx, t)!,
          lerpDouble(fromOff.dy, toOff.dy, t)!,
        );
      }

      // Build combined foreground painter for arrows (no widget layer = no gesture block)
      final List<_HintArrowPainter> arrows = [
        if (widget.arrowFrom != null && widget.arrowTo != null)
          _HintArrowPainter(
            from: widget.arrowFrom!,
            to: widget.arrowTo!,
            squareSize: sq,
            flipped: widget.flipped,
            color: const Color(0xAA4CAF50),
          ),
        if (widget.hintFrom != null && widget.hintTo != null)
          _HintArrowPainter(
            from: widget.hintFrom!,
            to: widget.hintTo!,
            squareSize: sq,
            flipped: widget.flipped,
          ),
      ];

      return CustomPaint(
        foregroundPainter: arrows.isNotEmpty ? _MultiArrowPainter(arrows) : null,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            children: [
              // Board squares
              for (int row = 0; row < 8; row++)
                for (int col = 0; col < 8; col++)
                  Positioned(
                    left: col * sq,
                    top: row * sq,
                    child: _SquareWidget(
                      square: _squareAt(row, col),
                      isLight: (row + col) % 2 == 0,
                      size: sq,
                      lightColor: widget.lightSquare,
                      darkColor: widget.darkSquare,
                      pieceTheme: widget.pieceTheme,
                      // Hide piece on destination while animation plays
                      piece: (_animating && _squareAt(row, col) == _animTo)
                          ? null
                          : widget.game.get(_squareAt(row, col)),
                      isSelected: _squareAt(row, col) == widget.selectedSquare,
                      isLegalTarget:
                          widget.legalTargets.contains(_squareAt(row, col)),
                      isLastMove: _squareAt(row, col) == widget.lastFrom ||
                          _squareAt(row, col) == widget.lastTo,
                      isInCheck: widget.game.in_check &&
                          widget.game.get(_squareAt(row, col)) != null &&
                          widget.game.get(_squareAt(row, col))!.type ==
                              ch.PieceType.KING &&
                          widget.game.get(_squareAt(row, col))!.color ==
                              widget.game.turn,
                      onTap: () => widget.onTap(_squareAt(row, col)),
                    ),
                  ),

              // Animated piece overlay
              if (animPos != null && _animPiece != null)
                Positioned(
                  left: animPos.dx,
                  top: animPos.dy,
                  child: SizedBox(
                    width: sq,
                    height: sq,
                    child: _PieceWidget(
                      piece: _animPiece!, size: sq,
                      pieceTheme: widget.pieceTheme,
                    ),
                  ),
                ),

              // Rank labels (1-8)
              for (int row = 0; row < 8; row++)
                Positioned(
                  left: 2,
                  top: row * sq + 2,
                  child: Text(
                    widget.flipped ? '${row + 1}' : '${8 - row}',
                    style: TextStyle(
                      fontSize: sq * 0.18,
                      color: row % 2 == 0 ? widget.darkSquare : widget.lightSquare,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

              // File labels (a-h)
              for (int col = 0; col < 8; col++)
                Positioned(
                  left: col * sq + sq - sq * 0.22,
                  top: size - sq * 0.22,
                  child: Text(
                    widget.flipped ? '${'hgfedcba'[col]}' : '${'abcdefgh'[col]}',
                    style: TextStyle(
                      fontSize: sq * 0.18,
                      color: col % 2 == 0 ? widget.lightSquare : widget.darkSquare,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

// ── Square ────────────────────────────────────────────────────────────────────

class _SquareWidget extends StatelessWidget {
  final String square;
  final bool isLight;
  final double size;
  final Color lightColor;
  final Color darkColor;
  final PieceTheme pieceTheme;
  final ch.Piece? piece;
  final bool isSelected;
  final bool isLegalTarget;
  final bool isLastMove;
  final bool isInCheck;
  final VoidCallback onTap;

  const _SquareWidget({
    required this.square,
    required this.isLight,
    required this.size,
    required this.lightColor,
    required this.darkColor,
    required this.pieceTheme,
    required this.piece,
    required this.isSelected,
    required this.isLegalTarget,
    required this.isLastMove,
    required this.isInCheck,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Last-move highlight: blend the theme color with yellow tint
    final lastMoveLight = Color.lerp(lightColor, const Color(0xFFF6F669), 0.45)!;
    final lastMoveDark  = Color.lerp(darkColor,  const Color(0xFFF6F669), 0.35)!;

    Color bg;
    if (isSelected) {
      bg = _selectedColor;
    } else if (isLastMove) {
      bg = isLight ? lastMoveLight : lastMoveDark;
    } else if (isInCheck) {
      bg = _checkColor;
    } else {
      bg = isLight ? lightColor : darkColor;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        color: bg,
        child: Stack(
          children: [
            if (isLegalTarget && piece == null)
              Center(
                child: Container(
                  width: size * 0.32,
                  height: size * 0.32,
                  decoration: const BoxDecoration(
                    color: Color(0x44000000),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (isLegalTarget && piece != null)
              Positioned.fill(
                child: CustomPaint(painter: _CapturePainter()),
              ),
            if (piece != null)
              Center(child: _PieceWidget(piece: piece!, size: size, pieceTheme: pieceTheme)),
          ],
        ),
      ),
    );
  }
}

class _CapturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x44000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09;
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width / 2 - paint.strokeWidth / 2,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Arrow painters ────────────────────────────────────────────────────────────

class _MultiArrowPainter extends CustomPainter {
  final List<_HintArrowPainter> painters;
  const _MultiArrowPainter(this.painters);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in painters) {
      p.paint(canvas, size);
    }
  }

  @override
  bool shouldRepaint(_MultiArrowPainter old) => true;

  @override
  bool hitTest(Offset position) => false; // never intercept gestures
}

class _HintArrowPainter extends CustomPainter {
  final String from;
  final String to;
  final double squareSize;
  final bool flipped;
  final Color color;

  const _HintArrowPainter({
    required this.from,
    required this.to,
    required this.squareSize,
    required this.flipped,
    this.color = const Color(0xCCF6C90E),
  });

  Offset _center(String sq) {
    final file = sq.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final rank = int.parse(sq[1]);
    final col = flipped ? 7 - file : file;
    final row = flipped ? rank - 1 : 8 - rank;
    return Offset(
      col * squareSize + squareSize / 2,
      row * squareSize + squareSize / 2,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final src = _center(from);
    final dst = _center(to);

    final dx = dst.dx - src.dx;
    final dy = dst.dy - src.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    final nx = dx / len;
    final ny = dy / len;

    final strokeW = squareSize * 0.18;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final shaftStart =
        Offset(src.dx + nx * squareSize * 0.32, src.dy + ny * squareSize * 0.32);
    final shaftEnd =
        Offset(dst.dx - nx * squareSize * 0.28, dst.dy - ny * squareSize * 0.28);
    canvas.drawLine(shaftStart, shaftEnd, paint);

    final headSize = squareSize * 0.36;
    final angle = math.atan2(dy, dx);
    const spreadAngle = 0.42;
    final arrowPath = Path()
      ..moveTo(dst.dx, dst.dy)
      ..lineTo(
        dst.dx - headSize * math.cos(angle - spreadAngle),
        dst.dy - headSize * math.sin(angle - spreadAngle),
      )
      ..lineTo(
        dst.dx - headSize * math.cos(angle + spreadAngle),
        dst.dy - headSize * math.sin(angle + spreadAngle),
      )
      ..close();
    canvas.drawPath(arrowPath, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HintArrowPainter old) =>
      old.from != from || old.to != to || old.flipped != flipped || old.color != color;
}

// ── Piece ─────────────────────────────────────────────────────────────────────

class _PieceWidget extends StatelessWidget {
  final ch.Piece piece;
  final double size;
  final PieceTheme pieceTheme;

  const _PieceWidget({
    required this.piece,
    required this.size,
    required this.pieceTheme,
  });

  static const _unicodeWhite = {
    'k': '♔', 'q': '♕', 'r': '♖', 'b': '♗', 'n': '♘', 'p': '♙',
  };
  static const _unicodeBlack = {
    'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟',
  };

  String _pieceCode() {
    final color = piece.color == ch.Color.WHITE ? 'w' : 'b';
    final type = piece.type.name.toUpperCase(); // 'P','N','B','R','Q','K'
    return '$color$type';
  }

  @override
  Widget build(BuildContext context) {
    final isWhite = piece.color == ch.Color.WHITE;
    final type = piece.type.name; // 'p','n','b','r','q','k'

    if (pieceTheme.render == PieceRender.unicode) {
      final symbol = isWhite
          ? _unicodeWhite[type] ?? '?'
          : _unicodeBlack[type] ?? '?';
      return Center(
        child: Text(
          symbol,
          style: TextStyle(
            fontSize: size * 0.72,
            color: isWhite ? Colors.white : const Color(0xFF111111),
            shadows: [
              Shadow(
                color: isWhite ? Colors.black87 : Colors.white70,
                blurRadius: 3,
                offset: const Offset(1, 1),
              ),
            ],
          ),
        ),
      );
    }

    // SVG piece
    final path = pieceTheme.svgPath(_pieceCode());
    if (path == null) return const SizedBox.shrink();
    return SvgPicture.asset(path, width: size, height: size);
  }
}
