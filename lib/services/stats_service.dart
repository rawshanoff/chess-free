import 'package:shared_preferences/shared_preferences.dart';

class StatsService {
  static final StatsService _instance = StatsService._();
  factory StatsService() => _instance;
  StatsService._();

  static const _keys = {
    'ai_wins':          'stat_ai_wins',
    'ai_losses':        'stat_ai_losses',
    'ai_draws':         'stat_ai_draws',
    'pvp_white':        'stat_pvp_white',
    'pvp_black':        'stat_pvp_black',
    'pvp_draws':        'stat_pvp_draws',
    'puzzles':          'stat_puzzles',
    'puzzle_streak':    'stat_puzzle_streak',
    'puzzle_best':      'stat_puzzle_best',
  };

  Future<Map<String, int>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final e in _keys.entries) e.key: prefs.getInt(e.value) ?? 0,
    };
  }

  Future<void> _inc(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final k = _keys[key]!;
    await prefs.setInt(k, (prefs.getInt(k) ?? 0) + 1);
  }

  Future<void> recordAiWin()    => _inc('ai_wins');
  Future<void> recordAiLoss()   => _inc('ai_losses');
  Future<void> recordAiDraw()   => _inc('ai_draws');
  Future<void> recordPvpWhite() => _inc('pvp_white');
  Future<void> recordPvpBlack() => _inc('pvp_black');
  Future<void> recordPvpDraw()  => _inc('pvp_draws');

  Future<void> recordPuzzle() async {
    await _inc('puzzles');
    final prefs = await SharedPreferences.getInstance();
    final streak = (prefs.getInt(_keys['puzzle_streak']!) ?? 0) + 1;
    await prefs.setInt(_keys['puzzle_streak']!, streak);
    final best = prefs.getInt(_keys['puzzle_best']!) ?? 0;
    if (streak > best) await prefs.setInt(_keys['puzzle_best']!, streak);
  }

  Future<void> resetPuzzleStreak() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keys['puzzle_streak']!, 0);
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in _keys.values) {
      await prefs.remove(k);
    }
  }
}
