import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_model.dart';

class SavedGame {
  final String fen;
  final GameMode mode;
  final PlayerColor playerColor;
  final int aiLevel;
  final TimeControl timeControl;
  final List<String> moveHistory;
  final int whiteTime;
  final int blackTime;
  final String? lastFrom;
  final String? lastTo;

  const SavedGame({
    required this.fen,
    required this.mode,
    required this.playerColor,
    required this.aiLevel,
    required this.timeControl,
    required this.moveHistory,
    required this.whiteTime,
    required this.blackTime,
    this.lastFrom,
    this.lastTo,
  });

  Map<String, dynamic> toJson() => {
    'fen': fen,
    'mode': mode.name,
    'playerColor': playerColor.name,
    'aiLevel': aiLevel,
    'timeControlLabel': timeControl.label,
    'moveHistory': moveHistory,
    'whiteTime': whiteTime,
    'blackTime': blackTime,
    'lastFrom': lastFrom,
    'lastTo': lastTo,
  };

  factory SavedGame.fromJson(Map<String, dynamic> j) {
    final tcLabel = j['timeControlLabel'] as String? ?? '∞';
    final tc = TimeControl.options.firstWhere(
      (t) => t.label == tcLabel,
      orElse: () => TimeControl.none,
    );
    return SavedGame(
      fen: j['fen'] ?? '',
      mode: GameMode.values.firstWhere(
        (m) => m.name == j['mode'],
        orElse: () => GameMode.vsAI,
      ),
      playerColor: PlayerColor.values.firstWhere(
        (c) => c.name == j['playerColor'],
        orElse: () => PlayerColor.white,
      ),
      aiLevel: j['aiLevel'] ?? 3,
      timeControl: tc,
      moveHistory: List<String>.from(j['moveHistory'] ?? []),
      whiteTime: j['whiteTime'] ?? 0,
      blackTime: j['blackTime'] ?? 0,
      lastFrom: j['lastFrom'],
      lastTo: j['lastTo'],
    );
  }

  String get modeLabel {
    if (mode == GameMode.vsAI) {
      final names = aiLevelNames;
      final lvl = aiLevel.clamp(1, 8);
      return 'Против ИИ • ${names[lvl]}';
    }
    return '2 игрока';
  }

  String get subtitle {
    final parts = <String>[modeLabel];
    if (timeControl.seconds > 0) parts.add(timeControl.label);
    if (moveHistory.isNotEmpty) parts.add('Ход ${(moveHistory.length / 2).ceil()}');
    return parts.join(' • ');
  }
}

class SavedGameService {
  static const _key = 'saved_game_v2';

  Future<void> save(SavedGame game) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(game.toJson()));
  }

  Future<SavedGame?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(_key);
      if (s == null || s.isEmpty) return null;
      return SavedGame.fromJson(Map<String, dynamic>.from(jsonDecode(s)));
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
