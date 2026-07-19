import 'package:flutter/material.dart';
import '../models/game_model.dart' show PieceStyle;

/// Draws a chess piece on a 100×100 canvas.
class ChessPiecePainter extends CustomPainter {
  final String pieceType; // 'p','n','b','r','q','k'
  final bool isWhite;
  final PieceStyle style;

  const ChessPiecePainter({
    required this.pieceType,
    required this.isWhite,
    this.style = PieceStyle.classic,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    switch (style) {
      case PieceStyle.classic: _drawClassic(canvas);
      case PieceStyle.modern:  _drawModern(canvas);
      case PieceStyle.wood:    _drawWood(canvas);
      case PieceStyle.outline: _drawOutline(canvas);
      case PieceStyle.unicode: {}
    }
    canvas.restore();
  }

  // ── helpers ─────────────────────────────────────────────────────────────────

  void _fs(Canvas c, Path p, Paint f, Paint s) {
    c.drawPath(p, f);
    c.drawPath(p, s);
  }

  void _circ(Canvas c, double x, double y, double r, Paint f, Paint s) {
    c.drawCircle(Offset(x, y), r, f);
    c.drawCircle(Offset(x, y), r, s);
  }

  Paint _fill(Color col) => Paint()..color = col..style = PaintingStyle.fill;
  Paint _stroke(Color col, double w) => Paint()
    ..color = col..style = PaintingStyle.stroke
    ..strokeWidth = w..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round;

  // ── CLASSIC ──────────────────────────────────────────────────────────────────
  // Detailed Staunton-inspired shapes (original style, polished)

  void _drawClassic(Canvas canvas) {
    final fc = isWhite ? const Color(0xFFF0D9B5) : const Color(0xFF202020);
    final sc = isWhite ? const Color(0xFF2C2C2C) : const Color(0xFFCCCCCC);
    final ac = isWhite ? const Color(0xFF2C2C2C) : const Color(0xFFF0D9B5);
    final f = _fill(fc);
    final s = _stroke(sc, 2.5);
    final a = _fill(ac);
    switch (pieceType) {
      case 'p': _cPawn(canvas, f, s);
      case 'r': _cRook(canvas, f, s);
      case 'n': _cKnight(canvas, f, s, a);
      case 'b': _cBishop(canvas, f, s, a);
      case 'q': _cQueen(canvas, f, s);
      case 'k': _cKing(canvas, f, s);
    }
  }

  void _cPawn(Canvas c, Paint f, Paint s) {
    _fs(c, Path()..addOval(const Rect.fromLTWH(19, 82, 62, 13)), f, s);
    _fs(c, Path()..addRect(const Rect.fromLTWH(43, 66, 14, 18)), f, s);
    _fs(c, Path()..addOval(const Rect.fromLTWH(28, 32, 44, 44)), f, s);
  }

  void _cRook(Canvas c, Paint f, Paint s) {
    _fs(c, Path()..addOval(const Rect.fromLTWH(16, 82, 68, 13)), f, s);
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(22, 38, 56, 46), const Radius.circular(2))), f, s);
    _fs(c, Path()
      ..addRect(const Rect.fromLTWH(22, 18, 15, 22))
      ..addRect(const Rect.fromLTWH(42, 18, 16, 22))
      ..addRect(const Rect.fromLTWH(63, 18, 15, 22)), f, s);
  }

  void _cBishop(Canvas c, Paint f, Paint s, Paint a) {
    _fs(c, Path()..addOval(const Rect.fromLTWH(18, 82, 64, 13)), f, s);
    _fs(c, Path()..addOval(const Rect.fromLTWH(28, 46, 44, 36)), f, s);
    _fs(c, Path()..moveTo(50, 12)..lineTo(65, 46)..lineTo(35, 46)..close(), f, s);
    _circ(c, 50, 13, 7, f, s);
    c.drawCircle(const Offset(50, 13), 3, a);
    _fs(c, Path()..addRect(const Rect.fromLTWH(32, 46, 36, 6)), f, s);
  }

  void _cKnight(Canvas c, Paint f, Paint s, Paint a) {
    _fs(c, Path()..addOval(const Rect.fromLTWH(16, 82, 68, 13)), f, s);
    final p = Path()
      ..moveTo(24, 84)..lineTo(24, 60)
      ..cubicTo(20, 50, 22, 40, 30, 32)
      ..cubicTo(34, 24, 42, 16, 54, 14)
      ..cubicTo(64, 11, 75, 18, 77, 30)
      ..cubicTo(78, 38, 72, 44, 66, 46)
      ..lineTo(76, 52)..cubicTo(70, 58, 60, 54, 56, 48)
      ..cubicTo(53, 62, 56, 74, 60, 84)..close();
    _fs(c, p, f, s);
    c.drawCircle(const Offset(65, 26), 5, a);
    c.drawLine(const Offset(34, 44), const Offset(46, 24),
        Paint()..color = a.color.withValues(alpha: 0.45)
          ..strokeWidth = 2.0..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
  }

  void _cQueen(Canvas c, Paint f, Paint s) {
    _fs(c, Path()..addOval(const Rect.fromLTWH(13, 82, 74, 13)), f, s);
    _fs(c, Path()
      ..moveTo(24, 82)..lineTo(76, 82)
      ..cubicTo(68, 64, 65, 55, 63, 40)..lineTo(37, 40)
      ..cubicTo(35, 55, 32, 64, 24, 82)..close(), f, s);
    _fs(c, Path()..addRect(const Rect.fromLTWH(34, 33, 32, 9)), f, s);
    _fs(c, Path()
      ..moveTo(34, 33)..lineTo(34, 16)..lineTo(42, 30)
      ..lineTo(50, 10)..lineTo(58, 30)..lineTo(66, 16)
      ..lineTo(66, 33)..close(), f, s);
    _circ(c, 34, 14, 5.5, f, s);
    _circ(c, 50,  8, 5.5, f, s);
    _circ(c, 66, 14, 5.5, f, s);
  }

  void _cKing(Canvas c, Paint f, Paint s) {
    _fs(c, Path()..addOval(const Rect.fromLTWH(13, 82, 74, 13)), f, s);
    _fs(c, Path()
      ..moveTo(26, 82)..lineTo(74, 82)
      ..cubicTo(66, 64, 63, 55, 62, 42)..lineTo(38, 42)
      ..cubicTo(37, 55, 34, 64, 26, 82)..close(), f, s);
    _fs(c, Path()..addRect(const Rect.fromLTWH(35, 36, 30, 8)), f, s);
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(45, 8, 10, 30), const Radius.circular(2))), f, s);
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(33, 16, 34, 10), const Radius.circular(2))), f, s);
  }

  // ── MODERN ───────────────────────────────────────────────────────────────────
  // Flat clean design inspired by Chess.com Neo style.
  // Crisp silhouettes, smooth curves, minimal detail.

  void _drawModern(Canvas canvas) {
    final fc = isWhite ? const Color(0xFFF5F5F0) : const Color(0xFF2E2E2E);
    final sc = isWhite ? const Color(0xFF555555) : const Color(0xFFAAAAAA);
    final f = _fill(fc);
    final s = _stroke(sc, 2.0);
    final a = _fill(isWhite ? const Color(0xFF444444) : const Color(0xFFCCCCCC));
    switch (pieceType) {
      case 'p': _moPawn(canvas, f, s);
      case 'r': _moRook(canvas, f, s);
      case 'n': _moKnight(canvas, f, s, a);
      case 'b': _moBishop(canvas, f, s, a);
      case 'q': _moQueen(canvas, f, s);
      case 'k': _moKing(canvas, f, s);
    }
  }

  void _moPawn(Canvas c, Paint f, Paint s) {
    // Wide flat base
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 82, 68, 14), const Radius.circular(7))), f, s);
    // Tapered stem
    _fs(c, Path()
      ..moveTo(37, 82)..lineTo(43, 64)..lineTo(57, 64)..lineTo(63, 82)..close(), f, s);
    // Round ball head
    _fs(c, Path()..addOval(const Rect.fromLTWH(30, 30, 40, 40)), f, s);
  }

  void _moRook(Canvas c, Paint f, Paint s) {
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(14, 82, 72, 14), const Radius.circular(7))), f, s);
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(24, 44, 52, 40), const Radius.circular(4))), f, s);
    // Platform connecting battlements
    _fs(c, Path()..addRect(const Rect.fromLTWH(22, 38, 56, 8)), f, s);
    // 3 battlements
    _fs(c, Path()
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 16, 16, 24), const Radius.circular(3)))
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(42, 16, 16, 24), const Radius.circular(3)))
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(62, 16, 16, 24), const Radius.circular(3))), f, s);
  }

  void _moKnight(Canvas c, Paint f, Paint s, Paint a) {
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(14, 82, 72, 14), const Radius.circular(7))), f, s);
    // Horse head silhouette — proper profile facing right
    final p = Path()
      ..moveTo(20, 84)
      ..lineTo(20, 60)
      ..cubicTo(16, 50, 18, 38, 28, 28)  // neck curves up-left
      ..cubicTo(32, 20, 42, 12, 54, 12)  // top of head
      ..cubicTo(66, 11, 78, 18, 78, 30)  // ear top
      ..cubicTo(78, 40, 70, 46, 62, 46)  // behind ear
      ..lineTo(74, 54)                    // jaw protrudes right
      ..cubicTo(68, 60, 58, 58, 54, 50)  // under jaw
      ..cubicTo(52, 64, 54, 76, 58, 84)  // body down
      ..close();
    _fs(c, p, f, s);
    // Eye
    c.drawCircle(const Offset(67, 26), 5, a);
    // Nostril
    c.drawCircle(const Offset(73, 46), 3,
        Paint()..color = a.color.withValues(alpha: 0.6)..style = PaintingStyle.fill);
    // Mane line
    c.drawLine(const Offset(30, 42), const Offset(44, 20),
        Paint()..color = a.color.withValues(alpha: 0.4)
          ..strokeWidth = 2.5..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
  }

  void _moBishop(Canvas c, Paint f, Paint s, Paint a) {
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 82, 68, 14), const Radius.circular(7))), f, s);
    // Body
    _fs(c, Path()..addOval(const Rect.fromLTWH(26, 50, 48, 36)), f, s);
    // Collar band
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 46, 40, 8), const Radius.circular(4))), f, s);
    // Narrow neck
    _fs(c, Path()
      ..moveTo(42, 46)..cubicTo(40, 36, 42, 26, 50, 22)
      ..cubicTo(58, 26, 60, 36, 58, 46)..close(), f, s);
    // Ball on top
    _circ(c, 50, 18, 10, f, s);
    // Dot in ball
    c.drawCircle(const Offset(50, 16), 3.5, a);
  }

  void _moQueen(Canvas c, Paint f, Paint s) {
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 82, 76, 14), const Radius.circular(7))), f, s);
    // Body
    _fs(c, Path()
      ..moveTo(20, 82)..lineTo(80, 82)
      ..cubicTo(72, 62, 68, 52, 66, 40)..lineTo(34, 40)
      ..cubicTo(32, 52, 28, 62, 20, 82)..close(), f, s);
    // Crown collar
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 32, 40, 10), const Radius.circular(5))), f, s);
    // Crown spikes (5 points)
    _fs(c, Path()
      ..moveTo(30, 32)..lineTo(32, 14)..lineTo(39, 28)
      ..lineTo(44, 10)..lineTo(50, 26)
      ..lineTo(56, 10)..lineTo(61, 28)
      ..lineTo(68, 14)..lineTo(70, 32)..close(), f, s);
    // 5 crown balls
    for (final (x, y) in [(32.0,13.0),(44.0,10.0),(50.0,25.0),(56.0,10.0),(68.0,13.0)]) {
      _circ(c, x, y, 4.5, f, s);
    }
  }

  void _moKing(Canvas c, Paint f, Paint s) {
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 82, 76, 14), const Radius.circular(7))), f, s);
    // Body
    _fs(c, Path()
      ..moveTo(22, 82)..lineTo(78, 82)
      ..cubicTo(70, 62, 66, 52, 64, 42)..lineTo(36, 42)
      ..cubicTo(34, 52, 30, 62, 22, 82)..close(), f, s);
    // Collar
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(32, 34, 36, 10), const Radius.circular(5))), f, s);
    // Cross vertical
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(44, 8, 12, 28), const Radius.circular(4))), f, s);
    // Cross horizontal
    _fs(c, Path()..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(32, 16, 36, 12), const Radius.circular(4))), f, s);
  }

  // ── WOOD ─────────────────────────────────────────────────────────────────────
  // Same Modern shapes but in warm wood tones with a subtle 3-D highlight.

  void _drawWood(Canvas canvas) {
    // Light piece: warm maple; Dark piece: rich walnut
    final fc = isWhite ? const Color(0xFFD4A96A) : const Color(0xFF6B3A1F);
    final sc = isWhite ? const Color(0xFF7B4E2D) : const Color(0xFFD4A96A);
    final hc = isWhite ? const Color(0xFFF0C888) : const Color(0xFF8B5030);
    final f = _fill(fc);
    final s = _stroke(sc, 2.0);
    final a = _fill(sc);
    // Draw with Modern shapes, then add a highlight
    switch (pieceType) {
      case 'p': _moPawn(canvas, f, s);
      case 'r': _moRook(canvas, f, s);
      case 'n': _moKnight(canvas, f, s, a);
      case 'b': _moBishop(canvas, f, s, a);
      case 'q': _moQueen(canvas, f, s);
      case 'k': _moKing(canvas, f, s);
    }
    // Top-left highlight to fake 3-D roundness
    final highlight = Paint()
      ..color = hc.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(
      isWhite
          ? const Rect.fromLTWH(20, 14, 28, 20)
          : const Rect.fromLTWH(22, 16, 24, 18),
      highlight,
    );
  }

  // ── OUTLINE ──────────────────────────────────────────────────────────────────
  // Modern shapes with a glass / hollow look.

  void _drawOutline(Canvas canvas) {
    final fc = _fill(isWhite
        ? const Color(0x22FFFFFF)
        : const Color(0x22000000));
    final sc = _stroke(
        isWhite ? const Color(0xFFFFFFFF) : const Color(0xFF111111), 3.5);
    final a = _fill(isWhite ? const Color(0xFFFFFFFF) : const Color(0xFF111111));
    switch (pieceType) {
      case 'p': _moPawn(canvas, fc, sc);
      case 'r': _moRook(canvas, fc, sc);
      case 'n': _moKnight(canvas, fc, sc, a);
      case 'b': _moBishop(canvas, fc, sc, a);
      case 'q': _moQueen(canvas, fc, sc);
      case 'k': _moKing(canvas, fc, sc);
    }
  }

  @override
  bool shouldRepaint(ChessPiecePainter old) =>
      old.pieceType != pieceType || old.isWhite != isWhite || old.style != style;
}
