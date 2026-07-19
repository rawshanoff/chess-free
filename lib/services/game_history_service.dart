import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class GameRecord {
  final String mode;        // 'vsAI' | 'twoPlayers'
  final String result;      // 'win' | 'loss' | 'draw' | 'resigned' | 'timeout'
  final int? aiLevel;
  final int movesCount;
  final String pgn;
  final DateTime date;
  final String? opening;      // detected opening name, if any
  final String? playerColor;  // 'white' | 'black' — only set for vsAI games

  const GameRecord({
    required this.mode,
    required this.result,
    this.aiLevel,
    required this.movesCount,
    required this.pgn,
    required this.date,
    this.opening,
    this.playerColor,
  });

  Map<String, dynamic> toJson() => {
        'mode': mode,
        'result': result,
        'aiLevel': aiLevel,
        'movesCount': movesCount,
        'pgn': pgn,
        'date': date.millisecondsSinceEpoch,
        if (opening != null) 'opening': opening,
        if (playerColor != null) 'playerColor': playerColor,
      };

  factory GameRecord.fromJson(Map<String, dynamic> j) => GameRecord(
        mode: j['mode'] as String,
        result: j['result'] as String,
        aiLevel: j['aiLevel'] as int?,
        movesCount: j['movesCount'] as int,
        pgn: j['pgn'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        opening: j['opening'] as String?,
        playerColor: j['playerColor'] as String?,
      );

  String get resultLabel {
    switch (result) {
      case 'win':      return '🏆 Победа';
      case 'loss':     return '❌ Поражение';
      case 'draw':     return '🤝 Ничья';
      case 'resigned': return '🏳 Сдача';
      case 'timeout':  return '⏰ Время';
      default:         return result;
    }
  }

  String get modeLabel => mode == 'vsAI'
      ? 'Против ИИ${aiLevel != null ? ' (ур. $aiLevel)' : ''}'
      : '2 игрока';
}

class GameHistoryService {
  static final GameHistoryService _instance = GameHistoryService._();
  factory GameHistoryService() => _instance;
  GameHistoryService._();

  static const _key = 'game_history_v1';
  static const _maxGames = 10;

  Future<List<GameRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = json.decode(raw) as List<dynamic>;
      return list
          .map((e) => GameRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(GameRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final games = await load();
    games.insert(0, record);
    final trimmed = games.take(_maxGames).toList();
    await prefs.setString(_key, json.encode(trimmed.map((g) => g.toJson()).toList()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
