import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:chess/chess.dart' as ch;
import '../models/game_model.dart';
import 'game_screen.dart';

class PositionEditorScreen extends StatefulWidget {
  const PositionEditorScreen({super.key});

  @override
  State<PositionEditorScreen> createState() => _PositionEditorScreenState();
}

class _PositionEditorScreenState extends State<PositionEditorScreen> {
  final Map<String, String> _board = {};
  String? _selectedPiece = 'wP';
  bool _whiteToMove = true;
  String? _error;

  // Game mode
  bool _vsAI = true;
  int _aiLevel = 3;


  void _onSquareTap(String sq) {
    setState(() {
      _error = null;
      if (_selectedPiece == null) {
        _board.remove(sq);
      } else if (_board[sq] == _selectedPiece) {
        _board.remove(sq);
      } else {
        _board[sq] = _selectedPiece!;
      }
    });
  }

  String _buildFen() {
    final rows = <String>[];
    for (int rank = 8; rank >= 1; rank--) {
      int empty = 0;
      String row = '';
      for (final file in 'abcdefgh'.split('')) {
        final p = _board['$file$rank'];
        if (p == null) {
          empty++;
        } else {
          if (empty > 0) { row += '$empty'; empty = 0; }
          final t = p[1];
          row += p[0] == 'w' ? t.toUpperCase() : t.toLowerCase();
        }
      }
      if (empty > 0) row += '$empty';
      rows.add(row);
    }
    return '${rows.join('/')} ${_whiteToMove ? 'w' : 'b'} - - 0 1';
  }

  void _startGame() {
    final wK = _board.values.where((p) => p == 'wK').length;
    final bK = _board.values.where((p) => p == 'bK').length;
    if (wK != 1 || bK != 1) {
      setState(() => _error = 'Нужен ровно 1 белый ♔ и 1 чёрный ♚ король');
      return;
    }
    final badPawn = _board.entries.any((e) =>
        (e.value == 'wP' || e.value == 'bP') &&
        (e.key[1] == '1' || e.key[1] == '8'));
    if (badPawn) {
      setState(() => _error = 'Пешки не могут стоять на 1-й или 8-й горизонтали');
      return;
    }
    final fen = _buildFen();
    try {
      final test = ch.Chess.fromFEN(fen);
      if (test.fen.isEmpty) throw Exception();
      final model = context.read<GameModel>();
      model.importFen(fen);
      // Apply mode: vs AI or 2 players
      if (_vsAI) {
        // importFen sets up board; we also need to set mode/level
        model.importFenVsAI(fen, level: _aiLevel);
      } else {
        model.importFenTwoPlayers(fen);
      }
      Navigator.pop(context);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const GameScreen()));
    } catch (_) {
      setState(() => _error = 'Некорректная позиция');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pieceTheme = context.watch<GameModel>().pieceTheme;
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Расстановка'),
        actions: [
          TextButton(
            onPressed: () => setState(() { _board.clear(); _error = null; }),
            child: const Text('Очистить', style: TextStyle(color: Colors.white54, fontSize: 13)),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Controls row: Ход + Eraser ─────────────────────────────────────
          Container(
            color: const Color(0xFF0F0E17),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                const Text('Ход:', style: TextStyle(color: Colors.white60, fontSize: 13)),
                const SizedBox(width: 8),
                _SideToggle(
                  isWhite: _whiteToMove,
                  onChanged: (v) => setState(() { _whiteToMove = v; _error = null; }),
                ),
                const Spacer(),
                // Eraser button moved here
                GestureDetector(
                  onTap: () => setState(() => _selectedPiece = null),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _selectedPiece == null
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFF1B2838),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _selectedPiece == null
                            ? const Color(0xFF4CAF50)
                            : Colors.white24,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete_outline,
                            color: _selectedPiece == null ? Colors.white : Colors.white54,
                            size: 16),
                        const SizedBox(width: 4),
                        Text('Стереть',
                            style: TextStyle(
                              color: _selectedPiece == null ? Colors.white : Colors.white54,
                              fontSize: 12,
                            )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Mode selector ──────────────────────────────────────────────────
          Container(
            color: const Color(0xFF12111F),
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // AI / 2-players toggle
                Row(
                  children: [
                    Expanded(
                      child: _ModeBtn(
                        label: '🤖 Против ИИ',
                        selected: _vsAI,
                        onTap: () => setState(() => _vsAI = true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ModeBtn(
                        label: '👥 2 игрока',
                        selected: !_vsAI,
                        onTap: () => setState(() => _vsAI = false),
                      ),
                    ),
                  ],
                ),
                // AI level slider (shown only in AI mode)
                if (_vsAI) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'Уровень: ${aiLevelNames[_aiLevel]}',
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                    ),
                    child: Slider(
                      value: _aiLevel.toDouble(),
                      min: 1, max: 8, divisions: 7,
                      activeColor: const Color(0xFF4CAF50),
                      inactiveColor: Colors.white12,
                      label: aiLevelNames[_aiLevel],
                      onChanged: (v) => setState(() => _aiLevel = v.round()),
                    ),
                  ),
                ],
                // Error message
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(_error!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                  ),
                const SizedBox(height: 6),
              ],
            ),
          ),

          // ── Board ──────────────────────────────────────────────────────────
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: _EditorBoard(
                    board: _board,
                    onTap: _onSquareTap,
                    selectedPiece: _selectedPiece,
                    pieceTheme: pieceTheme,
                  ),
                ),
              ),
            ),
          ),

          // ── Piece palette (no eraser here) ─────────────────────────────────
          Container(
            color: const Color(0xFF0F0E17),
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: _pieceRow(
                    ['wK', 'wQ', 'wR', 'wB', 'wN', 'wP'], pieceTheme)),
                const SizedBox(height: 5),
                Row(children: _pieceRow(
                    ['bK', 'bQ', 'bR', 'bB', 'bN', 'bP'], pieceTheme)),
              ],
            ),
          ),

          // ── Start button ───────────────────────────────────────────────────
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _startGame,
                  child: const Text('Начать игру',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _pieceRow(List<String> codes, PieceTheme pieceTheme) =>
      codes.map((c) => Expanded(
        child: _PaletteBtn(
          code: c,
          isSelected: _selectedPiece == c,
          pieceTheme: pieceTheme,
          onTap: () => setState(() { _selectedPiece = c; _error = null; }),
        ),
      )).toList();
}

// ── Mode toggle button ────────────────────────────────────────────────────────

class _ModeBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeBtn({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4CAF50) : const Color(0xFF1B2838),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? const Color(0xFF4CAF50) : Colors.white12,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white54,
              fontSize: 13,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Editor board ──────────────────────────────────────────────────────────────

class _EditorBoard extends StatelessWidget {
  final Map<String, String> board;
  final void Function(String) onTap;
  final String? selectedPiece;
  final PieceTheme pieceTheme;

  const _EditorBoard({
    required this.board,
    required this.onTap,
    required this.pieceTheme,
    this.selectedPiece,
  });

  static const _unicodeSymbols = {
    'wK': '♔', 'wQ': '♕', 'wR': '♖', 'wB': '♗', 'wN': '♘', 'wP': '♙',
    'bK': '♚', 'bQ': '♛', 'bR': '♜', 'bB': '♝', 'bN': '♞', 'bP': '♟',
  };

  // Converts 'wK' → 'wK', 'bP' → 'bP' for SVG asset lookup
  static String _svgCode(String code) {
    final color = code[0]; // 'w' or 'b'
    final type = code[1].toUpperCase(); // 'K','Q','R','B','N','P'
    return '$color$type';
  }

  static const _light = Color(0xFFEEEED2);
  static const _dark  = Color(0xFF769656);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final sq = c.maxWidth / 8;
      return Stack(
        children: [
          for (int row = 0; row < 8; row++)
            for (int col = 0; col < 8; col++)
              _buildSquare(row, col, sq),
        ],
      );
    });
  }

  Widget _buildSquare(int row, int col, double sq) {
    final file = 'abcdefgh'[col];
    final rank = 8 - row;
    final square = '$file$rank';
    final isLight = (row + col) % 2 == 0;
    final piece = board[square];

    return Positioned(
      left: col * sq,
      top: row * sq,
      child: GestureDetector(
        onTap: () => onTap(square),
        child: Container(
          width: sq,
          height: sq,
          color: isLight ? _light : _dark,
          child: Stack(
            children: [
              if (piece != null)
                _pieceWidget(piece, sq),
              if (piece == null && selectedPiece != null)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              if (col == 0)
                Positioned(
                  top: 2, left: 3,
                  child: Text('$rank',
                    style: TextStyle(
                      fontSize: sq * 0.18,
                      color: isLight ? _dark : _light,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (row == 7)
                Positioned(
                  bottom: 1, right: 3,
                  child: Text(file,
                    style: TextStyle(
                      fontSize: sq * 0.18,
                      color: isLight ? _dark : _light,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pieceWidget(String code, double sq) {
    if (pieceTheme.render == PieceRender.unicode) {
      final isWhite = code[0] == 'w';
      return Center(
        child: Text(
          _unicodeSymbols[code] ?? '',
          style: TextStyle(
            fontSize: sq * 0.65,
            color: isWhite ? Colors.white : const Color(0xFF111111),
            shadows: [
              Shadow(
                color: isWhite ? Colors.black54 : Colors.white60,
                blurRadius: 2,
              ),
            ],
          ),
        ),
      );
    }
    final path = pieceTheme.svgPath(_svgCode(code));
    if (path == null) return const SizedBox.shrink();
    return SvgPicture.asset(path, width: sq, height: sq);
  }
}

// ── Palette button ────────────────────────────────────────────────────────────

class _PaletteBtn extends StatelessWidget {
  final String code;       // e.g. 'wK', 'bP'
  final bool isSelected;
  final PieceTheme pieceTheme;
  final VoidCallback onTap;

  static const _unicodeSymbols = {
    'wK': '♔', 'wQ': '♕', 'wR': '♖', 'wB': '♗', 'wN': '♘', 'wP': '♙',
    'bK': '♚', 'bQ': '♛', 'bR': '♜', 'bB': '♝', 'bN': '♞', 'bP': '♟',
  };

  const _PaletteBtn({
    required this.code,
    required this.isSelected,
    required this.pieceTheme,
    required this.onTap,
  });

  String get _svgCode {
    return '${code[0]}${code[1].toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final isWhite = code[0] == 'w';
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4CAF50) : const Color(0xFF1B2838),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFF4CAF50) : Colors.white12,
          ),
        ),
        child: Center(
          child: pieceTheme.render == PieceRender.unicode
              ? Text(
                  _unicodeSymbols[code] ?? '',
                  style: TextStyle(
                    fontSize: 22,
                    color: isWhite ? Colors.white : const Color(0xFF1A1A1A),
                    shadows: [
                      Shadow(
                        color: isWhite ? Colors.black54 : Colors.white70,
                        blurRadius: 2,
                      ),
                    ],
                  ),
                )
              : SvgPicture.asset(
                  pieceTheme.svgPath(_svgCode)!,
                  width: 28,
                  height: 28,
                ),
        ),
      ),
    );
  }
}

// ── Side toggle ───────────────────────────────────────────────────────────────

class _SideToggle extends StatelessWidget {
  final bool isWhite;
  final ValueChanged<bool> onChanged;

  const _SideToggle({required this.isWhite, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn('♔ Белые', isWhite, () => onChanged(true)),
        const SizedBox(width: 6),
        _btn('♚ Чёрные', !isWhite, () => onChanged(false)),
      ],
    );
  }

  Widget _btn(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4CAF50) : const Color(0xFF1B2838),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFF4CAF50) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white54,
            fontSize: 13,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
