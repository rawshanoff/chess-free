import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:chess/chess.dart' as ch;
import '../models/game_model.dart';
import '../services/elo_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../widgets/chess_board.dart';
import 'game_review_screen.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Consumer<GameModel>(
          builder: (_, model, _w) {
            if (model.inAnalysis) {
              final idx = model.analysisIndex;
              final total = model.analysisMoveCount - 1;
              return Text(
                'Анализ · $idx/$total',
                style: const TextStyle(fontSize: 15, color: Color(0xFF58A6FF)),
              );
            }
            return Text(
              model.turnText,
              style: TextStyle(
                fontSize: 14,
                color: model.isGameOver
                    ? const Color(0xFFFFC107)
                    : model.status == GameStatus.check
                        ? Colors.orangeAccent
                        : Colors.white,
                fontWeight: model.isGameOver ? FontWeight.bold : FontWeight.normal,
              ),
            );
          },
        ),
        centerTitle: true,
      ),
      body: Consumer<GameModel>(
        builder: (context, model, _) {
          final topIsWhite = model.boardFlipped;
          final bottomIsWhite = !model.boardFlipped;

          return Column(
            children: [
              if (model.mode != GameMode.puzzle)
                _EvalBar(score: model.evalScore, flipped: model.boardFlipped),
              _PlayerBar(
                label: (model.mode == GameMode.vsAI || model.mode == GameMode.challenge)
                    ? (topIsWhite ? 'Вы' : '${botPersonas[model.aiLevel].emoji} ${botPersonas[model.aiLevel].name}')
                    : (topIsWhite ? 'Белые' : 'Чёрные'),
                isWhiteSide: topIsWhite,
                isActive: model.hasTimer &&
                    model.isWhiteTurnNow == topIsWhite &&
                    !model.isGameOver,
                timeSeconds: topIsWhite ? model.whiteTime : model.blackTime,
                showTimer: model.hasTimer,
                isLowTime: model.isLowTime(topIsWhite),
                isThinking: model.aiThinking &&
                    (model.mode == GameMode.vsAI || model.mode == GameMode.challenge) &&
                    model.isWhiteTurnNow == topIsWhite,
              ),
              _OpeningBanner(name: model.openingName),
              if (model.mode == GameMode.challenge && model.challengeType != null)
                _ChallengeBanner(model: model),
              _MoveHistoryBar(
                history: model.moveHistory,
                onMoveTap: model.moveHistory.isNotEmpty
                    ? (idx) => model.goToMoveAnalysis(idx)
                    : null,
                analysisIndex: model.inAnalysis ? model.analysisIndex : null,
              ),
              Expanded(
                child: Align(
                  alignment: model.boardPosition == 'top'
                      ? Alignment.topCenter
                      : model.boardPosition == 'bottom'
                          ? Alignment.bottomCenter
                          : Alignment.center,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Stack(
                        children: [
                          ChessBoardWidget(
                            game: model.displayGame,
                            onTap: model.inAnalysis ? (_) {} : model.onSquareTap,
                            selectedSquare:
                                model.inAnalysis ? null : model.selectedSquare,
                            legalTargets:
                                model.inAnalysis ? const [] : model.legalTargets,
                            flipped: model.boardFlipped,
                            lastFrom: model.inAnalysis
                                ? model.analysisLastFrom
                                : model.lastFrom,
                            lastTo: model.inAnalysis
                                ? model.analysisLastTo
                                : model.lastTo,
                            hintFrom: model.inAnalysis ? null : model.hintFrom,
                            hintTo: model.inAnalysis ? null : model.hintTo,
                            arrowFrom:
                                (model.inAnalysis || !model.aiThinking)
                                    ? null
                                    : model.aiArrowFrom,
                            arrowTo:
                                (model.inAnalysis || !model.aiThinking)
                                    ? null
                                    : model.aiArrowTo,
                            lightSquare: Color(model.boardTheme.light),
                            darkSquare: Color(model.boardTheme.dark),
                            pieceTheme: model.pieceTheme,
                          ),
                          if (model.awaitingPromotion)
                            _PromotionOverlay(
                              isWhite: model.isWhiteTurnNow,
                              flipped: model.boardFlipped,
                              toSquare: model.promotionTo!,
                              onPick: (p) =>
                                  context.read<GameModel>().completePromotion(p),
                              onCancel: () =>
                                  context.read<GameModel>().cancelPromotion(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _PlayerBar(
                label: (model.mode == GameMode.vsAI || model.mode == GameMode.challenge)
                    ? (bottomIsWhite ? 'Вы' : '${botPersonas[model.aiLevel].emoji} ${botPersonas[model.aiLevel].name}')
                    : (bottomIsWhite ? 'Белые' : 'Чёрные'),
                isWhiteSide: bottomIsWhite,
                isActive: model.hasTimer &&
                    model.isWhiteTurnNow == bottomIsWhite &&
                    !model.isGameOver,
                timeSeconds: bottomIsWhite ? model.whiteTime : model.blackTime,
                showTimer: model.hasTimer,
                isLowTime: model.isLowTime(bottomIsWhite),
                isThinking: model.aiThinking &&
                    (model.mode == GameMode.vsAI || model.mode == GameMode.challenge) &&
                    model.isWhiteTurnNow == bottomIsWhite,
              ),
              if (model.mode == GameMode.challenge && model.isChallengeOver)
                _ChallengeResultPanel(model: model)
              else if (model.isGameOver) _GameOverPanel(model: model),
              _GameToolbar(model: model),
            ],
          );
        },
      ),
    );
  }
}

// ── Game toolbar ──────────────────────────────────────────────────────────────

class _GameToolbar extends StatelessWidget {
  final GameModel model;
  const _GameToolbar({required this.model});

  @override
  Widget build(BuildContext context) {
    final inAnalysis = model.inAnalysis;
    final canBack = inAnalysis
        ? model.analysisIndex > 0
        : model.canUndo;
    final canFwd = inAnalysis
        ? model.analysisIndex < model.analysisMoveCount - 1
        : model.canRedo;

    return Container(
      color: const Color(0xFF0A0910),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _ToolBtn(
                icon: Icons.skip_previous,
                label: inAnalysis || model.mode != GameMode.vsAI
                    ? 'Назад'
                    : 'Назад (${model.undosRemaining})',
                enabled: canBack,
                onTap: () => inAnalysis
                    ? model.stepBackAnalysis()
                    : model.undoMove(),
              ),
            ),
            Expanded(
              child: _ToolBtn(
                icon: Icons.skip_next,
                label: 'Вперёд',
                enabled: canFwd,
                onTap: () => inAnalysis
                    ? model.stepForwardAnalysis()
                    : model.redoMove(),
              ),
            ),
            Expanded(
              child: _ToolBtn(
                icon: model.hintLoading ? null : Icons.lightbulb_outline,
                loading: model.hintLoading,
                label: 'Подсказка',
                highlighted: model.hintFrom != null,
                enabled: !model.hintLoading &&
                    !model.isGameOver &&
                    model.isPlayerTurn &&
                    !inAnalysis,
                onTap: () => model.requestHint(),
              ),
            ),
            Expanded(
              child: _ToolBtn(
                icon: Icons.menu,
                label: 'Меню',
                enabled: true,
                onTap: () => _showMenu(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16213E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _GameMenuSheet(model: model),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool enabled;
  final bool highlighted;
  final bool loading;
  final VoidCallback? onTap;

  const _ToolBtn({
    required this.label,
    required this.enabled,
    this.icon,
    this.highlighted = false,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? Colors.white24
        : highlighted
            ? const Color(0xFFF6C90E)
            : Colors.white70;

    return InkWell(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFF6C90E),
                    ),
                  )
                : Icon(icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Game menu bottom sheet ────────────────────────────────────────────────────

class _GameMenuSheet extends StatefulWidget {
  final GameModel model;
  const _GameMenuSheet({required this.model});

  @override
  State<_GameMenuSheet> createState() => _GameMenuSheetState();
}

class _GameMenuSheetState extends State<_GameMenuSheet> {
  bool _soundOn = SoundService().enabled;

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final inAnalysis = model.inAnalysis;
    final gameOver = model.isGameOver;
    final isPuzzle = model.mode == GameMode.puzzle;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white30,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 6),
          // Sound toggle
          _MenuToggle(
            icon: _soundOn ? Icons.volume_up : Icons.volume_off,
            label: 'Звук',
            value: _soundOn,
            onChanged: (v) {
              setState(() => _soundOn = v);
              SoundService().enabled = v;
              SettingsService().setSoundEnabled(v);
            },
          ),
          _MenuItem(
            icon: Icons.format_list_numbered,
            label: 'История ходов',
            onTap: () {
              Navigator.pop(context);
              _showHistory(context);
            },
          ),
          _MenuItem(
            icon: Icons.swap_vert,
            label: 'Поворот доски',
            onTap: () {
              Navigator.pop(context);
              model.flipBoard();
            },
          ),
          _MenuItem(
            icon: Icons.upload_rounded,
            label: 'Экспорт FEN / PGN',
            onTap: () {
              Navigator.pop(context);
              _showExport(context, model);
            },
          ),
          _MenuItem(
            icon: Icons.download_rounded,
            label: 'Импорт FEN',
            onTap: () {
              Navigator.pop(context);
              _showImport(context, model);
            },
          ),
          if (!inAnalysis && gameOver)
            _MenuItem(
              icon: Icons.analytics_outlined,
              label: 'Анализ партии',
              onTap: () {
                Navigator.pop(context);
                model.enterAnalysis();
              },
            ),
          if (inAnalysis)
            _MenuItem(
              icon: Icons.close,
              label: 'Выйти из анализа',
              onTap: () {
                Navigator.pop(context);
                model.exitAnalysis();
              },
            ),
          if (inAnalysis) ...[
            _MenuItem(
              icon: Icons.first_page,
              label: 'К началу партии',
              onTap: () {
                Navigator.pop(context);
                model.goToStartAnalysis();
              },
            ),
            _MenuItem(
              icon: Icons.last_page,
              label: 'К концу партии',
              onTap: () {
                Navigator.pop(context);
                model.goToEndAnalysis();
              },
            ),
          ],
          if (isPuzzle)
            _MenuItem(
              icon: Icons.refresh,
              label: 'Повторить задачу',
              onTap: () {
                Navigator.pop(context);
                model.retryPuzzle();
              },
            )
          else
            _MenuItem(
              icon: Icons.refresh,
              label: 'Заново',
              onTap: () {
                Navigator.pop(context);
                _restart(context, model);
              },
            ),
          if (!gameOver && !isPuzzle)
            _MenuItem(
              icon: Icons.flag_outlined,
              label: 'Сдаться',
              color: Colors.redAccent,
              onTap: () {
                Navigator.pop(context);
                _resign(context, model);
              },
            ),
          _MenuItem(
            icon: Icons.palette_outlined,
            label: 'Тема доски',
            onTap: () {
              Navigator.pop(context);
              _showTheme(context, model);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _showHistory(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16213E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _HistorySheet(history: widget.model.moveHistory),
    );
  }

  void _showExport(BuildContext context, GameModel model) {
    showDialog(
      context: context,
      builder: (_) => _ExportDialog(model: model),
    );
  }

  void _showImport(BuildContext context, GameModel model) {
    showDialog(
      context: context,
      builder: (_) => _ImportDialog(model: model),
    );
  }

  void _restart(BuildContext context, GameModel model) {
    if (model.mode == GameMode.vsAI) {
      model.startVsAI(
        level: model.aiLevel,
        playerColor: model.playerColor,
        timeControl: model.timeControl,
      );
    } else if (model.mode == GameMode.challenge) {
      model.startChallenge(model.challengeType!);
    } else {
      model.startTwoPlayers(timeControl: model.timeControl);
    }
  }

  void _resign(BuildContext context, GameModel model) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Сдаться?', style: TextStyle(color: Colors.white)),
        content: const Text('Вы уверены?',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Нет', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              model.resign();
            },
            child: const Text('Сдаться'),
          ),
        ],
      ),
    );
  }

  void _showTheme(BuildContext context, GameModel model) {
    showDialog(
      context: context,
      builder: (ctx) => _ThemeDialog(model: model),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white70;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: c, size: 22),
            const SizedBox(width: 16),
            Text(label, style: TextStyle(color: c, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

class _MenuToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _MenuToggle({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 22),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 15)),
          const Spacer(),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: const Color(0xFF4CAF50),
          ),
        ],
      ),
    );
  }
}

// ── History sheet ─────────────────────────────────────────────────────────────

class _HistorySheet extends StatelessWidget {
  final List<String> history;
  const _HistorySheet({required this.history});

  static const _wPieces = {'N': '♘', 'B': '♗', 'R': '♖', 'Q': '♕', 'K': '♔', 'O': '♔'};
  static const _bPieces = {'N': '♞', 'B': '♝', 'R': '♜', 'Q': '♛', 'K': '♚', 'O': '♚'};

  String _icon(String san, bool isWhite) {
    final key = san.isNotEmpty ? san[0].toUpperCase() : '';
    final map = isWhite ? _wPieces : _bPieces;
    return map[key] ?? (isWhite ? '♙' : '♟');
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      minChildSize: 0.3,
      builder: (_, controller) => Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white30,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
            child: Row(
              children: [
                const Text('История ходов',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12),
          Expanded(
            child: history.isEmpty
                ? const Center(
                    child: Text('Ходов пока нет',
                        style: TextStyle(color: Colors.white38)))
                : ListView.builder(
                    controller: controller,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: (history.length / 2).ceil(),
                    itemBuilder: (_, i) {
                      final white = history[i * 2];
                      final black = i * 2 + 1 < history.length
                          ? history[i * 2 + 1]
                          : null;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 30,
                              child: Text(
                                '${i + 1}.',
                                style: const TextStyle(
                                    color: Colors.white38, fontSize: 14),
                              ),
                            ),
                            Expanded(
                              child: Row(
                                children: [
                                  Text(_icon(white, true),
                                      style: const TextStyle(fontSize: 15)),
                                  const SizedBox(width: 4),
                                  Text(white,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            if (black != null)
                              Expanded(
                                child: Row(
                                  children: [
                                    Text(_icon(black, false),
                                        style: const TextStyle(fontSize: 15)),
                                    const SizedBox(width: 4),
                                    Text(black,
                                        style: const TextStyle(
                                            color: Colors.white60, fontSize: 15)),
                                  ],
                                ),
                              )
                            else
                              const Expanded(child: SizedBox()),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Export dialog ─────────────────────────────────────────────────────────────

class _ExportDialog extends StatefulWidget {
  final GameModel model;
  const _ExportDialog({required this.model});

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  bool _showFen = true;

  @override
  Widget build(BuildContext context) {
    final text = _showFen ? widget.model.currentFen : widget.model.currentPgn;
    return AlertDialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Экспорт', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _TabBtn(
                  label: 'FEN',
                  selected: _showFen,
                  onTap: () => setState(() => _showFen = true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TabBtn(
                  label: 'PGN',
                  selected: !_showFen,
                  onTap: () => setState(() => _showFen = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0E17),
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              text.isEmpty ? '(нет ходов)' : text,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Копировать в буфер'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Скопировано!'),
                      duration: Duration(seconds: 1),
                      backgroundColor: Color(0xFF2D4A7A),
                    ),
                  );
                  Navigator.pop(context);
                }
              },
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть', style: TextStyle(color: Colors.white54)),
        ),
      ],
    );
  }
}

// ── Import dialog ─────────────────────────────────────────────────────────────

class _ImportDialog extends StatefulWidget {
  final GameModel model;
  const _ImportDialog({required this.model});

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Импорт FEN', style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Вставьте строку FEN, чтобы загрузить позицию',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 3,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 11),
              filled: true,
              fillColor: const Color(0xFF0F0E17),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              errorText: _error,
              errorStyle: const TextStyle(color: Colors.redAccent),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            icon: const Icon(Icons.paste, size: 16, color: Color(0xFF58A6FF)),
            label: const Text('Вставить из буфера',
                style: TextStyle(color: Color(0xFF58A6FF), fontSize: 13)),
            onPressed: () async {
              final data = await Clipboard.getData('text/plain');
              if (data?.text != null) {
                _ctrl.text = data!.text!.trim();
                setState(() => _error = null);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () {
            final fen = _ctrl.text.trim();
            if (fen.isEmpty) {
              setState(() => _error = 'Введите FEN');
              return;
            }
            try {
              widget.model.importFen(fen);
              Navigator.pop(context);
            } catch (_) {
              setState(() => _error = 'Неверный формат FEN');
            }
          },
          child: const Text('Применить'),
        ),
      ],
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabBtn({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4CAF50) : const Color(0xFF0F0E17),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white54,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Game over panel ───────────────────────────────────────────────────────────

class _GameOverPanel extends StatelessWidget {
  final GameModel model;
  const _GameOverPanel({required this.model});

  void _shareGame(BuildContext context) {
    final mode = model.mode == GameMode.vsAI
        ? 'vs ${botPersonas[model.aiLevel].emoji} ${botPersonas[model.aiLevel].name}'
        : 'vs друг';
    final result = switch (model.status) {
      GameStatus.checkmate => model.mode == GameMode.vsAI
          ? (model.playerColor == PlayerColor.white) == (model.displayGame.turn == ch.Color.BLACK)
              ? '✅ Победа!'
              : '❌ Поражение'
          : 'Мат',
      GameStatus.stalemate => '½ Пат',
      GameStatus.draw      => '½ Ничья',
      GameStatus.resigned  => '🏳️ Сдался',
      GameStatus.timeout   => '⏱ Время вышло',
      _ => '',
    };
    final pgn = model.currentPgn;
    final moves = model.moveHistory.length;
    final text = 'Сыграл в Chess Free $mode\n'
        '$result за $moves ходов\n\n'
        '$pgn\n\n'
        'Играй бесплатно — Chess Free 🎯';
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      color: const Color(0xFF1B2838),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        children: [
          if (model.mode == GameMode.vsAI && model.ratingDisabled)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                '⚠️ Рейтинг не засчитан (использован откат хода)',
                style: TextStyle(color: Colors.orange, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          if (model.mode == GameMode.vsAI && model.lastEloDelta != null)
            _EloChangeRow(
              delta: model.lastEloDelta!,
              newRating: EloService().rating,
            ),
          if (model.mode == GameMode.vsAI && model.adaptiveLevelDelta != 0)
            _AdaptiveSuggestion(delta: model.adaptiveLevelDelta, currentLevel: model.aiLevel),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Ещё раз'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                ),
                onPressed: () {
                  if (model.mode == GameMode.vsAI) {
                    model.startVsAI(
                      level: model.aiLevel,
                      playerColor: model.playerColor,
                      timeControl: model.timeControl,
                    );
                  } else if (model.mode == GameMode.challenge) {
                    model.startChallenge(model.challengeType!);
                  } else {
                    model.startTwoPlayers(timeControl: model.timeControl);
                  }
                },
              ),
              if (model.mode == GameMode.vsAI) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('Реванш'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7B5EA7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                  onPressed: () {
                    final opposite = model.playerColor == PlayerColor.white
                        ? PlayerColor.black
                        : PlayerColor.white;
                    model.startVsAI(
                      level: model.aiLevel,
                      playerColor: opposite,
                      timeControl: model.timeControl,
                    );
                  },
                ),
              ],
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.manage_search, size: 18),
                label: const Text('Разбор'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D4A7A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GameReviewScreen(
                      fens: model.reviewFens,
                      moves: model.moveHistory,
                      playerIsWhite: model.playerColor == PlayerColor.white,
                      isVsAI: model.mode == GameMode.vsAI,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.home, size: 18),
                label: const Text('Меню'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white30),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.share, size: 18),
                label: const Text('Поделиться'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white30),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                ),
                onPressed: () => _shareGame(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Player bar ────────────────────────────────────────────────────────────────

class _PlayerBar extends StatelessWidget {
  final String label;
  final bool isWhiteSide;
  final bool isActive;
  final int timeSeconds;
  final bool showTimer;
  final bool isLowTime;
  final bool isThinking;

  const _PlayerBar({
    required this.label,
    required this.isWhiteSide,
    required this.isActive,
    required this.timeSeconds,
    required this.showTimer,
    required this.isLowTime,
    required this.isThinking,
  });

  @override
  Widget build(BuildContext context) {
    final timerColor = isLowTime
        ? Colors.red
        : isActive
            ? const Color(0xFF4CAF50)
            : Colors.white38;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 52,
      color: isActive ? const Color(0xFF1E3A1E) : const Color(0xFF16213E),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isWhiteSide ? Colors.white : const Color(0xFF1A1A1A),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive ? const Color(0xFF4CAF50) : Colors.white24,
                width: isActive ? 2 : 1,
              ),
            ),
            child: Center(
              child: Text(
                isWhiteSide ? '♔' : '♚',
                style: TextStyle(
                  fontSize: 18,
                  color: isWhiteSide ? Colors.black : Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isActive ? Colors.white : Colors.white60,
                    fontSize: 15,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (isThinking) ...[
                  const SizedBox(width: 10),
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showTimer)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isActive
                    ? (isLowTime
                        ? Colors.red.withValues(alpha: 0.2)
                        : const Color(0xFF1B3A1B))
                    : Colors.black26,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: timerColor.withValues(alpha: 0.5)),
              ),
              child: Text(
                GameModel.formatTime(timeSeconds),
                style: TextStyle(
                  color: timerColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Promotion overlay ─────────────────────────────────────────────────────────

class _PromotionOverlay extends StatelessWidget {
  final bool isWhite;
  final bool flipped;
  final String toSquare;
  final ValueChanged<String> onPick;
  final VoidCallback onCancel;

  const _PromotionOverlay({
    required this.isWhite,
    required this.flipped,
    required this.toSquare,
    required this.onPick,
    required this.onCancel,
  });

  static const _pieces = ['q', 'r', 'b', 'n'];
  static const _wSymbols = {'q': '♕', 'r': '♖', 'b': '♗', 'n': '♘'};
  static const _bSymbols = {'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞'};
  static const _names = {
    'q': 'Ферзь',
    'r': 'Ладья',
    'b': 'Слон',
    'n': 'Конь'
  };

  @override
  Widget build(BuildContext context) {
    final symbols = isWhite ? _wSymbols : _bSymbols;
    final file = toSquare.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final col = flipped ? 7 - file : file;

    return LayoutBuilder(builder: (_, constraints) {
      final sq = constraints.maxWidth / 8;
      final panelW = (sq * 3.4).clamp(0.0, constraints.maxWidth * 0.85);
      final isRank8 = toSquare[1] == '8';
      final showBelow = isRank8 != flipped;

      double left = col * sq - (panelW - sq) / 2;
      left = left.clamp(0, constraints.maxWidth - panelW);

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: onCancel,
              child: Container(
                  color: Colors.black.withValues(alpha: 0.55)),
            ),
          ),
          Positioned(
            left: left,
            top: showBelow ? sq : null,
            bottom: showBelow ? null : sq,
            child: Container(
              width: panelW,
              decoration: BoxDecoration(
                color: const Color(0xFF1E2A3A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      'Превращение',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ..._pieces.map((p) => GestureDetector(
                        onTap: () => onPick(p),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.08)),
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                symbols[p]!,
                                style: TextStyle(
                                  fontSize: sq * 0.55,
                                  color: isWhite
                                      ? Colors.white
                                      : const Color(0xFF1A1A1A),
                                  shadows: [
                                    Shadow(
                                      color: isWhite
                                          ? Colors.black54
                                          : Colors.white70,
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _names[p]!,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

// ── Opening banner ────────────────────────────────────────────────────────────

class _OpeningBanner extends StatelessWidget {
  final String? name;
  const _OpeningBanner({required this.name});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: name == null
          ? const SizedBox.shrink()
          : Container(
              width: double.infinity,
              color: const Color(0xFF0D1117),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              child: Row(
                children: [
                  const Text('📖', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      name!,
                      style: const TextStyle(
                        color: Color(0xFF58A6FF),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ── Eval bar ──────────────────────────────────────────────────────────────────

class _EvalBar extends StatelessWidget {
  final int? score;
  final bool flipped;
  const _EvalBar({required this.score, required this.flipped});

  @override
  Widget build(BuildContext context) {
    final cp = (score ?? 0).clamp(-800, 800);
    final whiteFraction = ((cp + 800) / 1600).clamp(0.0, 1.0);
    final topFraction = flipped ? whiteFraction : 1.0 - whiteFraction;

    final label = score == null
        ? ''
        : score!.abs() >= 800
            ? '#+'
            : '${score! >= 0 ? '+' : ''}${(score! / 100).toStringAsFixed(1)}';

    return SizedBox(
      height: 8,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 8,
            color: const Color(0xFF0A0A1A),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 4),
            child: score == null
                ? const SizedBox.shrink()
                : Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 7,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          Expanded(
            child: LayoutBuilder(builder: (_, c) {
              return Row(children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  width: c.maxWidth * topFraction,
                  height: 8,
                  color: flipped ? Colors.white : const Color(0xFF1A1A1A),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  width: c.maxWidth * (1 - topFraction),
                  height: 8,
                  color: flipped ? const Color(0xFF1A1A1A) : Colors.white,
                ),
              ]);
            }),
          ),
        ],
      ),
    );
  }
}

// ── ELO change row ────────────────────────────────────────────────────────────

class _EloChangeRow extends StatelessWidget {
  final int delta;
  final int newRating;
  const _EloChangeRow({required this.delta, required this.newRating});

  @override
  Widget build(BuildContext context) {
    final positive = delta >= 0;
    final sign = positive ? '+' : '';
    final color = positive ? const Color(0xFF4CAF50) : Colors.redAccent;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.emoji_events, color: Color(0xFFF6C90E), size: 16),
        const SizedBox(width: 6),
        Text(
          'ELO: $newRating ',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        Text(
          '($sign$delta)',
          style: TextStyle(
              color: color, fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

// ── Move history bar ──────────────────────────────────────────────────────────

class _MoveHistoryBar extends StatefulWidget {
  final List<String> history;
  final void Function(int halfMoveIndex)? onMoveTap;
  final int? analysisIndex;
  const _MoveHistoryBar(
      {required this.history, this.onMoveTap, this.analysisIndex});

  @override
  State<_MoveHistoryBar> createState() => _MoveHistoryBarState();
}

class _MoveHistoryBarState extends State<_MoveHistoryBar> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(_MoveHistoryBar old) {
    super.didUpdateWidget(old);
    if (widget.history.length != old.history.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.history.isEmpty) return const SizedBox(height: 0);

    return Container(
      height: 34,
      color: const Color(0xFF0A0A1A),
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        itemCount: (widget.history.length / 2).ceil(),
        itemBuilder: (_, i) {
          final white = widget.history[i * 2];
          final blackIdx = i * 2 + 1;
          final black = blackIdx < widget.history.length
              ? widget.history[blackIdx]
              : '';
          final isLatest = i == (widget.history.length / 2).ceil() - 1;

          final whiteHalfMove = i * 2 + 1;
          final blackHalfMove = i * 2 + 2;
          final whiteActive = widget.analysisIndex == whiteHalfMove;
          final blackActive = widget.analysisIndex == blackHalfMove;

          return Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${i + 1}. ',
                  style:
                      const TextStyle(color: Colors.white30, fontSize: 13),
                ),
                GestureDetector(
                  onTap: widget.onMoveTap != null
                      ? () => widget.onMoveTap!(whiteHalfMove)
                      : null,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                    decoration: BoxDecoration(
                      color: whiteActive
                          ? const Color(0xFF4CAF50).withValues(alpha: 0.3)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      white,
                      style: TextStyle(
                        fontSize: 13,
                        color: whiteActive
                            ? Colors.white
                            : (isLatest ? Colors.white : Colors.white38),
                        fontWeight: (whiteActive || isLatest)
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
                if (black.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: widget.onMoveTap != null
                        ? () => widget.onMoveTap!(blackHalfMove)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 3, vertical: 1),
                      decoration: BoxDecoration(
                        color: blackActive
                            ? const Color(0xFF4CAF50).withValues(alpha: 0.3)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        black,
                        style: TextStyle(
                          fontSize: 13,
                          color: blackActive
                              ? Colors.white
                              : (isLatest ? Colors.white70 : Colors.white30),
                          fontWeight: (blackActive || isLatest)
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Theme dialog (board + pieces) ─────────────────────────────────────────────

class _ThemeDialog extends StatefulWidget {
  final GameModel model;
  const _ThemeDialog({required this.model});

  @override
  State<_ThemeDialog> createState() => _ThemeDialogState();
}

class _ThemeDialogState extends State<_ThemeDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    return AlertDialog(
      backgroundColor: const Color(0xFF16213E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: EdgeInsets.zero,
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Оформление', style: TextStyle(color: Colors.white)),
          const SizedBox(height: 12),
          TabBar(
            controller: _tabs,
            indicatorColor: const Color(0xFF4CAF50),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white38,
            tabs: const [
              Tab(text: 'Доска'),
              Tab(text: 'Фигуры'),
            ],
          ),
        ],
      ),
      content: SizedBox(
        width: 320,
        height: 340,
        child: TabBarView(
          controller: _tabs,
          children: [
            _boardTab(model),
            _pieceTab(model),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть', style: TextStyle(color: Colors.white54)),
        ),
      ],
    );
  }

  Widget _boardTab(GameModel model) {
    const positions = [
      ('top',    'Вверху'),
      ('center', 'В середине'),
      ('bottom', 'Внизу'),
    ];
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 6),
          child: Text('Расположение доски',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
        ),
        Row(
          children: positions.map((p) {
            final selected = model.boardPosition == p.$1;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => model.setBoardPosition(p.$1)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 6, bottom: 10),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: selected ? Colors.white54 : Colors.white12),
                  ),
                  child: Text(
                    p.$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white54,
                      fontSize: 13,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const Divider(color: Colors.white12, height: 8),
        const SizedBox(height: 6),
        ...BoardTheme.all.map((theme) {
          final selected = model.boardTheme.name == theme.name;
          return GestureDetector(
            onTap: () => setState(() => model.setBoardTheme(theme)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: selected ? Colors.white54 : Colors.white12),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          ColoredBox(color: Color(theme.light)),
                          ColoredBox(color: Color(theme.dark)),
                          ColoredBox(color: Color(theme.dark)),
                          ColoredBox(color: Color(theme.light)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(theme.name,
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.white70,
                        fontSize: 15,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.normal,
                      )),
                  if (selected) ...[
                    const Spacer(),
                    const Icon(Icons.check, color: Color(0xFF4CAF50), size: 18),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _pieceTab(GameModel model) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      children: PieceTheme.all.map((theme) {
        final selected = model.pieceTheme.name == theme.name;
        return GestureDetector(
          onTap: () => setState(() => model.setPieceTheme(theme)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: selected ? Colors.white54 : Colors.white12),
            ),
            child: Row(
              children: [
                _PiecePreview(theme: theme),
                const SizedBox(width: 14),
                Text(theme.name,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontSize: 15,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    )),
                if (selected) ...[
                  const Spacer(),
                  const Icon(Icons.check, color: Color(0xFF4CAF50), size: 18),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _PiecePreview extends StatelessWidget {
  final PieceTheme theme;
  const _PiecePreview({required this.theme});

  @override
  Widget build(BuildContext context) {
    if (theme.render == PieceRender.unicode) {
      return SizedBox(
        width: 44,
        height: 36,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text('♔', style: TextStyle(fontSize: 17, color: Colors.white,
                shadows: [Shadow(color: Colors.black87, blurRadius: 2, offset: Offset(1,1))])),
            SizedBox(width: 4),
            Text('♚', style: TextStyle(fontSize: 17, color: Color(0xFF111111),
                shadows: [Shadow(color: Colors.white70, blurRadius: 2, offset: Offset(1,1))])),
          ],
        ),
      );
    }
    // SVG preview: white king on light, black king on dark
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: 44,
        height: 36,
        child: Row(
          children: [
            Expanded(
              child: ColoredBox(
                color: const Color(0xFFEEEED2),
                child: SvgPicture.asset(
                  theme.svgPath('wK')!,
                  width: 22, height: 36,
                ),
              ),
            ),
            Expanded(
              child: ColoredBox(
                color: const Color(0xFF769656),
                child: SvgPicture.asset(
                  theme.svgPath('bK')!,
                  width: 22, height: 36,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Challenge banner (shown during play) ──────────────────────────────────────

class _ChallengeBanner extends StatelessWidget {
  final GameModel model;
  const _ChallengeBanner({required this.model});

  @override
  Widget build(BuildContext context) {
    final type = model.challengeType!;
    final String text;
    final Color color;

    switch (type) {
      case ChallengeType.noQueen:
        text = '⚔ Выиграй без ферзя';
        color = const Color(0xFFF44336);
        break;
      case ChallengeType.mateIn20:
        final remaining = (model.challengeTarget - model.challengePlayerMoves).clamp(0, 20);
        text = '⏱ Мат за 20 ходов — осталось: $remaining';
        color = const Color(0xFFFFC107);
        break;
      case ChallengeType.survive30:
        final done = model.challengePlayerMoves;
        final target = model.challengeTarget;
        text = '🛡 Выживи $target ходов — ваших ходов: $done/$target';
        color = const Color(0xFF9C27B0);
        break;
    }

    return Container(
      width: double.infinity,
      color: color.withValues(alpha: 0.15),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

// ── Challenge result panel ────────────────────────────────────────────────────

class _ChallengeResultPanel extends StatelessWidget {
  final GameModel model;
  const _ChallengeResultPanel({required this.model});

  @override
  Widget build(BuildContext context) {
    final won = model.challengeWon;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      color: const Color(0xFF1B2838),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          Text(
            won ? '🏆 Челлендж пройден!' : '💔 Челлендж провален',
            style: TextStyle(
              color: won ? const Color(0xFFFFD700) : const Color(0xFFF44336),
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Попробовать снова'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onPressed: () => model.startChallenge(model.challengeType!),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.home, size: 18),
                label: const Text('Меню'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white30),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Adaptive AI suggestion ────────────────────────────────────────────────────

class _AdaptiveSuggestion extends StatelessWidget {
  final int delta;
  final int currentLevel;
  const _AdaptiveSuggestion({required this.delta, required this.currentLevel});

  @override
  Widget build(BuildContext context) {
    final up = delta > 0;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(up ? Icons.trending_up : Icons.trending_down,
              color: up ? const Color(0xFF4CAF50) : const Color(0xFFFFA726), size: 16),
          const SizedBox(width: 6),
          Text(
            up
                ? 'Вы 3 раза подряд выиграли — попробуйте уровень ${currentLevel + 1}?'
                : 'Хотите попробовать уровень ${currentLevel - 1}?',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

