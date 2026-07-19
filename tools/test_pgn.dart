import 'package:chess/chess.dart' as ch;

void main() {
  // Test 1: does move() accept SAN string?
  final c1 = ch.Chess();
  final r1 = c1.move('e4');
  print('SAN move e4: $r1 (fen: ${c1.fen})');

  // Test 2: does move() accept the SAN from Lichess PGN?
  final c2 = ch.Chess();
  final moves = 'e4 c5 c3 d6 d4 cxd4 cxd4 Nc6 Nf3'.split(' ');
  for (final m in moves) {
    final r = c2.move(m);
    if (r == null || r == false) {
      print('FAILED on move: $m');
      break;
    }
  }
  print('After 9 moves fen: ${c2.fen}');

  // Test 3: load_pgn with move numbers
  final c3 = ch.Chess();
  final loaded = c3.load_pgn('1. e4 c5 2. Nf3 d6 3. d4 cxd4 4. Nxd4 Nf6');
  print('load_pgn result: $loaded  fen: ${c3.fen}');

  // Test 4: load_pgn without move numbers (raw SAN)
  final c4 = ch.Chess();
  final loaded2 = c4.load_pgn('e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6');
  print('load_pgn raw SAN result: $loaded2  fen: ${c4.fen}');
}
