class EndgameLesson {
  final String id;
  final String title;
  final String emoji;
  final String goal;           // What player must achieve
  final String description;
  final String fen;            // Starting position (player is the side to move)
  final List<String> tips;     // Technique tips shown during play
  final int targetMoves;       // Ideal move count to complete

  const EndgameLesson({
    required this.id,
    required this.title,
    required this.emoji,
    required this.goal,
    required this.description,
    required this.fen,
    required this.tips,
    required this.targetMoves,
  });
}

class EndgameService {
  static const List<EndgameLesson> lessons = [
    // 1. King + Queen vs King
    EndgameLesson(
      id: 'kqk',
      title: 'Ферзь против Короля',
      emoji: '♛',
      goal: 'Поставьте мат',
      description: 'Базовый мат ферзём. Загоните короля противника на край доски.',
      fen: '8/8/8/8/8/8/1Q6/K5k1 w - - 0 1',
      targetMoves: 10,
      tips: [
        'Сначала ограничьте короля до края доски',
        'Подведите своего короля поближе',
        'Ферзь ставит мат на крайней горизонтали или вертикали',
        'Избегайте пата — не загоняйте короля в угол слишком быстро',
      ],
    ),

    // 2. King + Rook vs King
    EndgameLesson(
      id: 'krk',
      title: 'Ладья против Короля',
      emoji: '♜',
      goal: 'Поставьте мат',
      description: 'Мат ладьёй сложнее ферзя. Принцип "лесенки" — оттесняйте короля ряд за рядом.',
      fen: '8/8/8/8/8/8/1R6/K5k1 w - - 0 1',
      targetMoves: 16,
      tips: [
        'Метод «лесенки»: ладья отрезает ряд за рядом',
        'Держите ладью на безопасном расстоянии от вражеского короля',
        'Подводите своего короля для помощи ладье',
        'Мат ставится на краю доски — ладья и король работают вместе',
      ],
    ),

    // 3. Pawn endgame — opposition
    EndgameLesson(
      id: 'pawn_opposition',
      title: 'Пешечный эндшпиль: Оппозиция',
      emoji: '♟',
      goal: 'Проведите пешку в ферзи',
      description: 'Техника оппозиции — ключевой навык в пешечных окончаниях.',
      fen: '8/8/8/8/8/4k3/4P3/4K3 w - - 0 1',
      targetMoves: 14,
      tips: [
        'Оппозиция: короли стоят напротив с нечётным числом клеток между ними',
        'Берите оппозицию, чтобы прорваться вперёд',
        'Король должен возглавить пешку, а не отставать',
        'На e-файле с e-пешкой — только прямая оппозиция ведёт к победе',
      ],
    ),

    // 4. King + 2 Bishops vs King
    EndgameLesson(
      id: 'kbbk',
      title: 'Два слона против Короля',
      emoji: '♗',
      goal: 'Поставьте мат',
      description: 'Два слона легко ставят мат — работают на соседних диагоналях.',
      fen: '8/8/8/8/8/8/2BB4/K5k1 w - - 0 1',
      targetMoves: 18,
      tips: [
        'Слоны работают вместе — один атакует, другой прикрывает',
        'Загоните короля в угол — мат всегда в углу',
        'Подводите своего короля ближе',
        'Избегайте пата: давайте королю хоть один ход',
      ],
    ),

    // 5. Rook ending — Lucena-like winning
    EndgameLesson(
      id: 'rook_pawn',
      title: 'Ладья + Пешка',
      emoji: '♜',
      goal: 'Проведите пешку в ферзи',
      description: 'Техника Лусены: закройте короля и продвиньте пешку в ферзи.',
      fen: '3R4/3P4/8/8/8/8/3k4/3r3K w - - 0 1',
      targetMoves: 12,
      tips: [
        'Ладья защищает пешку сзади или сбоку',
        'Не подпускайте вражескую ладью к пешке',
        'Король помогает пешке продвинуться',
        'Метод "моста": ладья прикрывает своего короля от шахов',
      ],
    ),

    // 6. Bishop vs Knight endgame
    EndgameLesson(
      id: 'bishop_advantage',
      title: 'Слон сильнее Коня',
      emoji: '♗',
      goal: 'Победите в позиционном эндшпиле',
      description: 'В открытых позициях слон часто сильнее коня. Создайте проходную пешку.',
      fen: '8/p7/1p6/8/8/1P6/P7/k1B1K1n1 w - - 0 1',
      targetMoves: 20,
      tips: [
        'Слон контролирует длинные диагонали — используйте открытое пространство',
        'Создайте проходную пешку на одном фланге, пока конь занят другим',
        'Король активен — это ключевая фигура в эндшпиле',
        'Конь медленно переходит с фланга на фланг — используйте это!',
      ],
    ),
  ];
}
