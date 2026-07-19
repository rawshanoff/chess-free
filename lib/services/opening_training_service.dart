class OpeningStep {
  final String uci;        // UCI move (e.g. "e2e4")
  final String san;        // SAN display (e.g. "e4")
  final bool isPlayerMove; // true = player must make this move
  final String comment;    // Explanation shown after move

  const OpeningStep({
    required this.uci,
    required this.san,
    required this.isPlayerMove,
    required this.comment,
  });
}

class OpeningLine {
  final String id;
  final String name;
  final String eco;
  final String emoji;
  final String description;
  final List<OpeningStep> steps;

  const OpeningLine({
    required this.id,
    required this.name,
    required this.eco,
    required this.emoji,
    required this.description,
    required this.steps,
  });

  int get playerMoveCount => steps.where((s) => s.isPlayerMove).length;
}

class OpeningTrainingService {
  static const List<OpeningLine> openings = [
    // ── 1. Italian Game ─────────────────────────────────────────────────────
    OpeningLine(
      id: 'italian',
      name: 'Итальянская партия',
      eco: 'C50',
      emoji: '🇮🇹',
      description: 'Классический дебют — быстрое развитие и контроль центра',
      steps: [
        OpeningStep(uci: 'e2e4', san: 'e4',  isPlayerMove: true,
          comment: 'Занимаем центр. Ход e4 — самый популярный первый ход белых.'),
        OpeningStep(uci: 'e7e5', san: 'e5',  isPlayerMove: false,
          comment: 'Чёрные симметрично отвечают, тоже занимая центр.'),
        OpeningStep(uci: 'g1f3', san: 'Nf3', isPlayerMove: true,
          comment: 'Развиваем коня, атакуя пешку e5. Принцип: развивайте фигуры с атакой.'),
        OpeningStep(uci: 'b8c6', san: 'Nc6', isPlayerMove: false,
          comment: 'Чёрные защищают пешку конём — лучший ход.'),
        OpeningStep(uci: 'f1c4', san: 'Bc4', isPlayerMove: true,
          comment: 'Слон на c4 — «итальянская» позиция. Бьёт на f7, слабейшее поле чёрных.'),
        OpeningStep(uci: 'f8c5', san: 'Bc5', isPlayerMove: false,
          comment: 'Чёрные тоже активируют слона — симметричный ответ.'),
        OpeningStep(uci: 'c2c3', san: 'c3',  isPlayerMove: true,
          comment: 'Подготавливаем d4 для захвата центра. Пешка защищает поле d4.'),
        OpeningStep(uci: 'g8f6', san: 'Nf6', isPlayerMove: false,
          comment: 'Чёрные развивают коня и атакуют e4.'),
        OpeningStep(uci: 'd2d4', san: 'd4',  isPlayerMove: true,
          comment: 'Прорыв в центре! Белые открывают игру в выгодный момент.'),
        OpeningStep(uci: 'c5b6', san: 'Bb6', isPlayerMove: false,
          comment: 'Слон отступает. Белые стоят отлично: центр, развитие, активные фигуры.'),
      ],
    ),

    // ── 2. Sicilian Defense ─────────────────────────────────────────────────
    OpeningLine(
      id: 'sicilian',
      name: 'Сицилианская защита',
      eco: 'B20',
      emoji: '🛡',
      description: 'Самый популярный ответ на 1.e4 — несимметричная борьба',
      steps: [
        OpeningStep(uci: 'e2e4', san: 'e4',  isPlayerMove: false,
          comment: 'Белые занимают центр.'),
        OpeningStep(uci: 'c7c5', san: 'c5',  isPlayerMove: true,
          comment: 'Сицилианская! Чёрные атакуют центр по-асимметричному. Лучший ответ на e4.'),
        OpeningStep(uci: 'g1f3', san: 'Nf3', isPlayerMove: false,
          comment: 'Белые развивают коня, готовятся к d4.'),
        OpeningStep(uci: 'd7d6', san: 'd6',  isPlayerMove: true,
          comment: 'Поддерживаем центр, готовим Nf6 и e5 или e6.'),
        OpeningStep(uci: 'd2d4', san: 'd4',  isPlayerMove: false,
          comment: 'Белые занимают центр — главная идея против Сицилии.'),
        OpeningStep(uci: 'c5d4', san: 'cxd4', isPlayerMove: true,
          comment: 'Берём! Чёрные получают полуоткрытую линию «с» — ключевое оружие.'),
        OpeningStep(uci: 'f3d4', san: 'Nxd4', isPlayerMove: false,
          comment: 'Конь возвращается с материальным паритетом.'),
        OpeningStep(uci: 'g8f6', san: 'Nf6',  isPlayerMove: true,
          comment: 'Развиваем коня с атакой на e4. Активная игра — девиз Сицилии!'),
        OpeningStep(uci: 'b1c3', san: 'Nc3',  isPlayerMove: false,
          comment: 'Белые развивают коня, защищая d4.'),
        OpeningStep(uci: 'g7g6', san: 'g6',   isPlayerMove: true,
          comment: 'Дракон! Готовим фианкетто слона на g7 — мощная диагональ h8–a1.'),
      ],
    ),

    // ── 3. Ruy Lopez ─────────────────────────────────────────────────────────
    OpeningLine(
      id: 'ruylopez',
      name: 'Испанская партия',
      eco: 'C60',
      emoji: '🇪🇸',
      description: 'Один из старейших и глубочайших дебютов в шахматах',
      steps: [
        OpeningStep(uci: 'e2e4', san: 'e4',  isPlayerMove: true,
          comment: 'Классический ход белых.'),
        OpeningStep(uci: 'e7e5', san: 'e5',  isPlayerMove: false,
          comment: 'Симметричный ответ.'),
        OpeningStep(uci: 'g1f3', san: 'Nf3', isPlayerMove: true,
          comment: 'Атакуем пешку e5 конём.'),
        OpeningStep(uci: 'b8c6', san: 'Nc6', isPlayerMove: false,
          comment: 'Лучшая защита — конём.'),
        OpeningStep(uci: 'f1b5', san: 'Bb5', isPlayerMove: true,
          comment: 'Испанский слон! Косвенно давим на e5: если Nc6 уйдёт, пешка e5 без защиты.'),
        OpeningStep(uci: 'a7a6', san: 'a6',  isPlayerMove: false,
          comment: 'Атака Морфи — прогоняем слона, хотя он может и отступить.'),
        OpeningStep(uci: 'b5a4', san: 'Ba4', isPlayerMove: true,
          comment: 'Слон отступает, сохраняя давление.'),
        OpeningStep(uci: 'g8f6', san: 'Nf6', isPlayerMove: false,
          comment: 'Чёрные развивают коня, атакуя e4.'),
        OpeningStep(uci: 'e1g1', san: 'O-O', isPlayerMove: true,
          comment: 'Рокировка! Король в безопасности. Принцип: рокируйтесь как можно раньше.'),
        OpeningStep(uci: 'f8e7', san: 'Be7', isPlayerMove: false,
          comment: 'Чёрные готовятся к рокировке. Позиция уравновешена — глубокая стратегическая игра.'),
      ],
    ),

    // ── 4. French Defense ────────────────────────────────────────────────────
    OpeningLine(
      id: 'french',
      name: 'Французская защита',
      eco: 'C00',
      emoji: '🇫🇷',
      description: 'Надёжная система с контригрой на ферзевом фланге',
      steps: [
        OpeningStep(uci: 'e2e4', san: 'e4',  isPlayerMove: false,
          comment: 'Белые занимают центр.'),
        OpeningStep(uci: 'e7e6', san: 'e6',  isPlayerMove: true,
          comment: 'Французская! Готовим d5. Пешка e6 поддержит центр.'),
        OpeningStep(uci: 'd2d4', san: 'd4',  isPlayerMove: false,
          comment: 'Белые строят сильный центр.'),
        OpeningStep(uci: 'd7d5', san: 'd5',  isPlayerMove: true,
          comment: 'Атакуем центр! Чёрные немедленно оспаривают e4.'),
        OpeningStep(uci: 'b1c3', san: 'Nc3', isPlayerMove: false,
          comment: 'Белые защищают e4 конём.'),
        OpeningStep(uci: 'g8f6', san: 'Nf6', isPlayerMove: true,
          comment: 'Развиваем коня, усиливаем давление на e4.'),
        OpeningStep(uci: 'e4e5', san: 'e5',  isPlayerMove: false,
          comment: 'Пространственный перевес! Типичный план белых во Французской.'),
        OpeningStep(uci: 'f6d7', san: 'Nd7', isPlayerMove: true,
          comment: 'Конь отступает, освобождая путь для c5 — атаки на центр белых.'),
        OpeningStep(uci: 'f2f4', san: 'f4',  isPlayerMove: false,
          comment: 'Белые усиливают пешечную цепь.'),
        OpeningStep(uci: 'c7c5', san: 'c5',  isPlayerMove: true,
          comment: 'Атакуем базу цепи! Классическая контригра чёрных во Французской.'),
      ],
    ),

    // ── 5. Queen's Gambit ────────────────────────────────────────────────────
    OpeningLine(
      id: 'queens_gambit',
      name: 'Ферзевый гамбит',
      eco: 'D06',
      emoji: '👑',
      description: 'Классический дебют с пешечным гамбитом для захвата центра',
      steps: [
        OpeningStep(uci: 'd2d4', san: 'd4',  isPlayerMove: true,
          comment: 'Ход d4 — второй по популярности после e4. Контроль центра пешками.'),
        OpeningStep(uci: 'd7d5', san: 'd5',  isPlayerMove: false,
          comment: 'Симметричный ответ — чёрные тоже борются за центр.'),
        OpeningStep(uci: 'c2c4', san: 'c4',  isPlayerMove: true,
          comment: 'Ферзевый гамбит! Жертвуем пешку ради быстрого развития и вскрытия линии «c».'),
        OpeningStep(uci: 'e7e6', san: 'e6',  isPlayerMove: false,
          comment: 'Принятый гамбит сложен. Чёрные защищают d5 — лучший ответ.'),
        OpeningStep(uci: 'b1c3', san: 'Nc3', isPlayerMove: true,
          comment: 'Развиваем коня, давим на d5.'),
        OpeningStep(uci: 'g8f6', san: 'Nf6', isPlayerMove: false,
          comment: 'Чёрные развивают коня.'),
        OpeningStep(uci: 'c1g5', san: 'Bg5', isPlayerMove: true,
          comment: 'Слон выходит, связывая коня f6 — типичный приём в ферзевом гамбите.'),
        OpeningStep(uci: 'f8e7', san: 'Be7', isPlayerMove: false,
          comment: 'Снимаем связку, готовимся к рокировке.'),
        OpeningStep(uci: 'e2e3', san: 'e3',  isPlayerMove: true,
          comment: 'Поддерживаем d4, открываем дорогу слону f1.'),
        OpeningStep(uci: 'e8g8', san: 'O-O', isPlayerMove: false,
          comment: 'Рокировка! Обе стороны рокировали — стабильная позиция с обоюдными шансами.'),
      ],
    ),

    // ── 6. King's Indian Defense ─────────────────────────────────────────────
    OpeningLine(
      id: 'kings_indian',
      name: 'Защита Нимцовича-Индийская',
      eco: 'E60',
      emoji: '⚔️',
      description: 'Агрессивная система с фианкетто и контратакой в центре',
      steps: [
        OpeningStep(uci: 'd2d4', san: 'd4',  isPlayerMove: false,
          comment: 'Белые начинают с d4.'),
        OpeningStep(uci: 'g8f6', san: 'Nf6', isPlayerMove: true,
          comment: 'Конь f6 — препятствуем e4, готовим индийскую систему.'),
        OpeningStep(uci: 'c2c4', san: 'c4',  isPlayerMove: false,
          comment: 'Белые занимают пространство.'),
        OpeningStep(uci: 'g7g6', san: 'g6',  isPlayerMove: true,
          comment: 'Фианкетто! Слон g7 будет «индийским» слоном — мощная фигура.'),
        OpeningStep(uci: 'b1c3', san: 'Nc3', isPlayerMove: false,
          comment: 'Белые развивают коня.'),
        OpeningStep(uci: 'f8g7', san: 'Bg7', isPlayerMove: true,
          comment: 'Слон на g7 — бьёт по длинной диагонали a1–h8.'),
        OpeningStep(uci: 'e2e4', san: 'e4',  isPlayerMove: false,
          comment: 'Белые строят большой пешечный центр.'),
        OpeningStep(uci: 'd7d6', san: 'd6',  isPlayerMove: true,
          comment: 'Готовим e5 — типичный контрудар в Королево-индийской.'),
        OpeningStep(uci: 'g1f3', san: 'Nf3', isPlayerMove: false,
          comment: 'Белые завершают развитие.'),
        OpeningStep(uci: 'e8g8', san: 'O-O', isPlayerMove: true,
          comment: 'Рокировка! Король в безопасности, а слон g7 готов к контратаке через e5.'),
      ],
    ),
  ];
}
