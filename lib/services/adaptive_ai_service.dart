import 'package:shared_preferences/shared_preferences.dart';

class AdaptiveAIService {
  static const _kResults = 'adaptive_ai_results';

  // Records a result ('w' = player won, 'l' = lost, 'd' = draw) for the given level.
  Future<void> recordResult(int level, bool? playerWon) async {
    if (playerWon == null) return; // draws don't count
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kResults) ?? [];
    raw.add('${level}_${playerWon ? 'w' : 'l'}');
    if (raw.length > 20) raw.removeRange(0, raw.length - 20);
    await prefs.setStringList(_kResults, raw);
  }

  // Returns +1 (level up), -1 (level down), or 0 (no change) based on recent results.
  Future<int> levelSuggestion(int currentLevel) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kResults) ?? [];
    // Look at the last 3 results at the current level
    final recent = raw
        .where((r) => r.startsWith('${currentLevel}_'))
        .toList()
        .reversed
        .take(3)
        .toList();
    if (recent.length < 3) return 0;
    final wins   = recent.where((r) => r.endsWith('_w')).length;
    final losses = recent.where((r) => r.endsWith('_l')).length;
    if (wins == 3 && currentLevel < 8) return 1;
    if (losses == 3 && currentLevel > 1) return -1;
    return 0;
  }
}
