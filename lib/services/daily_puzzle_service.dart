import 'package:shared_preferences/shared_preferences.dart';
import 'puzzle_service.dart';
import 'stats_service.dart';

class DailyPuzzleService {
  static final DailyPuzzleService _i = DailyPuzzleService._();
  factory DailyPuzzleService() => _i;
  DailyPuzzleService._();

  static const _kLastDate  = 'daily_last_date';
  static const _kStreak    = 'daily_streak';
  static const _kBest      = 'daily_best';
  static const _kSolved    = 'daily_solved_today';

  // Deterministic index based on calendar day
  int get todayIndex {
    final epoch = DateTime(2024, 1, 1);
    final days  = DateTime.now().difference(epoch).inDays.abs();
    return days % PuzzleService.puzzles.length;
  }

  Puzzle get todayPuzzle => PuzzleService.puzzles[todayIndex];

  Future<int> get streak async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_kStreak) ?? 0;
  }

  Future<int> get best async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_kBest) ?? 0;
  }

  Future<bool> get solvedToday async {
    final p  = await SharedPreferences.getInstance();
    final ld = p.getString(_kLastDate) ?? '';
    return ld == _todayKey;
  }

  String get _todayKey {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<DailyPuzzleStats> loadStats() async {
    final p = await SharedPreferences.getInstance();
    final solved = (p.getString(_kLastDate) ?? '') == _todayKey;
    return DailyPuzzleStats(
      streak:      p.getInt(_kStreak) ?? 0,
      best:        p.getInt(_kBest)   ?? 0,
      solvedToday: solved,
    );
  }

  Future<void> recordSolved() async {
    final p   = await SharedPreferences.getInstance();
    final key = _todayKey;
    if ((p.getString(_kLastDate) ?? '') == key) return; // already counted

    final lastStr = p.getString(_kLastDate) ?? '';
    int streak = p.getInt(_kStreak) ?? 0;

    // Check if yesterday was solved (streak continues)
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yKey = '${yesterday.year}-${yesterday.month}-${yesterday.day}';
    if (lastStr == yKey) {
      streak++;
    } else {
      streak = 1;
    }

    await p.setString(_kLastDate, key);
    await p.setInt(_kStreak, streak);
    final best = p.getInt(_kBest) ?? 0;
    if (streak > best) await p.setInt(_kBest, streak);

    // Also count in stats
    await StatsService().recordPuzzle();
  }
}

class DailyPuzzleStats {
  final int streak;
  final int best;
  final bool solvedToday;
  const DailyPuzzleStats({required this.streak, required this.best, required this.solvedToday});
}
