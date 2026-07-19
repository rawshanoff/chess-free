import 'package:shared_preferences/shared_preferences.dart';

class EloService {
  static final EloService _i = EloService._();
  factory EloService() => _i;
  EloService._();

  static const _kElo = 'elo_rating';
  static const int startElo = 1200;

  // Approximate Elo of each AI level (Stockfish Skill 0-20 mapped)
  static const _aiElo = [600, 800, 1000, 1200, 1500, 1800, 2100, 2600];

  int _rating = startElo;
  int get rating => _rating;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _rating = prefs.getInt(_kElo) ?? startElo;
  }

  /// Call after a game vs AI ends.
  /// [aiLevel] 1-8, [playerWon] true/false/null for draw.
  Future<int> recordGame(int aiLevel, bool? playerWon) async {
    final opponentElo = _aiElo[(aiLevel - 1).clamp(0, 7)];
    final score = playerWon == null ? 0.5 : (playerWon ? 1.0 : 0.0);
    final k = _kFactor(_rating);
    final expected = 1.0 / (1.0 + _pow10((_rating - opponentElo) / 400.0));
    final delta = (k * (score - expected)).round();
    _rating = (_rating + delta).clamp(100, 3200);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kElo, _rating);
    return delta;
  }

  Future<void> reset() async {
    _rating = startElo;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kElo, startElo);
  }

  int _kFactor(int elo) {
    if (elo < 1000) return 40;
    if (elo < 1500) return 32;
    if (elo < 2000) return 24;
    return 16;
  }

  double _pow10(double x) => _exp(x * 2.302585093); // 10^x via e^x

  double _exp(double x) {
    // Taylor series for e^x — accurate enough for elo range
    double result = 1, term = 1;
    for (int i = 1; i <= 20; i++) {
      term *= x / i;
      result += term;
    }
    return result;
  }
}
