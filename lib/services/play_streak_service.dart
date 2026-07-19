import 'package:shared_preferences/shared_preferences.dart';

/// Tracks the consecutive-days-played streak for regular games.
class PlayStreakService {
  static final PlayStreakService _i = PlayStreakService._();
  factory PlayStreakService() => _i;
  PlayStreakService._();

  static const _kLastDate = 'play_streak_date';
  static const _kStreak   = 'play_streak_count';
  static const _kBest     = 'play_streak_best';

  String get _todayKey {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<PlayStreakStats> getStats() async {
    final p = await SharedPreferences.getInstance();
    return PlayStreakStats(
      streak: p.getInt(_kStreak) ?? 0,
      best:   p.getInt(_kBest)   ?? 0,
    );
  }

  /// Call once per game session. Returns updated stats if streak changed.
  Future<PlayStreakStats> recordPlay() async {
    final p = await SharedPreferences.getInstance();
    final last = p.getString(_kLastDate) ?? '';
    final today = _todayKey;
    if (last == today) {
      // Already recorded today
      return PlayStreakStats(
        streak: p.getInt(_kStreak) ?? 1,
        best:   p.getInt(_kBest)   ?? 1,
      );
    }

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yKey = '${yesterday.year}-${yesterday.month}-${yesterday.day}';
    int streak = last == yKey ? (p.getInt(_kStreak) ?? 0) + 1 : 1;

    await p.setString(_kLastDate, today);
    await p.setInt(_kStreak, streak);
    final best = p.getInt(_kBest) ?? 0;
    if (streak > best) await p.setInt(_kBest, streak);

    return PlayStreakStats(streak: streak, best: streak > best ? streak : best);
  }
}

class PlayStreakStats {
  final int streak;
  final int best;
  const PlayStreakStats({required this.streak, required this.best});
}
