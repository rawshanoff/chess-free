import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/opening_training_service.dart';
import '../services/endgame_service.dart';
import '../services/puzzle_service.dart';
import 'endgame_training_screen.dart';
import 'opening_training_screen.dart';
import 'puzzle_screen.dart';

// ── Campaign data ─────────────────────────────────────────────────────────────

enum _ChapterType { puzzle, opening, endgame, theory }

class _Chapter {
  final String id;
  final String title;
  final String emoji;
  final String description;
  final _ChapterType type;
  final String? openingId;        // for opening chapters
  final String? endgameId;        // for endgame chapters
  final List<String>? puzzleTitles; // for puzzle chapters — filters PuzzleService by title

  const _Chapter({
    required this.id,
    required this.title,
    required this.emoji,
    required this.description,
    required this.type,
    this.openingId,
    this.endgameId,
    this.puzzleTitles,
  });
}

const List<_Chapter> _chapters = [
  _Chapter(id: 'c01', title: 'Как ходят фигуры', emoji: '♟', description: 'Изучите базовые правила движения фигур', type: _ChapterType.theory),
  _Chapter(id: 'c02', title: 'Мат ферзём', emoji: '♛', description: 'Поставьте мат одним ферзём', type: _ChapterType.endgame, endgameId: 'kqk'),
  _Chapter(id: 'c03', title: 'Мат ладьёй', emoji: '♜', description: 'Поставьте мат одной ладьёй', type: _ChapterType.endgame, endgameId: 'krk'),
  _Chapter(id: 'c04', title: 'Первые тактики', emoji: '⚡', description: 'Решите простые тактические задачи', type: _ChapterType.puzzle, puzzleTitles: ['Тактика']),
  _Chapter(id: 'c05', title: 'Итальянская партия', emoji: '🇮🇹', description: 'Освойте классический дебют e4 e5 Nf3 Nc6 Bc4', type: _ChapterType.opening, openingId: 'italian'),
  _Chapter(id: 'c06', title: 'Вилки и связки', emoji: '🍴', description: 'Найдите двойные удары конём и слоном', type: _ChapterType.puzzle, puzzleTitles: ['Вилка', 'Связка']),
  _Chapter(id: 'c07', title: 'Сицилианская защита', emoji: '🏰', description: 'Изучите самый популярный ответ на e4', type: _ChapterType.opening, openingId: 'sicilian'),
  _Chapter(id: 'c08', title: 'Пешечный эндшпиль', emoji: '♙', description: 'Проведите пешку в ферзи', type: _ChapterType.endgame, endgameId: 'pawn_opposition'),
  _Chapter(id: 'c09', title: 'Испанская партия', emoji: '🇪🇸', description: 'Изучите Ruy Lopez — дебют чемпионов', type: _ChapterType.opening, openingId: 'ruylopez'),
  _Chapter(id: 'c10', title: 'Мат в 1 ход', emoji: '🎯', description: 'Найдите финальный удар за один ход', type: _ChapterType.puzzle, puzzleTitles: ['Мат в 1']),
  _Chapter(id: 'c11', title: 'Французская защита', emoji: '🇫🇷', description: 'Стойкая защита с контратакой', type: _ChapterType.opening, openingId: 'french'),
  _Chapter(id: 'c12', title: 'Мат в 2 хода', emoji: '🔥', description: 'Сложнее — нужно думать на ход вперёд', type: _ChapterType.puzzle, puzzleTitles: ['Мат в 2']),
  _Chapter(id: 'c13', title: 'Ферзевый гамбит', emoji: '♟', description: 'Классический d4 дебют с жертвой пешки', type: _ChapterType.opening, openingId: 'queens_gambit'),
  _Chapter(id: 'c14', title: 'Ладейный эндшпиль', emoji: '♜', description: 'Техника победы в ладейных окончаниях', type: _ChapterType.endgame, endgameId: 'rook_pawn'),
  _Chapter(id: 'c15', title: 'Индийская защита', emoji: '🐘', description: 'Современный гибкий ответ на d4', type: _ChapterType.opening, openingId: 'kings_indian'),
  _Chapter(id: 'c16', title: 'Комбинации', emoji: '💎', description: 'Многоходовые тактические удары', type: _ChapterType.puzzle, puzzleTitles: ['Жертва', 'Рентген', 'Отвлечение', 'Висящая фигура']),
  _Chapter(id: 'c17', title: 'Слон против коня', emoji: '⚔', description: 'Когда слон лучше коня и наоборот', type: _ChapterType.endgame, endgameId: 'bishop_advantage'),
  _Chapter(id: 'c18', title: 'Финальный экзамен', emoji: '🏆', description: 'Докажите, что вы готовы к настоящим партиям', type: _ChapterType.puzzle, puzzleTitles: ['Мат в 3', 'Мат в 4']),
];

// ── Persistence ────────────────────────────────────────────────────────────────

class CampaignProgress {
  final Set<String> completed;
  const CampaignProgress(this.completed);

  bool isUnlocked(int index) => index == 0 || completed.contains(_chapters[index - 1].id);
  bool isDone(int index) => completed.contains(_chapters[index].id);

  static Future<CampaignProgress> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('campaign_completed') ?? [];
    return CampaignProgress(list.toSet());
  }

  Future<void> markDone(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('campaign_completed') ?? [];
    if (!list.contains(id)) {
      list.add(id);
      await prefs.setStringList('campaign_completed', list);
    }
  }
}

// ── Campaign screen ───────────────────────────────────────────────────────────

class CampaignScreen extends StatefulWidget {
  const CampaignScreen({super.key});

  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen> {
  CampaignProgress? _progress;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await CampaignProgress.load();
    if (mounted) setState(() => _progress = p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Путь новичка'),
        actions: [
          if (_progress != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_progress!.completed.length}/${_chapters.length}',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ),
            ),
        ],
      ),
      body: _progress == null
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD700)))
          : _CampaignMap(progress: _progress!, onChapterDone: _load),
    );
  }
}

// ── Campaign map ──────────────────────────────────────────────────────────────

class _CampaignMap extends StatelessWidget {
  final CampaignProgress progress;
  final VoidCallback onChapterDone;
  const _CampaignMap({required this.progress, required this.onChapterDone});

  @override
  Widget build(BuildContext context) {
    // Progress bar
    final pct = _chapters.isEmpty ? 0.0 : progress.completed.length / _chapters.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Прогресс', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  Text('${(pct * 100).round()}%',
                      style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  backgroundColor: Colors.white12,
                  color: const Color(0xFFFFD700),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: _chapters.length,
            itemBuilder: (context, i) {
              final ch = _chapters[i];
              final unlocked = progress.isUnlocked(i);
              final done = progress.isDone(i);
              return _ChapterTile(
                chapter: ch,
                index: i + 1,
                unlocked: unlocked,
                done: done,
                onTap: unlocked ? () => _openChapter(context, ch, i) : null,
              );
            },
          ),
        ),
      ],
    );
  }

  void _openChapter(BuildContext context, _Chapter ch, int index) async {
    Widget screen;
    switch (ch.type) {
      case _ChapterType.opening:
        final opening = OpeningTrainingService.openings.firstWhere(
          (o) => o.id == ch.openingId,
          orElse: () => OpeningTrainingService.openings.first,
        );
        screen = OpeningTrainingScreen(opening: opening);
        break;
      case _ChapterType.endgame:
        final lesson = EndgameService.lessons.firstWhere(
          (l) => l.id == ch.endgameId,
          orElse: () => EndgameService.lessons.first,
        );
        screen = EndgameTrainingScreen(lesson: lesson);
        break;
      case _ChapterType.puzzle:
        final titles = ch.puzzleTitles ?? const [];
        final filtered = <int>[
          for (int i = 0; i < PuzzleService.puzzles.length; i++)
            if (titles.contains(PuzzleService.puzzles[i].title)) i,
        ];
        screen = PuzzleListScreen(
          indices: filtered.isNotEmpty ? filtered : null,
          completionMode: true,
          title: ch.title,
        );
        break;
      case _ChapterType.theory:
        screen = _TheoryScreen(chapter: ch);
        break;
    }

    final completed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => screen));
    if (completed == true) {
      await CampaignProgress(const {}).markDone(ch.id);
      onChapterDone();
    }
  }
}

// ── Chapter tile ──────────────────────────────────────────────────────────────

class _ChapterTile extends StatelessWidget {
  final _Chapter chapter;
  final int index;
  final bool unlocked;
  final bool done;
  final VoidCallback? onTap;

  const _ChapterTile({
    required this.chapter,
    required this.index,
    required this.unlocked,
    required this.done,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = done
        ? const Color(0xFF2E7D32)
        : unlocked
            ? const Color(0xFF1565C0)
            : const Color(0xFF1A1A2E);

    final borderColor = done
        ? const Color(0xFF4CAF50)
        : unlocked
            ? const Color(0xFF42A5F5)
            : const Color(0xFF2A2A3E);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: unlocked ? 0.35 : 0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            // Number bubble
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: done
                    ? const Color(0xFF4CAF50).withValues(alpha: 0.3)
                    : unlocked
                        ? const Color(0xFF42A5F5).withValues(alpha: 0.3)
                        : Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: done
                    ? const Icon(Icons.check, color: Color(0xFF4CAF50), size: 18)
                    : unlocked
                        ? Text(chapter.emoji, style: const TextStyle(fontSize: 18))
                        : const Icon(Icons.lock, color: Colors.white24, size: 16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '$index. ${chapter.title}',
                        style: TextStyle(
                          color: unlocked ? Colors.white : Colors.white30,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 6),
                      _TypeChip(chapter.type),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    chapter.description,
                    style: TextStyle(
                      color: unlocked ? Colors.white54 : Colors.white24,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (unlocked && !done)
              const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final _ChapterType type;
  const _TypeChip(this.type);

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (type) {
      _ChapterType.puzzle  => ('Задача', const Color(0xFF7B1FA2)),
      _ChapterType.opening => ('Дебют', const Color(0xFF00695C)),
      _ChapterType.endgame => ('Эндшпиль', const Color(0xFF4E342E)),
      _ChapterType.theory  => ('Теория', const Color(0xFF1565C0)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
    );
  }
}

// ── Theory screen (for basic rules chapter) ──────────────────────────────────

class _TheoryScreen extends StatelessWidget {
  final _Chapter chapter;
  const _TheoryScreen({required this.chapter});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: Text(chapter.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(chapter.emoji,
                  style: const TextStyle(fontSize: 64)),
            ),
            const SizedBox(height: 24),
            const Text('Как ходят фигуры',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ..._rules.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.$1, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.$2,
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.bold)),
                            Text(r.$3,
                                style: const TextStyle(color: Colors.white60, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Понял, продолжить!', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _rules = [
    ('♟', 'Пешка', 'Ходит вперёд на 1 клетку (первый ход — на 2). Бьёт по диагонали.'),
    ('♜', 'Ладья', 'Ходит на любое количество клеток по горизонтали или вертикали.'),
    ('♞', 'Конь', 'Ходит буквой Г (2+1). Единственная фигура, перепрыгивающая другие.'),
    ('♝', 'Слон', 'Ходит на любое количество клеток по диагонали.'),
    ('♛', 'Ферзь', 'Самая сильная фигура — ходит как ладья и слон вместе.'),
    ('♚', 'Король', 'Ходит на 1 клетку в любом направлении. Нельзя ходить под шах.'),
  ];
}
