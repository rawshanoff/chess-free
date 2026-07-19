import 'package:flutter/material.dart';
import '../services/game_history_service.dart';

class _OpeningStat {
  final String name;
  int wins = 0;
  int losses = 0;
  int draws = 0;

  _OpeningStat(this.name);

  int get total => wins + losses + draws;
  double get winRate => total == 0 ? 0 : wins / total;
  double get lossRate => total == 0 ? 0 : losses / total;
}

class OpeningStatsScreen extends StatefulWidget {
  const OpeningStatsScreen({super.key});

  @override
  State<OpeningStatsScreen> createState() => _OpeningStatsScreenState();
}

class _OpeningStatsScreenState extends State<OpeningStatsScreen> {
  List<_OpeningStat> _stats = [];
  bool _loading = true;
  int _totalGames = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final games = await GameHistoryService().load();
    final map = <String, _OpeningStat>{};

    for (final g in games) {
      if (g.mode != 'vsAI') continue; // only vs AI games have opening context
      final name = g.opening ?? 'Нестандартное начало';
      final stat = map.putIfAbsent(name, () => _OpeningStat(name));
      switch (g.result) {
        case 'win':
          stat.wins++;
          break;
        case 'loss':
        case 'resigned':
        case 'timeout':
          stat.losses++;
          break;
        default:
          stat.draws++;
      }
    }

    final sorted = map.values.toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    if (mounted) {
      setState(() {
        _stats = sorted;
        _totalGames = games.where((g) => g.mode == 'vsAI').length;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Статистика по дебютам'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF42A5F5)))
          : _totalGames == 0
              ? _EmptyView()
              : _StatsBody(stats: _stats, totalGames: _totalGames),
    );
  }
}

class _EmptyView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('📖', style: TextStyle(fontSize: 56)),
            SizedBox(height: 12),
            Text('Нет данных',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Сыграйте несколько партий против ИИ,\nчтобы увидеть статистику по дебютам.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  final List<_OpeningStat> stats;
  final int totalGames;

  const _StatsBody({required this.stats, required this.totalGames});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary card
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF16213E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Stat('Партий', '$totalGames', Colors.white70),
              _Stat('Дебютов', '${stats.length}', const Color(0xFF42A5F5)),
            ],
          ),
        ),
        // Opening rows
        ...stats.map((s) => _OpeningRow(stat: s)),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 12)),
      ],
    );
  }
}

class _OpeningRow extends StatelessWidget {
  final _OpeningStat stat;
  const _OpeningRow({required this.stat});

  @override
  Widget build(BuildContext context) {
    final winPct  = (stat.winRate  * 100).round();
    final lossPct = (stat.lossRate * 100).round();
    final drawPct = 100 - winPct - lossPct;

    // Determine badge color by win rate
    final badgeColor = winPct >= 60
        ? const Color(0xFF4CAF50)
        : winPct >= 40
            ? const Color(0xFFFFC107)
            : const Color(0xFFF44336);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  stat.name,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$winPct% побед',
                  style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Bar chart
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Row(
              children: [
                if (winPct > 0)
                  Expanded(flex: winPct, child: Container(height: 8, color: const Color(0xFF4CAF50))),
                if (drawPct > 0)
                  Expanded(flex: drawPct, child: Container(height: 8, color: Colors.white24)),
                if (lossPct > 0)
                  Expanded(flex: lossPct, child: Container(height: 8, color: const Color(0xFFF44336))),
                if (winPct + drawPct + lossPct == 0)
                  Expanded(child: Container(height: 8, color: Colors.white12)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _MiniLabel('✅ ${stat.wins}', const Color(0xFF4CAF50)),
              const SizedBox(width: 12),
              _MiniLabel('🤝 ${stat.draws}', Colors.white38),
              const SizedBox(width: 12),
              _MiniLabel('❌ ${stat.losses}', const Color(0xFFF44336)),
              const Spacer(),
              Text('${stat.total} партий', style: const TextStyle(color: Colors.white24, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniLabel extends StatelessWidget {
  final String text;
  final Color color;
  const _MiniLabel(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: TextStyle(color: color, fontSize: 12));
  }
}
