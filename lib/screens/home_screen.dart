import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/game_model.dart';
import '../services/elo_service.dart';
import '../services/play_streak_service.dart';
import '../services/stats_service.dart';
import '../services/achievement_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import 'achievement_screen.dart';
import 'blunder_trainer_screen.dart';
import 'campaign_screen.dart';
import 'challenge_screen.dart';
import 'daily_puzzle_screen.dart';
import 'endgame_training_screen.dart';
import 'game_history_screen.dart';
import 'game_screen.dart';
import 'opening_stats_screen.dart';
import 'opening_training_screen.dart';
import 'position_editor_screen.dart';
import 'puzzle_rush_screen.dart';
import 'puzzle_screen.dart';
import '../services/saved_game_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SavedGame? _savedGame;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final g = await SavedGameService().load();
    if (mounted) setState(() => _savedGame = g);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F0E17), Color(0xFF1A1A2E), Color(0xFF16213E)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              children: [
                _buildHeader(context),
                const SizedBox(height: 10),
                if (_savedGame != null) ...[
                  _ContinueCard(
                    saved: _savedGame!,
                    onTap: () {
                      context.read<GameModel>().resumeGame(_savedGame!);
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const GameScreen()))
                          .then((_) => _loadSaved());
                    },
                    onDismiss: () async {
                      await SavedGameService().clear();
                      setState(() => _savedGame = null);
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                Expanded(
                  flex: 28,
                  child: _ModeCard(
                    icon: '♟',
                    title: 'Против ИИ',
                    subtitle: '8 уровней • выбор цвета • таймер',
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
                    ),
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => _AISettingsDialog(onReturn: _loadSaved),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  flex: 28,
                  child: _ModeCard(
                    icon: '♞',
                    title: '2 игрока',
                    subtitle: 'Играйте с другом на одном устройстве',
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1565C0), Color(0xFF0D47A1)],
                    ),
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => _TwoPlayerDialog(onReturn: _loadSaved),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  flex: 28,
                  child: _ModeCard(
                    icon: '♜',
                    title: 'Задачи',
                    subtitle: 'Тренируйте тактику — маты и комбинации',
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PuzzleListScreen()),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  flex: 20,
                  child: Row(
                    children: [
                      Expanded(
                        child: _SmallCard(
                          icon: '📅',
                          title: 'Задача дня',
                          color: const Color(0xFF1565C0),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const DailyPuzzleScreen())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '📖',
                          title: 'Дебюты',
                          color: const Color(0xFF00695C),
                          onTap: () => showModalBottomSheet(
                            context: context,
                            backgroundColor: const Color(0xFF16213E),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                            ),
                            builder: (_) => Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Text('📖', style: TextStyle(fontSize: 22)),
                                    title: const Text('Тренажёр дебютов', style: TextStyle(color: Colors.white)),
                                    subtitle: const Text('Учите дебюты шаг за шагом', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                    onTap: () {
                                      Navigator.pop(context);
                                      Navigator.push(context, MaterialPageRoute(builder: (_) => const OpeningListScreen()));
                                    },
                                  ),
                                  ListTile(
                                    leading: const Text('📊', style: TextStyle(fontSize: 22)),
                                    title: const Text('Статистика по дебютам', style: TextStyle(color: Colors.white)),
                                    subtitle: const Text('Где побеждаете, где проигрываете', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                    onTap: () {
                                      Navigator.pop(context);
                                      Navigator.push(context, MaterialPageRoute(builder: (_) => const OpeningStatsScreen()));
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '♟',
                          title: 'Эндшпиль',
                          color: const Color(0xFF4E342E),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const EndgameListScreen())),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  flex: 20,
                  child: Row(
                    children: [
                      Expanded(
                        child: _SmallCard(
                          icon: '🔍',
                          title: 'Найди зевок',
                          color: const Color(0xFFB71C1C),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const BlunderTrainerScreen())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '⚡',
                          title: 'Пазл-раш',
                          color: const Color(0xFF6A1B9A),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const PuzzleRushScreen())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '⚔',
                          title: 'Челлендж',
                          color: const Color(0xFF880E4F),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ChallengeScreen())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '🗺',
                          title: 'Путь новичка',
                          color: const Color(0xFF1A237E),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const CampaignScreen())),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  flex: 20,
                  child: Row(
                    children: [
                      Expanded(
                        child: _SmallCard(
                          icon: '🏆',
                          title: 'Достижения',
                          color: const Color(0xFF5D4037),
                          badge: _AchievementBadge(),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AchievementScreen())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '🔊',
                          title: 'Звук',
                          color: const Color(0xFF37474F),
                          onTap: () => _showSoundThemeDialog(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '♟',
                          title: 'Расстановка',
                          color: const Color(0xFF283593),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const PositionEditorScreen())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SmallCard(
                          icon: '📜',
                          title: 'История',
                          color: const Color(0xFF1A237E),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const GameHistoryScreen())),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        const Text('♔', style: TextStyle(fontSize: 36)),
        const SizedBox(width: 8),
        const Text(
          'Chess Free',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: () => _showAbout(context),
          icon: const Icon(Icons.info_outline, color: Colors.white38, size: 20),
          tooltip: 'О приложении',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
        _PlayStreakBadge(),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => _showStats(context),
          child: _EloBadge(),
        ),
      ],
    );
  }

  void _showStats(BuildContext context) {
    showDialog(context: context, builder: (_) => const _StatsDialog());
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Chess Free',
      applicationVersion: '1.0.0',
      applicationIcon: const Text('♔', style: TextStyle(fontSize: 40)),
      applicationLegalese:
          'Chess Free — бесплатная шахматная игра без рекламы и покупок.\n\n'
          'Распространяется под лицензией GNU GPLv3, так как использует '
          'шахматный движок Stockfish (тоже GPLv3), работающий прямо на устройстве.\n\n'
          'Исходный код приложения: https://github.com/rawshanoff/chess-free\n'
          'Исходный код Stockfish: https://github.com/official-stockfish/Stockfish',
      children: [
        TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Chess Free',
            applicationVersion: '1.0.0',
          ),
          child: const Text('Лицензии открытого ПО'),
        ),
      ],
    );
  }

  void _showSoundThemeDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => const _SoundThemeDialog());
  }
}

// ── AI Dialog ────────────────────────────────────────────────────────────────

class _AISettingsDialog extends StatefulWidget {
  final VoidCallback? onReturn;
  const _AISettingsDialog({this.onReturn});
  @override
  State<_AISettingsDialog> createState() => _AISettingsDialogState();
}

class _AISettingsDialogState extends State<_AISettingsDialog> {
  late int _level;
  late PlayerColor _color;
  late TimeControl _time;
  bool _randomColor = false;

  @override
  void initState() {
    super.initState();
    final s = SettingsService();
    _level = s.aiLevel;
    _color = s.aiColor == 'black' ? PlayerColor.black : PlayerColor.white;
    _time = TimeControl.options[s.timeControlIndex.clamp(0, TimeControl.options.length - 1)];
  }


  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Против ИИ', style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  botPersonas[_level].emoji,
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        botPersonas[_level].name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        botPersonas[_level].tagline,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12),
                      ),
                      Text(
                        aiLevelNames[_level],
                        style: const TextStyle(
                            color: Color(0xFF4CAF50), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Slider(
              value: _level.toDouble(),
              min: 1, max: 8, divisions: 7,
              activeColor: const Color(0xFF4CAF50),
              label: botPersonas[_level].name,
              onChanged: (v) => setState(() => _level = v.round()),
            ),
            const SizedBox(height: 8),
            const Text('Играть за:', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            Row(
              children: [
                _ColorBtn(
                  label: '♔ Белые',
                  selected: !_randomColor && _color == PlayerColor.white,
                  onTap: () => setState(() { _color = PlayerColor.white; _randomColor = false; }),
                ),
                const SizedBox(width: 8),
                _ColorBtn(
                  label: '♚ Чёрные',
                  selected: !_randomColor && _color == PlayerColor.black,
                  onTap: () => setState(() { _color = PlayerColor.black; _randomColor = false; }),
                ),
                const SizedBox(width: 8),
                _ColorBtn(
                  label: '🎲 Случайно',
                  selected: _randomColor,
                  onTap: () => setState(() => _randomColor = true),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Контроль времени:', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            _TimeControlPicker(
              selected: _time,
              onChanged: (t) => setState(() => _time = t),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            Navigator.pop(context);
            final color = _randomColor
                ? (DateTime.now().millisecondsSinceEpoch % 2 == 0
                    ? PlayerColor.white
                    : PlayerColor.black)
                : _color;
            context.read<GameModel>().startVsAI(
              level: _level,
              playerColor: color,
              timeControl: _time,
            );
            Navigator.push(context, MaterialPageRoute(builder: (_) => const GameScreen()))
                .then((_) => widget.onReturn?.call());
          },
          child: const Text('Играть'),
        ),
      ],
    );
  }
}

// ── 2-Player Dialog ───────────────────────────────────────────────────────────

class _TwoPlayerDialog extends StatefulWidget {
  final VoidCallback? onReturn;
  const _TwoPlayerDialog({this.onReturn});
  @override
  State<_TwoPlayerDialog> createState() => _TwoPlayerDialogState();
}

// Handicap options for two-player mode
class _Handicap {
  final String label;
  final String? fen;
  const _Handicap(this.label, this.fen);
}

const _handicaps = [
  _Handicap('Нет гандикапа', null),
  _Handicap('Белые −♞ (без коня)',  'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKB1R w KQkq - 0 1'),
  _Handicap('Белые −♜ (без ладьи)', 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/1NBQKBNR w Kkq - 0 1'),
  _Handicap('Чёрные −♞ (без коня)',  'rnbqkb1r/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1'),
  _Handicap('Чёрные −♜ (без ладьи)', 'rnbqkbn1/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQq - 0 1'),
];

class _TwoPlayerDialogState extends State<_TwoPlayerDialog> {
  TimeControl _time = TimeControl.none;
  int _handicapIdx = 0;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('2 игрока', style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Контроль времени:', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            _TimeControlPicker(
              selected: _time,
              onChanged: (t) => setState(() => _time = t),
            ),
            const SizedBox(height: 16),
            const Text('Гандикап:', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 4),
            const Text(
              'Сильный игрок начинает без фигуры',
              style: TextStyle(color: Colors.white38, fontSize: 11),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(_handicaps.length, (i) {
                final selected = _handicapIdx == i;
                return GestureDetector(
                  onTap: () => setState(() => _handicapIdx = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFF1565C0) : const Color(0xFF0F0E17),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected ? const Color(0xFF42A5F5) : Colors.white24,
                      ),
                    ),
                    child: Text(
                      _handicaps[i].label,
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1565C0),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            Navigator.pop(context);
            context.read<GameModel>().startTwoPlayers(
              timeControl: _time,
              startFen: _handicaps[_handicapIdx].fen,
            );
            Navigator.push(context, MaterialPageRoute(builder: (_) => const GameScreen()))
                .then((_) => widget.onReturn?.call());
          },
          child: const Text('Играть'),
        ),
      ],
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────

/// Button that shows selected time and opens a full-screen time picker dialog.
class _TimeControlPicker extends StatelessWidget {
  final TimeControl selected;
  final ValueChanged<TimeControl> onChanged;

  const _TimeControlPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final result = await showDialog<TimeControl>(
          context: context,
          builder: (_) => _TimeControlDialog(selected: selected),
        );
        if (result != null) onChanged(result);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F0E17),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            const Icon(Icons.timer_outlined, color: Colors.white54, size: 18),
            const SizedBox(width: 10),
            Text(
              selected.label == '∞' ? 'Без таймера' : selected.label,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Colors.white38, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Full-screen time control selection dialog.
class _TimeControlDialog extends StatefulWidget {
  final TimeControl selected;
  const _TimeControlDialog({required this.selected});

  @override
  State<_TimeControlDialog> createState() => _TimeControlDialogState();
}

class _TimeControlDialogState extends State<_TimeControlDialog> {
  late TimeControl _current;

  static const _groups = [
    (Icons.timer_off_outlined, 'Без таймера', <TimeControl>[TimeControl.none]),
    (Icons.rocket_launch, 'Пуля', <TimeControl>[
      TimeControl.bullet_30s, TimeControl.bullet_20s1,
      TimeControl.bullet0, TimeControl.bullet1, TimeControl.bullet2,
    ]),
    (Icons.flash_on, 'Блиц', <TimeControl>[
      TimeControl.blitz3_0, TimeControl.blitz3,
      TimeControl.blitz5_0, TimeControl.blitz5_5, TimeControl.blitz5,
    ]),
    (Icons.hourglass_bottom, 'Рапид', <TimeControl>[
      TimeControl.rapid10, TimeControl.rapid10_5,
      TimeControl.rapid15, TimeControl.rapid20,
      TimeControl.rapid30, TimeControl.classic,
    ]),
  ];

  @override
  void initState() {
    super.initState();
    _current = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 8, 4),
            child: Row(
              children: [
                const Text('Выбрать время',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          // Groups
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _groups.map((g) {
                  final (icon, label, options) = g;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(icon, color: const Color(0xFFF6C90E), size: 16),
                            const SizedBox(width: 6),
                            Text(label,
                                style: const TextStyle(
                                    color: Color(0xFFF6C90E),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.4,
                          children: options.map((tc) {
                            final isSel = tc.label == _current.label;
                            return GestureDetector(
                              onTap: () {
                                setState(() => _current = tc);
                                Navigator.pop(context, tc);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 120),
                                decoration: BoxDecoration(
                                  color: isSel
                                      ? const Color(0xFF4CAF50)
                                      : const Color(0xFF0D1B2A),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSel
                                        ? const Color(0xFF4CAF50)
                                        : Colors.white24,
                                    width: isSel ? 1.5 : 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    tc.label == '∞' ? 'Без лимита' : tc.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isSel ? Colors.white : Colors.white70,
                                      fontSize: 13,
                                      fontWeight: isSel
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ColorBtn({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF4CAF50) : const Color(0xFF0F0E17),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? const Color(0xFF4CAF50) : Colors.white24,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white60,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Play streak badge ─────────────────────────────────────────────────────────

class _PlayStreakBadge extends StatefulWidget {
  @override
  State<_PlayStreakBadge> createState() => _PlayStreakBadgeState();
}

class _PlayStreakBadgeState extends State<_PlayStreakBadge> {
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    PlayStreakService().getStats().then((s) {
      if (mounted) setState(() => _streak = s.streak);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watch<GameModel>();
    PlayStreakService().getStats().then((s) {
      if (mounted) setState(() => _streak = s.streak);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_streak < 2) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2838),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFF9800).withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔥', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 4),
          Text(
            '$_streak дн.',
            style: const TextStyle(
              color: Color(0xFFFF9800),
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ── ELO badge ─────────────────────────────────────────────────────────────────

class _EloBadge extends StatefulWidget {
  @override
  State<_EloBadge> createState() => _EloBadgeState();
}

class _EloBadgeState extends State<_EloBadge> {
  int _elo = EloService().rating;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-read on rebuild in case it changed after a game
    setState(() => _elo = EloService().rating);
  }

  @override
  Widget build(BuildContext context) {
    // Listen to GameModel changes so ELO updates after a game ends
    context.watch<GameModel>();
    final elo = EloService().rating;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2838),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF6C90E).withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events, color: Color(0xFFF6C90E), size: 15),
          const SizedBox(width: 5),
          Text(
            'ELO $elo',
            style: const TextStyle(
              color: Color(0xFFF6C90E),
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.bar_chart, color: Color(0xFFF6C90E), size: 15),
        ],
      ),
    );
  }
}

// ── Stats Dialog ─────────────────────────────────────────────────────────────

class _StatsDialog extends StatefulWidget {
  const _StatsDialog();
  @override
  State<_StatsDialog> createState() => _StatsDialogState();
}

class _StatsDialogState extends State<_StatsDialog> {
  Map<String, int>? _stats;

  @override
  void initState() {
    super.initState();
    StatsService().load().then((s) => setState(() => _stats = s));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.bar_chart, color: Color(0xFFF6C90E)),
          SizedBox(width: 8),
          Text('Статистика', style: TextStyle(color: Colors.white)),
        ],
      ),
      content: _stats == null
          ? const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator(color: Color(0xFFF6C90E))),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ELO row
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6C90E).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF6C90E).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events, color: Color(0xFFF6C90E), size: 22),
                      const SizedBox(width: 10),
                      const Text('Рейтинг ELO',
                          style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const Spacer(),
                      Text(
                        '${EloService().rating}',
                        style: const TextStyle(
                          color: Color(0xFFF6C90E),
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                _Section(
                  title: 'Против ИИ',
                  icon: '♟',
                  rows: [
                    ('Победы',    _stats!['ai_wins']!,   const Color(0xFF4CAF50)),
                    ('Поражения', _stats!['ai_losses']!, Colors.redAccent),
                    ('Ничьи',     _stats!['ai_draws']!,  Colors.white54),
                  ],
                ),
                const SizedBox(height: 16),
                _Section(
                  title: '2 игрока',
                  icon: '♞',
                  rows: [
                    ('Белые побед.',  _stats!['pvp_white']!, Colors.white70),
                    ('Чёрные побед.', _stats!['pvp_black']!, const Color(0xFF90A4AE)),
                    ('Ничьи',         _stats!['pvp_draws']!, Colors.white54),
                  ],
                ),
                const SizedBox(height: 16),
                _Section(
                  title: 'Задачи',
                  icon: '♜',
                  rows: [
                    ('Решено',   _stats!['puzzles']!,          const Color(0xFFAB47BC)),
                    ('Серия',    _stats!['puzzle_streak']!,     const Color(0xFFF6C90E)),
                    ('Рекорд',   _stats!['puzzle_best']!,       const Color(0xFFFF9800)),
                  ],
                ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () async {
            await StatsService().reset();
            await EloService().reset();
            if (!mounted) return;
            final fresh = await StatsService().load();
            setState(() => _stats = fresh);
          },
          child: const Text('Сбросить', style: TextStyle(color: Colors.red)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String icon;
  final List<(String, int, Color)> rows;
  const _Section({required this.title, required this.icon, required this.rows});

  @override
  Widget build(BuildContext context) {
    final total = rows.fold(0, (s, r) => s + r.$2);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('$total игр',
                  style: const TextStyle(color: Colors.white30, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          // Progress bar
          if (total > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Row(
                children: rows.map((r) {
                  final frac = r.$2 / total;
                  return Flexible(
                    flex: (frac * 1000).round().clamp(1, 1000),
                    child: Container(height: 6, color: r.$3),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
          ],
          ...rows.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: r.$3, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(r.$1,
                        style: const TextStyle(color: Colors.white60, fontSize: 13)),
                    const Spacer(),
                    Text('${r.$2}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final Gradient gradient;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                      style: const TextStyle(
                        color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75), fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Small card (3 per row) ────────────────────────────────────────────────────

class _SmallCard extends StatelessWidget {
  final String icon;
  final String title;
  final Color color;
  final VoidCallback onTap;
  final Widget? badge;

  const _SmallCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(icon, style: const TextStyle(fontSize: 24)),
                const SizedBox(height: 4),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null)
            Positioned(top: 4, right: 4, child: badge!),
        ],
      ),
    );
  }
}

class _AchievementBadge extends StatefulWidget {
  @override
  State<_AchievementBadge> createState() => _AchievementBadgeState();
}

class _AchievementBadgeState extends State<_AchievementBadge> {
  int _count = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    AchievementService().loadAll().then((list) {
      if (mounted) setState(() {
        _count = list.where((a) => a.unlocked).length;
        _total = list.length;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_total == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF6C90E),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$_count/$_total',
        style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }
}

// ── Sound theme dialog ────────────────────────────────────────────────────────

class _SoundThemeDialog extends StatefulWidget {
  const _SoundThemeDialog();
  @override
  State<_SoundThemeDialog> createState() => _SoundThemeDialogState();
}

class _SoundThemeDialogState extends State<_SoundThemeDialog> {
  SoundTheme _selected = SoundService().theme;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Звуковая тема', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: SoundTheme.values.map((t) {
          final selected = _selected == t;
          return GestureDetector(
            onTap: () {
              setState(() => _selected = t);
              SoundService().setTheme(t);
              SettingsService().setSoundThemeName(t.label);
              SoundService().play(ChessSound.move);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? Colors.white54 : Colors.white12,
                ),
              ),
              child: Row(
                children: [
                  _themeIcon(t),
                  const SizedBox(width: 12),
                  Text(
                    t.label,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  if (selected) ...[
                    const Spacer(),
                    const Icon(Icons.check, color: Colors.white, size: 18),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    );
  }

  Widget _themeIcon(SoundTheme t) {
    const icons = {
      SoundTheme.classic: '🎵',
      SoundTheme.wood:    '🪵',
      SoundTheme.metal:   '⚡',
      SoundTheme.minimal: '🔕',
    };
    return Text(icons[t] ?? '🎵', style: const TextStyle(fontSize: 22));
  }
}

// ── Continue game card ────────────────────────────────────────────────────────

class _ContinueCard extends StatelessWidget {
  final SavedGame saved;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _ContinueCard({
    required this.saved,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1B3A5C), Color(0xFF0D2137)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF58A6FF).withValues(alpha: 0.4)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF58A6FF).withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF58A6FF).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Color(0xFF58A6FF), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Продолжить партию',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(saved.subtitle,
                        style: const TextStyle(
                            color: Color(0xFF58A6FF), fontSize: 11)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDismiss,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(Icons.close,
                      color: Colors.white.withValues(alpha: 0.4), size: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
