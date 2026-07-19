import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/game_history_service.dart';

class GameHistoryScreen extends StatefulWidget {
  const GameHistoryScreen({super.key});

  @override
  State<GameHistoryScreen> createState() => _GameHistoryScreenState();
}

class _GameHistoryScreenState extends State<GameHistoryScreen> {
  List<GameRecord>? _games;

  @override
  void initState() {
    super.initState();
    GameHistoryService().load().then((g) => setState(() => _games = g));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('История партий', style: TextStyle(fontSize: 16)),
        actions: [
          if (_games != null && _games!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Очистить',
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: const Color(0xFF16213E),
                    title: const Text('Очистить историю?',
                        style: TextStyle(color: Colors.white)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Нет',
                            style: TextStyle(color: Colors.white54)),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Удалить'),
                      ),
                    ],
                  ),
                );
                if (ok == true && mounted) {
                  await GameHistoryService().clear();
                  setState(() => _games = []);
                }
              },
            ),
        ],
      ),
      body: _games == null
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFF6C90E)))
          : _games!.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('♟', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text('История пуста',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('Сыграйте партию — она появится здесь',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontSize: 13)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _games!.length,
                  itemBuilder: (_, i) =>
                      _GameCard(record: _games![i]),
                ),
    );
  }
}

class _GameCard extends StatelessWidget {
  final GameRecord record;
  const _GameCard({required this.record});

  Color get _resultColor {
    switch (record.result) {
      case 'win':  return const Color(0xFF4CAF50);
      case 'loss': return Colors.redAccent;
      default:     return Colors.white54;
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = record.date;
    final dateStr =
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        iconColor: Colors.white54,
        collapsedIconColor: Colors.white38,
        title: Row(
          children: [
            Text(
              record.resultLabel,
              style: TextStyle(
                  color: _resultColor,
                  fontSize: 15,
                  fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Text('${record.movesCount ~/ 2} ходов',
                style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            children: [
              Text(record.modeLabel,
                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
              const Spacer(),
              Text(dateStr,
                  style: const TextStyle(color: Colors.white30, fontSize: 11)),
            ],
          ),
        ),
        children: [
          if (record.pgn.isNotEmpty) ...[
            const Divider(color: Colors.white12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                record.pgn,
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.copy, size: 14),
                label: const Text('Копировать PGN'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white60,
                  side: const BorderSide(color: Colors.white24),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  textStyle: const TextStyle(fontSize: 12),
                ),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: record.pgn));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('PGN скопирован'),
                        duration: Duration(seconds: 2),
                        backgroundColor: Color(0xFF2D4A7A),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
