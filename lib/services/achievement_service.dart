import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class Achievement {
  final String id;
  final String title;
  final String description;
  final String emoji;
  bool unlocked;
  DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    this.unlocked = false,
    this.unlockedAt,
  });

  Map<String, dynamic> toJson() => {
        'unlocked': unlocked,
        'at': unlockedAt?.millisecondsSinceEpoch,
      };

  void applyJson(Map<String, dynamic> j) {
    unlocked    = j['unlocked'] as bool? ?? false;
    final ms    = j['at'] as int?;
    unlockedAt  = ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }
}

class AchievementService {
  static final AchievementService _i = AchievementService._();
  factory AchievementService() => _i;
  AchievementService._();

  static const _key = 'achievements_v1';
  bool _loaded = false;

  final List<Achievement> all = [
    Achievement(id: 'first_win',       emoji: '🏆', title: 'Первая победа',      description: 'Выиграйте первую партию'),
    Achievement(id: 'win_5',           emoji: '⭐', title: 'Побед пять',          description: 'Выиграйте 5 партий'),
    Achievement(id: 'win_20',          emoji: '🌟', title: 'Опытный боец',        description: 'Выиграйте 20 партий'),
    Achievement(id: 'beat_level_5',    emoji: '🤖', title: 'Обогнал машину',      description: 'Победите ИИ уровня 5+'),
    Achievement(id: 'beat_level_8',    emoji: '👑', title: 'Победил мастера',     description: 'Победите ИИ уровня 8'),
    Achievement(id: 'puzzle_1',        emoji: '🧩', title: 'Первая задача',       description: 'Решите первую задачу'),
    Achievement(id: 'puzzle_10',       emoji: '🎯', title: 'Тактик',              description: 'Решите 10 задач'),
    Achievement(id: 'puzzle_50',       emoji: '🔥', title: 'Мастер тактики',      description: 'Решите 50 задач'),
    Achievement(id: 'puzzle_streak_5', emoji: '⚡', title: 'Серия 5',             description: '5 задач подряд без ошибок'),
    Achievement(id: 'puzzle_streak_10',emoji: '💥', title: 'Серия 10',            description: '10 задач подряд без ошибок'),
    Achievement(id: 'daily_1',         emoji: '📅', title: 'Задача дня',          description: 'Решите первый ежедневный пазл'),
    Achievement(id: 'daily_7',         emoji: '🗓', title: 'Неделя задач',        description: '7 дней подряд решайте задачу дня'),
    Achievement(id: 'elo_1500',        emoji: '📈', title: 'Рейтинг 1500',        description: 'Достигните рейтинга ELO 1500'),
    Achievement(id: 'elo_1800',        emoji: '🚀', title: 'Рейтинг 1800',        description: 'Достигните рейтинга ELO 1800'),
    Achievement(id: 'opening_done',    emoji: '📖', title: 'Теоретик',            description: 'Изучите один дебют'),
    Achievement(id: 'endgame_done',    emoji: '♟',  title: 'Эндшпилист',          description: 'Завершите урок эндшпиля'),
    Achievement(id: 'analyze',         emoji: '🔍', title: 'Аналитик',            description: 'Проанализируйте партию'),
    Achievement(id: 'play_10',         emoji: '🎮', title: 'Опытный игрок',       description: 'Сыграйте 10 партий'),
  ];

  Achievement? _findById(String id) {
    try { return all.firstWhere((a) => a.id == id); } catch (_) { return null; }
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final p   = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw != null) {
      final map = json.decode(raw) as Map<String, dynamic>;
      for (final a in all) {
        final j = map[a.id];
        if (j != null) a.applyJson(j as Map<String, dynamic>);
      }
    }
    _loaded = true;
  }

  Future<void> _save() async {
    final p   = await SharedPreferences.getInstance();
    final map = <String, dynamic>{for (final a in all) a.id: a.toJson()};
    await p.setString(_key, json.encode(map));
  }

  // Returns newly unlocked achievement (if any)
  Future<Achievement?> unlock(String id) async {
    await _ensureLoaded();
    final a = _findById(id);
    if (a == null || a.unlocked) return null;
    a.unlocked   = true;
    a.unlockedAt = DateTime.now();
    await _save();
    return a;
  }

  Future<List<Achievement>> loadAll() async {
    await _ensureLoaded();
    return all;
  }

  int get unlockedCount => all.where((a) => a.unlocked).length;

  // Trigger checks — call after relevant events
  Future<List<Achievement>> checkAfterWin({required int aiLevel, required int totalWins}) async {
    await _ensureLoaded();
    final newOnes = <Achievement>[];
    Future<void> tryUnlock(String id) async {
      final a = await unlock(id);
      if (a != null) newOnes.add(a);
    }

    if (totalWins >= 1)  await tryUnlock('first_win');
    if (totalWins >= 5)  await tryUnlock('win_5');
    if (totalWins >= 20) await tryUnlock('win_20');
    if (aiLevel >= 5)    await tryUnlock('beat_level_5');
    if (aiLevel >= 8)    await tryUnlock('beat_level_8');
    return newOnes;
  }

  Future<List<Achievement>> checkAfterPuzzle({required int totalSolved, required int streak}) async {
    await _ensureLoaded();
    final newOnes = <Achievement>[];
    Future<void> tryUnlock(String id) async {
      final a = await unlock(id);
      if (a != null) newOnes.add(a);
    }

    if (totalSolved >= 1)  await tryUnlock('puzzle_1');
    if (totalSolved >= 10) await tryUnlock('puzzle_10');
    if (totalSolved >= 50) await tryUnlock('puzzle_50');
    if (streak >= 5)       await tryUnlock('puzzle_streak_5');
    if (streak >= 10)      await tryUnlock('puzzle_streak_10');
    return newOnes;
  }

  Future<Achievement?> checkAfterDailyPuzzle({required int dailyStreak}) async {
    await _ensureLoaded();
    Achievement? last;
    if (dailyStreak >= 1) last = await unlock('daily_1');
    if (dailyStreak >= 7) last = await unlock('daily_7') ?? last;
    return last;
  }

  Future<List<Achievement>> checkElo(int rating) async {
    await _ensureLoaded();
    final newOnes = <Achievement>[];
    if (rating >= 1500) {
      final a = await unlock('elo_1500');
      if (a != null) newOnes.add(a);
    }
    if (rating >= 1800) {
      final a = await unlock('elo_1800');
      if (a != null) newOnes.add(a);
    }
    return newOnes;
  }

  Future<Achievement?> checkOpening()  => unlock('opening_done');
  Future<Achievement?> checkEndgame()  => unlock('endgame_done');
  Future<Achievement?> checkAnalysis() => unlock('analyze');

  Future<List<Achievement>> checkGamesPlayed(int total) async {
    await _ensureLoaded();
    final newOnes = <Achievement>[];
    if (total >= 10) {
      final a = await unlock('play_10');
      if (a != null) newOnes.add(a);
    }
    return newOnes;
  }

  Future<void> reset() async {
    for (final a in all) {
      a.unlocked   = false;
      a.unlockedAt = null;
    }
    _loaded = false;
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}
