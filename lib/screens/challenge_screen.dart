import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/game_model.dart';
import 'game_screen.dart';

class ChallengeScreen extends StatelessWidget {
  const ChallengeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E17),
        foregroundColor: Colors.white,
        title: const Text('Челлендж-режимы'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Особые условия победы. Рейтинг не меняется.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          _ChallengeCard(
            emoji: '♟',
            title: 'Выиграй без ферзя',
            description: 'Вы играете без ферзя против опытного соперника.\nПобедите — докажите своё мастерство!',
            difficulty: 'Сложно',
            diffColor: const Color(0xFFF44336),
            botName: '💼 Офисный Саша',
            onTap: () => _start(context, ChallengeType.noQueen),
          ),
          const SizedBox(height: 12),
          _ChallengeCard(
            emoji: '⏱',
            title: 'Мат за 20 ходов',
            description: 'Поставьте мат сопернику не позже 20-го хода.\nМедленно — проигрыш!',
            difficulty: 'Средне',
            diffColor: const Color(0xFFFFC107),
            botName: '🧓 Дедушка Витя',
            onTap: () => _start(context, ChallengeType.mateIn20),
          ),
          const SizedBox(height: 12),
          _ChallengeCard(
            emoji: '🛡',
            title: 'Выживи 30 ходов',
            description: 'Продержитесь 30 ходов против Гроссмейстера.\nНе потеряйте короля!',
            difficulty: 'Очень сложно',
            diffColor: const Color(0xFF9C27B0),
            botName: '👑 Гроссмейстер',
            onTap: () => _start(context, ChallengeType.survive30),
          ),
        ],
      ),
    );
  }

  void _start(BuildContext context, ChallengeType type) {
    context.read<GameModel>().startChallenge(type);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const GameScreen()));
  }
}

class _ChallengeCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String description;
  final String difficulty;
  final Color diffColor;
  final String botName;
  final VoidCallback onTap;

  const _ChallengeCard({
    required this.emoji,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.diffColor,
    required this.botName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              diffColor.withValues(alpha: 0.15),
              const Color(0xFF16213E),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: diffColor.withValues(alpha: 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                      ),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: diffColor.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(difficulty,
                            style: TextStyle(color: diffColor, fontSize: 11)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(description,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.smart_toy_outlined,
                          color: Colors.white38, size: 14),
                      const SizedBox(width: 4),
                      Text('Против: $botName',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }
}
