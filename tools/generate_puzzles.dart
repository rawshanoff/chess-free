// dart run tools/generate_puzzles.dart
// Reads puzzles_top1000.csv (Lichess format) → generates lib/services/puzzle_service.dart
import 'dart:io';
import 'package:chess/chess.dart' as ch;

void main() {
  final csvFile = File('puzzles_top1000.csv');
  if (!csvFile.existsSync()) {
    print('ERROR: puzzles_top1000.csv not found');
    exit(1);
  }

  final lines = csvFile.readAsLinesSync();
  // Skip header line
  final dataLines = lines.skip(1).where((l) => l.trim().isNotEmpty).toList();
  print('Processing ${dataLines.length} puzzles...');

  final puzzles = <Map<String, dynamic>>[];

  for (final line in dataLines) {
    try {
      final parts = _parseCsvLine(line);
      if (parts.length < 8) continue;

      final fen    = parts[1].trim();
      final moves  = parts[2].trim().split(' ');
      final rating = int.tryParse(parts[3].trim()) ?? 1500;
      final themes = parts[7].trim().split(' ');

      if (moves.length < 2) continue; // need at least setup + 1 solution move

      // Lichess format: moves[0] is the "setup" move (played in the game),
      // which transitions from FEN to the actual puzzle position.
      // solution = moves[1..] (player's move, opponent response, etc.)
      final chess = ch.Chess.fromFEN(fen);
      if (chess.fen.isEmpty) continue;

      // Apply setup move
      final setupUci = moves[0];
      final from = setupUci.substring(0, 2);
      final to   = setupUci.substring(2, 4);
      final prom = setupUci.length > 4 ? setupUci[4] : null;
      final moveMap = <String, String>{'from': from, 'to': to};
      if (prom != null) moveMap['promotion'] = prom;
      final result = chess.move(moveMap);
      if (result == null || result == false) continue;

      final puzzleFen = chess.fen;
      final solution  = moves.sublist(1);
      if (solution.isEmpty) continue;

      puzzles.add({
        'fen'     : puzzleFen,
        'solution': solution,
        'rating'  : rating,
        'themes'  : themes,
      });
    } catch (_) {
      continue;
    }
  }

  print('Valid puzzles: ${puzzles.length}');
  _generate(puzzles);
  print('Done → lib/services/puzzle_service.dart');
}

// Minimal CSV parser that handles quoted fields
List<String> _parseCsvLine(String line) {
  final result = <String>[];
  final buf = StringBuffer();
  bool inQuotes = false;
  for (int i = 0; i < line.length; i++) {
    final c = line[i];
    if (c == '"') {
      inQuotes = !inQuotes;
    } else if (c == ',' && !inQuotes) {
      result.add(buf.toString());
      buf.clear();
    } else {
      buf.write(c);
    }
  }
  result.add(buf.toString());
  return result;
}

String _title(List<String> themes) {
  const map = <String, String>{
    'mateIn1'         : 'Мат в 1',
    'mateIn2'         : 'Мат в 2',
    'mateIn3'         : 'Мат в 3',
    'mateIn4'         : 'Мат в 4',
    'mate'            : 'Мат',
    'fork'            : 'Вилка',
    'pin'             : 'Связка',
    'skewer'          : 'Рентген',
    'discoveredAttack': 'Открытый удар',
    'doubleCheck'     : 'Двойной шах',
    'backRankMate'    : 'Мат на последней горизонтали',
    'smotheredMate'   : 'Мат Филидора',
    'attraction'      : 'Завлечение',
    'deflection'      : 'Отвлечение',
    'sacrifice'       : 'Жертва',
    'hangingPiece'    : 'Висящая фигура',
    'trappedPiece'    : 'Поимка фигуры',
    'endgame'         : 'Эндшпиль',
    'rookEndgame'     : 'Ладейный эндшпиль',
    'queenEndgame'    : 'Ферзевый эндшпиль',
    'pawnEndgame'     : 'Пешечный эндшпиль',
    'crushing'        : 'Разгром',
    'advantage'       : 'Преимущество',
    'equality'        : 'Равенство',
  };
  const priority = [
    'mateIn1','mateIn2','mateIn3','mateIn4','mate',
    'fork','pin','skewer','discoveredAttack','doubleCheck',
    'backRankMate','smotheredMate','attraction','deflection',
    'sacrifice','hangingPiece','trappedPiece',
    'rookEndgame','queenEndgame','pawnEndgame','endgame',
    'crushing','advantage',
  ];
  for (final p in priority) {
    if (themes.contains(p)) return map[p] ?? 'Тактика';
  }
  return 'Тактика';
}

void _generate(List<Map<String, dynamic>> puzzles) {
  final buf = StringBuffer();
  buf.writeln('// AUTO-GENERATED — ${puzzles.length} puzzles from Lichess Open Database');
  buf.writeln('// lichess.org/training  CC BY-NC-SA 4.0');
  buf.writeln('class Puzzle {');
  buf.writeln('  final String title;');
  buf.writeln('  final String fen;');
  buf.writeln('  final List<String> solution;');
  buf.writeln('  final String description;');
  buf.writeln('  const Puzzle({required this.title, required this.fen,');
  buf.writeln('      required this.solution, required this.description});');
  buf.writeln('}');
  buf.writeln('');
  buf.writeln('class PuzzleService {');
  buf.writeln('  static const List<Puzzle> puzzles = [');

  for (final p in puzzles) {
    final fen  = (p['fen'] as String).replaceAll("'", r"\'");
    final sol  = (p['solution'] as List<String>).map((s) => "'$s'").join(', ');
    final title = _title(p['themes'] as List<String>);
    final rating = p['rating'] as int;
    buf.writeln("    Puzzle(title: '$title', fen: '$fen', solution: [$sol], description: 'Рейтинг: $rating'),");
  }

  buf.writeln('  ];');
  buf.writeln('}');

  File('lib/services/puzzle_service.dart').writeAsStringSync(buf.toString());
}
