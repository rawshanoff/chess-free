import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter/services.dart';
import 'package:chess/chess.dart' as ch;
import '../services/elo_service.dart';
import '../services/game_history_service.dart';
import '../services/opening_service.dart';
import '../services/settings_service.dart';
import '../services/stockfish_service.dart';
import '../services/puzzle_service.dart';
import '../services/sound_service.dart';
import '../services/stats_service.dart';
import '../services/saved_game_service.dart';
import '../services/adaptive_ai_service.dart';
import '../services/play_streak_service.dart';

enum GameMode { vsAI, twoPlayers, puzzle, challenge }
enum GameStatus { waiting, playing, check, checkmate, stalemate, draw, resigned, timeout }
enum ChallengeType { noQueen, mateIn20, survive30 }

/// FEN for "white has no queen" starting position.
const _noWhiteQueenFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNB1KBNR w KQkq - 0 1';
enum PlayerColor { white, black }

/// Level names and approximate ELO for display.
const aiLevelNames = [
  '',
  'Новичок (ELO ~400)',
  'Начинающий (ELO ~1350)',
  'Любитель (ELO ~1500)',
  'Клубный (ELO ~1700)',
  'Опытный (ELO ~1900)',
  'Эксперт (ELO ~2100)',
  'Мастер (ELO ~2300)',
  'Гроссмейстер (ELO ~2600)',
];

class BotPersona {
  final String name;
  final String emoji;
  final String tagline;
  const BotPersona(this.name, this.emoji, this.tagline);
}

/// One persona per AI level (index 1–8).
const List<BotPersona> botPersonas = [
  BotPersona('', '', ''), // placeholder for index 0
  BotPersona('Коля-рандом',   '🤪', 'Делает случайные ходы'),
  BotPersona('Школьница Аня', '📚', 'Только учится играть'),
  BotPersona('Студент Миша',  '🎓', 'Знает основы'),
  BotPersona('Дедушка Витя',  '🧓', 'Играет в парке по выходным'),
  BotPersona('Офисный Саша',  '💼', 'Играет в обеденный перерыв'),
  BotPersona('Тренер Игорь',  '🏆', 'Опытный игрок шахматного клуба'),
  BotPersona('Кандидат Дима', '🧠', 'Почти мастер'),
  BotPersona('Гроссмейстер',  '👑', 'Непобедимый'),
];

class BoardTheme {
  final String name;
  final int light;
  final int dark;
  const BoardTheme(this.name, this.light, this.dark);

  static const classic  = BoardTheme('Классика',  0xFFEEEED2, 0xFF769656);
  static const wood     = BoardTheme('Дерево',    0xFFF0D9B5, 0xFFB58863);
  static const blue     = BoardTheme('Синяя',     0xFFDEE3E6, 0xFF8CA2AD);
  static const purple   = BoardTheme('Фиолет',    0xFFE8D0E8, 0xFF9B72AA);
  static const midnight = BoardTheme('Ночная',    0xFFB0B0B0, 0xFF4A4A6A);

  static const List<BoardTheme> all = [classic, wood, blue, purple, midnight];
}

// ── Piece theme ──────────────────────────────────────────────────────────────

/// How a piece is rendered.
enum PieceRender { svg, unicode }

class PieceTheme {
  final String name;
  final PieceRender render;
  /// Asset folder name under assets/pieces/, e.g. 'california'
  final String? assetSet;

  const PieceTheme({required this.name, required this.render, this.assetSet});

  /// Returns the asset path for a given piece code like 'wK', 'bP', etc.
  String? svgPath(String code) =>
      assetSet == null ? null : 'assets/pieces/$assetSet/$code.svg';

  static const california = PieceTheme(
    name: 'Модерн', render: PieceRender.svg, assetSet: 'california');
  static const cburnett = PieceTheme(
    name: 'Классика', render: PieceRender.svg, assetSet: 'cburnett');
  static const unicode = PieceTheme(
    name: 'Символы', render: PieceRender.unicode);

  static const List<PieceTheme> all = [california, cburnett, unicode];
}

class TimeControl {
  final String label;
  final int seconds;
  final int increment;
  const TimeControl(this.label, this.seconds, this.increment);

  bool get hasTimer => seconds > 0;

  static const none        = TimeControl('∞',        0,    0);
  // Пуля
  static const bullet_30s  = TimeControl('30 сек.',  30,   0);
  static const bullet_20s1 = TimeControl('20с+1',    20,   1);
  static const bullet0     = TimeControl('1 мин',    60,   0);
  static const bullet1     = TimeControl('1+1',      60,   1);
  static const bullet2     = TimeControl('2+1',      120,  1);
  // Блиц
  static const blitz3_0    = TimeControl('3 мин',    180,  0);
  static const blitz3      = TimeControl('3+2',      180,  2);
  static const blitz5_0    = TimeControl('5 мин',    300,  0);
  static const blitz5_5    = TimeControl('5+5',      300,  5);
  static const blitz5      = TimeControl('5+2',      300,  2);
  // Рапид
  static const rapid10     = TimeControl('10 мин',   600,  0);
  static const rapid10_5   = TimeControl('10+5',     600,  5);
  static const rapid15     = TimeControl('15+10',    900,  10);
  static const rapid20     = TimeControl('20 мин',   1200, 0);
  static const rapid30     = TimeControl('30 мин',   1800, 0);
  static const classic     = TimeControl('60 мин',   3600, 0);

  // backward-compat aliases
  static const bullet = bullet0;
  static const blitz5_3 = blitz5;

  static const List<TimeControl> options = [
    none,
    bullet_30s, bullet_20s1, bullet0, bullet1, bullet2,
    blitz3_0, blitz3, blitz5_0, blitz5_5, blitz5,
    rapid10, rapid10_5, rapid15, rapid20, rapid30,
    classic,
  ];
}

class GameModel extends ChangeNotifier {
  ch.Chess _chess = ch.Chess();
  GameMode _mode = GameMode.vsAI;
  GameStatus _status = GameStatus.waiting;
  PlayerColor _playerColor = PlayerColor.white;
  int _aiLevel = 3;

  GameModel() {
    _loadSettings();
  }

  void _loadSettings() {
    final s = SettingsService();
    _aiLevel = s.aiLevel;
    _playerColor = s.aiColor == 'black' ? PlayerColor.black : PlayerColor.white;
    _timeControl = TimeControl.options[s.timeControlIndex.clamp(0, TimeControl.options.length - 1)];
    final savedTheme = s.themeName;
    _boardTheme = BoardTheme.all.firstWhere(
      (t) => t.name == savedTheme,
      orElse: () => BoardTheme.classic,
    );
    final savedPiece = s.pieceThemeName;
    _pieceTheme = PieceTheme.all.firstWhere(
      (t) => t.name == savedPiece,
      orElse: () => PieceTheme.cburnett,
    );
    _boardPosition = s.boardPosition;
  }

  String? _selectedSquare;
  List<String> _legalTargets = [];

  bool _aiThinking = false;
  bool _boardFlipped = false;

  String? _lastFrom;
  String? _lastTo;

  // Timer
  TimeControl _timeControl = TimeControl.none;
  int _whiteTime = 0;
  int _blackTime = 0;
  Timer? _ticker;

  // Move history (SAN notation)
  List<String> _moveHistory = [];

  // Themes
  BoardTheme _boardTheme = BoardTheme.classic;
  PieceTheme _pieceTheme = PieceTheme.cburnett;
  String _boardPosition = 'center'; // 'top' | 'center' | 'bottom'

  // Prevents recording the same game result twice
  bool _statsRecorded = false;

  // ELO delta from last completed game vs AI
  int? _lastEloDelta;

  // Undo limit for vsAI (3 per game; disables ELO when used)
  static const _maxUndosVsAI = 3;
  int _undoUsed = 0;
  bool _ratingDisabled = false;

  // Position evaluation in centipawns (white positive)
  int? _evalScore;

  // Pending promotion — set when pawn reaches last rank
  String? _promotionFrom;
  String? _promotionTo;

  // Detected opening name
  String? _openingName;

  // Game record for post-game analysis
  final List<String> _fenHistory = [];        // FEN after each half-move
  final List<String?> _fromHistory = [];      // from-square for each half-move
  final List<String?> _toHistory = [];        // to-square for each half-move
  bool _inAnalysis = false;
  int _analysisIndex = 0;
  ch.Chess? _analysisGame;

  // Hint
  String? _hintFrom;
  String? _hintTo;
  bool _hintLoading = false;

  // Redo support
  final List<String?> _promotionHistory = [];
  final List<_RedoEntry> _redoStack = [];

  // AI arrow shown while engine is thinking
  String? _aiArrowFrom;
  String? _aiArrowTo;

  // Puzzle
  int _currentPuzzleIndex = 0;
  int _puzzleMoveIndex = 0;
  bool _puzzleSolved = false;
  bool _puzzleFailed = false;

  // Challenge
  ChallengeType? _challengeType;
  int _challengePlayerMoves = 0; // player half-moves made
  bool _challengeWon = false;
  bool _challengeLost = false;

  // Adaptive AI suggestion (computed after game end)
  int _adaptiveLevelDelta = 0;

  // Getters
  ch.Chess get chess => _chess;
  GameMode get mode => _mode;
  GameStatus get status => _status;
  PlayerColor get playerColor => _playerColor;
  int get aiLevel => _aiLevel;
  String? get selectedSquare => _selectedSquare;
  List<String> get legalTargets => _legalTargets;
  bool get aiThinking => _aiThinking;
  bool get boardFlipped => _boardFlipped;
  String? get lastFrom => _lastFrom;
  String? get lastTo => _lastTo;
  TimeControl get timeControl => _timeControl;
  int get whiteTime => _whiteTime;
  int get blackTime => _blackTime;
  bool get hasTimer => _timeControl.hasTimer;
  Puzzle get currentPuzzle => PuzzleService.puzzles[_currentPuzzleIndex];
  bool get puzzleSolved => _puzzleSolved;
  bool get puzzleFailed => _puzzleFailed;
  int get puzzleIndex => _currentPuzzleIndex;
  int get puzzleCount => PuzzleService.puzzles.length;

  List<String> get moveHistory => List.unmodifiable(_moveHistory);

  /// FEN list for post-game review: index 0 = starting position, index N = after move N.
  List<String> get reviewFens => List.unmodifiable(_fenHistory);

  BoardTheme get boardTheme => _boardTheme;
  void setBoardTheme(BoardTheme t) {
    _boardTheme = t;
    SettingsService().setThemeName(t.name);
    notifyListeners();
  }

  PieceTheme get pieceTheme => _pieceTheme;
  void setPieceTheme(PieceTheme t) {
    _pieceTheme = t;
    SettingsService().setPieceThemeName(t.name);
    notifyListeners();
  }

  String get boardPosition => _boardPosition;
  void setBoardPosition(String v) {
    _boardPosition = v;
    SettingsService().setBoardPosition(v);
    notifyListeners();
  }

  String? get hintFrom => _hintFrom;
  String? get hintTo => _hintTo;
  bool get hintLoading => _hintLoading;
  bool get canRedo => _redoStack.isNotEmpty && !_inAnalysis && !_aiThinking && !isGameOver && _mode != GameMode.puzzle && _mode != GameMode.challenge;
  bool get canUndo {
    if (_aiThinking || _inAnalysis || _mode == GameMode.puzzle || _mode == GameMode.challenge || isGameOver) return false;
    if (_mode == GameMode.vsAI) {
      return _fenHistory.length >= 3 && _undoUsed < _maxUndosVsAI;
    }
    return _fenHistory.length >= 2;
  }
  String get currentFen => _chess.fen;
  String get currentPgn => _buildPgn();

  String? get aiArrowFrom => _aiArrowFrom;
  String? get aiArrowTo => _aiArrowTo;

  String? get openingName => _openingName;
  int? get lastEloDelta => _lastEloDelta;
  bool get ratingDisabled => _ratingDisabled;
  int get undosRemaining => (_maxUndosVsAI - _undoUsed).clamp(0, _maxUndosVsAI);
  int? get evalScore => _evalScore;

  String? get promotionFrom => _promotionFrom;
  String? get promotionTo => _promotionTo;
  bool get awaitingPromotion => _promotionFrom != null;

  // Challenge getters
  ChallengeType? get challengeType => _challengeType;
  bool get challengeWon => _challengeWon;
  bool get challengeLost => _challengeLost;
  int get challengePlayerMoves => _challengePlayerMoves;
  int get challengeTarget => switch (_challengeType) {
    ChallengeType.mateIn20  => 20,
    ChallengeType.survive30 => 30,
    _                       => 0,
  };

  // Adaptive AI
  int get adaptiveLevelDelta => _adaptiveLevelDelta;

  // Analysis getters
  bool get inAnalysis => _inAnalysis;
  int get analysisIndex => _analysisIndex;
  int get analysisMoveCount => _fenHistory.length;
  ch.Chess get displayGame => (_inAnalysis && _analysisGame != null) ? _analysisGame! : _chess;
  String? get analysisLastFrom => (_inAnalysis && _analysisIndex > 0) ? _fromHistory[_analysisIndex] : null;
  String? get analysisLastTo   => (_inAnalysis && _analysisIndex > 0) ? _toHistory[_analysisIndex]   : null;

  bool get isWhiteTurnNow => _chess.turn == ch.Color.WHITE;

  bool get isPlayerTurn {
    if (_mode == GameMode.twoPlayers || _mode == GameMode.puzzle) return true;
    if (_mode == GameMode.challenge) return isWhiteTurnNow; // player always white
    return _playerColor == PlayerColor.white ? isWhiteTurnNow : !isWhiteTurnNow;
  }

  bool get isChallengeOver => _challengeWon || _challengeLost;

  bool get isGameOver =>
      _status == GameStatus.checkmate ||
      _status == GameStatus.stalemate ||
      _status == GameStatus.draw ||
      _status == GameStatus.resigned ||
      _status == GameStatus.timeout;

  String get turnText {
    if (_status == GameStatus.waiting) return 'Выберите режим игры';
    if (_status == GameStatus.timeout) {
      final loser = isWhiteTurnNow ? 'Белые' : 'Чёрные';
      return '⏰ $loser проиграли по времени';
    }
    if (_aiThinking) return '♟ ИИ думает...';
    if (_status == GameStatus.checkmate) {
      final winner = isWhiteTurnNow ? 'Чёрные' : 'Белые';
      return '👑 $winner победили! Мат!';
    }
    if (_status == GameStatus.stalemate) return '🤝 Пат — ничья';
    if (_status == GameStatus.draw) return '🤝 Ничья';
    if (_status == GameStatus.resigned) return 'Партия завершена';
    final turn = isWhiteTurnNow ? 'Белые' : 'Чёрные';
    if (_status == GameStatus.check) return '⚠️ $turn ходят (ШАХ!)';
    return '$turn ходят';
  }

  // ── Start ──────────────────────────────────────────────────────────────────

  void startVsAI({
    int level = 3,
    PlayerColor playerColor = PlayerColor.white,
    TimeControl timeControl = TimeControl.none,
  }) {
    SavedGameService().clear();
    _stopTicker();
    _statsRecorded = false;
    _lastEloDelta = null;
    _undoUsed = 0;
    _ratingDisabled = false;
    _openingName = null;
    _moveHistory.clear();
    _clearGameRecord();
    _chess = ch.Chess();
    _mode = GameMode.vsAI;
    _aiLevel = level;
    _playerColor = playerColor;
    _timeControl = timeControl;
    SettingsService().setAiLevel(level);
    SettingsService().setAiColor(playerColor == PlayerColor.black ? 'black' : 'white');
    SettingsService().setTimeControlIndex(TimeControl.options.indexOf(timeControl));
    _status = GameStatus.playing;
    _selectedSquare = null;
    _legalTargets = [];
    _aiThinking = false;
    _boardFlipped = playerColor == PlayerColor.black;
    _lastFrom = null;
    _lastTo = null;
    _resetClocks();
    _fenHistory.add(_chess.fen);
    _fromHistory.add(null);
    _toHistory.add(null);
    notifyListeners();
    _startTicker();

    _evalScore = null;
    _aiArrowFrom = null;
    _aiArrowTo = null;
    _promotionHistory.add(null);
    _setupEvalListener();
    StockfishService().warmUp();
    PlayStreakService().recordPlay();
    _challengeType = null;
    _challengePlayerMoves = 0;
    _challengeWon = false;
    _challengeLost = false;
    _adaptiveLevelDelta = 0;
    if (playerColor == PlayerColor.black) _triggerAI();
  }

  void startChallenge(ChallengeType type) {
    // Determine AI level and starting FEN per challenge
    final int level;
    final String fen;
    switch (type) {
      case ChallengeType.noQueen:
        level = 5;
        fen = _noWhiteQueenFen; // player is white, without queen
        break;
      case ChallengeType.mateIn20:
        level = 4;
        fen = ch.Chess.DEFAULT_POSITION;
        break;
      case ChallengeType.survive30:
        level = 8;
        fen = ch.Chess.DEFAULT_POSITION;
        break;
    }

    SavedGameService().clear();
    _stopTicker();
    _statsRecorded = false;
    _lastEloDelta = null;
    _undoUsed = 0;
    _ratingDisabled = true; // challenges don't affect rating
    _openingName = null;
    _moveHistory.clear();
    _clearGameRecord();
    _chess = ch.Chess.fromFEN(fen);
    _mode = GameMode.challenge;
    _aiLevel = level;
    _playerColor = PlayerColor.white;
    _timeControl = TimeControl.none;
    _status = GameStatus.playing;
    _selectedSquare = null;
    _legalTargets = [];
    _aiThinking = false;
    _boardFlipped = false;
    _lastFrom = null;
    _lastTo = null;
    _resetClocks();
    _fenHistory.add(_chess.fen);
    _fromHistory.add(null);
    _toHistory.add(null);
    _evalScore = null;
    _aiArrowFrom = null;
    _aiArrowTo = null;
    _promotionHistory.add(null);
    _challengeType = type;
    _challengePlayerMoves = 0;
    _challengeWon = false;
    _challengeLost = false;
    _adaptiveLevelDelta = 0;
    notifyListeners();
    _setupEvalListener();
    StockfishService().warmUp();
  }

  void startTwoPlayers({TimeControl timeControl = TimeControl.none, String? startFen}) {
    SavedGameService().clear();
    _stopTicker();
    _statsRecorded = false;
    _openingName = null;
    _moveHistory.clear();
    _clearGameRecord();
    _chess = startFen != null ? ch.Chess.fromFEN(startFen) : ch.Chess();
    _mode = GameMode.twoPlayers;
    _timeControl = timeControl;
    SettingsService().setTimeControlIndex(TimeControl.options.indexOf(timeControl));
    _status = GameStatus.playing;
    _selectedSquare = null;
    _legalTargets = [];
    _aiThinking = false;
    _boardFlipped = false;
    _lastFrom = null;
    _lastTo = null;
    _evalScore = null;
    _aiArrowFrom = null;
    _aiArrowTo = null;
    _resetClocks();
    _fenHistory.add(_chess.fen);
    _fromHistory.add(null);
    _toHistory.add(null);
    _promotionHistory.add(null);
    _setupEvalListener();
    PlayStreakService().recordPlay();
    notifyListeners();
    _startTicker();
  }

  void startPuzzle(int index) {
    _stopTicker();
    _statsRecorded = false;
    _moveHistory.clear();
    _clearGameRecord();
    _currentPuzzleIndex = index.clamp(0, PuzzleService.puzzles.length - 1);
    _puzzleMoveIndex = 0;
    _puzzleSolved = false;
    _puzzleFailed = false;
    _mode = GameMode.puzzle;
    _timeControl = TimeControl.none;
    _aiArrowFrom = null;
    _aiArrowTo = null;
    _status = GameStatus.playing;
    final puzzle = PuzzleService.puzzles[_currentPuzzleIndex];
    _chess = ch.Chess.fromFEN(puzzle.fen);
    _selectedSquare = null;
    _legalTargets = [];
    _boardFlipped = _chess.turn != ch.Color.WHITE;
    _lastFrom = null;
    _lastTo = null;
    _fenHistory.add(_chess.fen);
    _fromHistory.add(null);
    _toHistory.add(null);
    _promotionHistory.add(null);
    notifyListeners();
  }

  void retryPuzzle() => startPuzzle(_currentPuzzleIndex);

  void nextPuzzle() {
    if (_currentPuzzleIndex < PuzzleService.puzzles.length - 1) {
      startPuzzle(_currentPuzzleIndex + 1);
    }
  }

  // ── Input ──────────────────────────────────────────────────────────────────

  void onSquareTap(String square) {
    if (isGameOver) return;
    if (_status == GameStatus.waiting) return;
    if (_aiThinking) return;
    if (!isPlayerTurn) return;
    if (awaitingPromotion) return;

    if (_selectedSquare == null) {
      _trySelect(square);
    } else if (_legalTargets.contains(square)) {
      if (_isPromotion(_selectedSquare!, square)) {
        onSquareTapPromotion(_selectedSquare!, square);
      } else {
        _executeMove(_selectedSquare!, square);
      }
    } else {
      _trySelect(square);
    }
  }

  void _trySelect(String square) {
    final piece = _chess.get(square);
    if (piece == null) { _clearSelection(); return; }

    final isPieceWhite = piece.color == ch.Color.WHITE;
    if (isWhiteTurnNow != isPieceWhite) { _clearSelection(); return; }

    _selectedSquare = square;
    final allMoves = _chess.generate_moves();
    _legalTargets = allMoves
        .where((m) => _alg(m.from) == square)
        .map((m) => _alg(m.to))
        .toSet()
        .toList();
    notifyListeners();
  }

  void _clearSelection() {
    _selectedSquare = null;
    _legalTargets = [];
    notifyListeners();
  }

  void _clearHint() {
    _hintFrom = null;
    _hintTo = null;
    _hintLoading = false;
  }

  void requestHint() {
    if (_hintLoading || isGameOver || !isPlayerTurn || _status == GameStatus.waiting) return;
    _clearHint();
    _hintLoading = true;
    notifyListeners();

    StockfishService().getBestMove(_chess.fen, 5).then((move) {
      _hintFrom = move?['from'];
      _hintTo = move?['to'];
      _hintLoading = false;
      notifyListeners();
    });
  }

  bool _isPromotion(String from, String to) {
    final piece = _chess.get(from);
    if (piece?.type != ch.PieceType.PAWN) return false;
    final toRank = int.tryParse(to[1]) ?? 0;
    return toRank == 8 || toRank == 1;
  }

  void onSquareTapPromotion(String from, String to) {
    // Called from UI when pawn reaches last rank — pause for dialog
    _promotionFrom = from;
    _promotionTo = to;
    _selectedSquare = null;
    _legalTargets = [];
    notifyListeners();
  }

  void completePromotion(String piece) {
    if (_promotionFrom == null || _promotionTo == null) return;
    final from = _promotionFrom!;
    final to = _promotionTo!;
    _promotionFrom = null;
    _promotionTo = null;
    _redoStack.clear();
    _executeMove(from, to, piece);
  }

  void cancelPromotion() {
    _promotionFrom = null;
    _promotionTo = null;
    _clearSelection();
  }

  void _executeMove(String from, String to, [String promotion = 'q']) {
    _redoStack.clear();
    _clearHint();
    final piece = _chess.get(from);
    final isCapture = _chess.get(to) != null;
    final wasWhite = isWhiteTurnNow;
    final moveMap = <String, String>{'from': from, 'to': to};

    if (piece?.type == ch.PieceType.PAWN) {
      final toRank = int.tryParse(to[1]) ?? 0;
      if (toRank == 8 || toRank == 1) moveMap['promotion'] = promotion;
    }

    final dynamic result = _chess.move(moveMap);
    if (result == null || result == false) { _clearSelection(); return; }

    // chess 0.8.1 move() returns bool, not Map — get SAN from history
    final List<dynamic> _h1 = _chess.getHistory();
    if (_h1.isNotEmpty) _moveHistory.add(_h1.last.toString());

    _lastFrom = from;
    _lastTo = to;
    _selectedSquare = null;
    _legalTargets = [];
    _addIncrement(wasWhite);
    _updateStatus();
    _playMoveSound(isCapture);
    _openingName = OpeningService.detect(_moveHistory);
    _fenHistory.add(_chess.fen);
    _fromHistory.add(from);
    _toHistory.add(to);
    _promotionHistory.add(moveMap['promotion']);

    if (_mode == GameMode.puzzle) {
      _handlePuzzleMove(from, to, promotion);
      return;
    }

    if (_mode == GameMode.challenge) {
      // Count player half-moves
      final isMyMove = (wasWhite == (_playerColor == PlayerColor.white));
      if (isMyMove) _challengePlayerMoves++;
      _checkChallengeConditions();
      notifyListeners();
      if (!isChallengeOver && !isGameOver && !isPlayerTurn) _triggerAI();
      return;
    }

    if (isGameOver && _mode != GameMode.vsAI) _saveGameToHistory();
    notifyListeners();
    if (!isGameOver && _mode == GameMode.vsAI && !isPlayerTurn) {
      _triggerAI();
    } else {
      _requestEval();
      if (!isGameOver && _mode == GameMode.twoPlayers) _saveCurrentGame();
    }
  }

  void _checkChallengeConditions() {
    if (_challengeType == null || _challengeWon || _challengeLost) return;
    switch (_challengeType!) {
      case ChallengeType.noQueen:
        if (_chess.in_checkmate) {
          final whiteJustLost = _chess.turn == ch.Color.WHITE;
          _challengeWon = !whiteJustLost; // player is white
          _challengeLost = whiteJustLost;
        } else if (isGameOver) {
          _challengeLost = true;
        }
        break;
      case ChallengeType.mateIn20:
        if (_chess.in_checkmate) {
          final whiteJustLost = _chess.turn == ch.Color.WHITE;
          if (!whiteJustLost && _challengePlayerMoves <= 20) {
            _challengeWon = true;
          } else {
            _challengeLost = true;
          }
        } else if (_challengePlayerMoves > 20 || isGameOver) {
          _challengeLost = true;
        }
        break;
      case ChallengeType.survive30:
        if (_chess.in_checkmate) {
          final whiteJustLost = _chess.turn == ch.Color.WHITE;
          _challengeLost = whiteJustLost; // player is white
          _challengeWon = !whiteJustLost;
        } else if (_challengePlayerMoves >= 30 && isWhiteTurnNow) {
          // Only counts once the AI has made its reply to the 30th player move.
          _challengeWon = true;
        } else if (isGameOver) {
          _challengeLost = true;
        }
        break;
    }
  }

  void _handlePuzzleMove(String from, String to, String prom) {
    final puzzle = PuzzleService.puzzles[_currentPuzzleIndex];
    final expected = puzzle.solution[_puzzleMoveIndex];
    final made = '$from$to';
    final madeWithProm = '$from${to}$prom';

    if (made == expected || madeWithProm == expected) {
      _puzzleMoveIndex++;
      if (_puzzleMoveIndex >= puzzle.solution.length) {
        _puzzleSolved = true;
        if (!_statsRecorded) {
          _statsRecorded = true;
          StatsService().recordPuzzle();
        }
        notifyListeners();
        return;
      }
      notifyListeners();
      Future.delayed(const Duration(milliseconds: 600), () {
        if (_puzzleMoveIndex < puzzle.solution.length) {
          final opp = puzzle.solution[_puzzleMoveIndex];
          final f = opp.substring(0, 2);
          final t = opp.substring(2, 4);
          final map = <String, String>{'from': f, 'to': t};
          if (opp.length > 4) map['promotion'] = opp[4];
          _chess.move(map);
          _lastFrom = f;
          _lastTo = t;
          _puzzleMoveIndex++;
          _updateStatus();
          notifyListeners();
        }
      });
    } else {
      _puzzleFailed = true;
      StatsService().resetPuzzleStreak();
      notifyListeners();
    }
  }

  // ── Timer ──────────────────────────────────────────────────────────────────

  void _resetClocks() {
    _whiteTime = _timeControl.seconds;
    _blackTime = _timeControl.seconds;
  }

  void _startTicker() {
    if (!_timeControl.hasTimer) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onTick() {
    if (isGameOver) { _stopTicker(); return; }

    if (isWhiteTurnNow) {
      _whiteTime--;
      if (_whiteTime <= 0) {
        _whiteTime = 0;
        _stopTicker();
        _status = GameStatus.timeout;
        _recordStats(_status);
        SoundService().play(
          _playerColor == PlayerColor.black ? ChessSound.gameWin : ChessSound.gameLose,
        );
        notifyListeners();
        return;
      }
    } else {
      _blackTime--;
      if (_blackTime <= 0) {
        _blackTime = 0;
        _stopTicker();
        _status = GameStatus.timeout;
        _recordStats(_status);
        SoundService().play(
          _playerColor == PlayerColor.white ? ChessSound.gameWin : ChessSound.gameLose,
        );
        notifyListeners();
        return;
      }
    }
    notifyListeners();
  }

  void _addIncrement(bool wasWhite) {
    if (_timeControl.increment <= 0) return;
    if (wasWhite) {
      _whiteTime += _timeControl.increment;
    } else {
      _blackTime += _timeControl.increment;
    }
  }

  static String formatTime(int seconds) {
    if (seconds <= 0) return '0:00';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  bool isLowTime(bool forWhite) {
    if (!_timeControl.hasTimer) return false;
    final t = forWhite ? _whiteTime : _blackTime;
    return t <= 10;
  }

  // ── Stats ─────────────────────────────────────────────────────────────────

  void _recordStats(GameStatus finalStatus) {
    if (_statsRecorded || _mode == GameMode.puzzle) return;
    _statsRecorded = true;
    final s = StatsService();
    if (_mode == GameMode.vsAI) {
      bool? playerWon;
      if (finalStatus == GameStatus.stalemate || finalStatus == GameStatus.draw) {
        s.recordAiDraw();
        playerWon = null;
      } else if (finalStatus == GameStatus.resigned) {
        s.recordAiLoss();
        playerWon = false;
      } else if (finalStatus == GameStatus.checkmate ||
                 finalStatus == GameStatus.timeout) {
        final playerIsWhite = _playerColor == PlayerColor.white;
        final whiteJustLost = _chess.turn == ch.Color.WHITE;
        final playerLost = playerIsWhite == whiteJustLost;
        if (finalStatus == GameStatus.timeout) {
          final timedOutIsPlayer = playerIsWhite == isWhiteTurnNow;
          playerWon = !timedOutIsPlayer;
          timedOutIsPlayer ? s.recordAiLoss() : s.recordAiWin();
        } else {
          playerWon = !playerLost;
          playerLost ? s.recordAiLoss() : s.recordAiWin();
        }
      }
      if (!_ratingDisabled) {
        EloService().recordGame(_aiLevel, playerWon).then((delta) {
          _lastEloDelta = delta;
          notifyListeners();
        });
      }
      // Record for adaptive AI (only real games, not challenges)
      AdaptiveAIService().recordResult(_aiLevel, playerWon).then((_) async {
        final delta = await AdaptiveAIService().levelSuggestion(_aiLevel);
        _adaptiveLevelDelta = delta;
        notifyListeners();
      });
    } else if (_mode == GameMode.twoPlayers) {
      if (finalStatus == GameStatus.stalemate || finalStatus == GameStatus.draw) {
        s.recordPvpDraw();
      } else if (finalStatus == GameStatus.checkmate ||
                 finalStatus == GameStatus.timeout) {
        final whiteWon = _chess.turn == ch.Color.BLACK;
        whiteWon ? s.recordPvpWhite() : s.recordPvpBlack();
      }
    }
  }

  // ── Chess logic ───────────────────────────────────────────────────────────

  void _updateStatus() {
    if (_chess.in_checkmate) {
      _status = GameStatus.checkmate;
      _stopTicker();
      _recordStats(_status);
    } else if (_chess.in_stalemate) {
      _status = GameStatus.stalemate;
      _stopTicker();
      _recordStats(_status);
    } else if (_chess.in_draw) {
      _status = GameStatus.draw;
      _stopTicker();
      _recordStats(_status);
    } else if (_chess.in_check) {
      _status = GameStatus.check;
    } else {
      _status = GameStatus.playing;
    }
  }

  void _triggerAI() {
    _aiThinking = true;
    _aiArrowFrom = null;
    _aiArrowTo = null;
    notifyListeners();

    StockfishService().onMovePreview = (from, to) {
      if (_aiThinking) {
        _aiArrowFrom = from;
        _aiArrowTo = to;
        notifyListeners();
      }
    };

    StockfishService().getBestMove(_chess.fen, _aiLevel).then((move) {
      StockfishService().onMovePreview = null;
      _aiArrowFrom = null;
      _aiArrowTo = null;
      if (move == null) {
        _aiThinking = false;
        notifyListeners();
        return;
      }
      final isCapture = _chess.get(move['to']!) != null;
      final wasWhite = isWhiteTurnNow;
      final dynamic aiResult = _chess.move(move);
      // Stale move from a cancelled hint search — retry AI
      if (aiResult == null || aiResult == false) {
        _triggerAI();
        return;
      }
      // chess 0.8.1 move() returns bool — get SAN from history
      final List<dynamic> _h2 = _chess.getHistory();
      if (_h2.isNotEmpty) _moveHistory.add(_h2.last.toString());
      _lastFrom = move['from'];
      _lastTo = move['to'];
      _aiThinking = false;
      _addIncrement(wasWhite);
      _updateStatus();
      _playMoveSound(isCapture);
      _openingName = OpeningService.detect(_moveHistory);
      _fenHistory.add(_chess.fen);
      _fromHistory.add(move['from']);
      _toHistory.add(move['to']);
      _promotionHistory.add(move['promotion']);
      if (_mode == GameMode.challenge) {
        _checkChallengeConditions();
        notifyListeners();
        return;
      }
      if (isGameOver) {
        _saveGameToHistory();
        SavedGameService().clear();
      } else {
        _saveCurrentGame();
      }
      notifyListeners();
    });
  }

  void _setupEvalListener() {
    StockfishService().onScoreUpdate = (cp) {
      _evalScore = cp;
      notifyListeners();
    };
  }

  void _requestEval() {
    if (isGameOver || _mode != GameMode.twoPlayers) return;
    StockfishService().getBestMove(_chess.fen, 3); // quick 400ms eval
  }

  void _playMoveSound(bool isCapture) {
    final snd = SoundService();
    if (isGameOver) {
      if (_status == GameStatus.checkmate) {
        final playerWon =
            (isWhiteTurnNow) == (_playerColor == PlayerColor.black);
        snd.play(playerWon ? ChessSound.gameWin : ChessSound.gameLose);
        HapticFeedback.heavyImpact();
      }
    } else if (_status == GameStatus.check) {
      snd.play(ChessSound.check);
      HapticFeedback.mediumImpact();
    } else if (isCapture) {
      snd.play(ChessSound.capture);
      HapticFeedback.mediumImpact();
    } else {
      snd.play(ChessSound.move);
      HapticFeedback.lightImpact();
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void undoMove() {
    _clearHint();
    if (_status == GameStatus.waiting) return;
    if (_aiThinking) {
      StockfishService().stop();
      _aiThinking = false;
    }

    if (_mode == GameMode.puzzle) {
      retryPuzzle();
      return;
    }

    void _popLast() {
      _chess.undo_move();
      _fenHistory.removeLast();
      _fromHistory.removeLast();
      _toHistory.removeLast();
      if (_promotionHistory.isNotEmpty) _promotionHistory.removeLast();
      if (_moveHistory.isNotEmpty) _moveHistory.removeLast();
    }

    if (_mode == GameMode.vsAI) {
      // Need at least init + player + AI (3 entries) to undo a full round
      if (_fenHistory.length < 3 || _undoUsed >= _maxUndosVsAI) return;
      _undoUsed++;
      _ratingDisabled = true;
      _popLast(); // undo AI's last move
      // Now save player's move to redo and undo it
      final pFrom = _fromHistory.last;
      final pTo = _toHistory.last;
      final pProm = _promotionHistory.isNotEmpty ? _promotionHistory.last : null;
      if (pFrom != null && pTo != null) {
        _redoStack.add(_RedoEntry(pFrom, pTo, pProm));
      }
      _popLast(); // undo player's move
    } else {
      if (_fenHistory.length < 2) return;
      final from = _fromHistory.last;
      final to = _toHistory.last;
      final prom = _promotionHistory.isNotEmpty ? _promotionHistory.last : null;
      if (from != null && to != null) {
        _redoStack.add(_RedoEntry(from, to, prom));
      }
      _popLast();
    }

    _selectedSquare = null;
    _legalTargets = [];
    _lastFrom = _fromHistory.length > 1 ? _fromHistory.last : null;
    _lastTo = _toHistory.length > 1 ? _toHistory.last : null;
    if (isGameOver) {
      _status = GameStatus.playing;
      _startTicker();
    }
    _updateStatus();
    notifyListeners();
  }

  void redoMove() {
    if (!canRedo) return;
    final entry = _redoStack.removeLast();
    final map = <String, String>{'from': entry.from, 'to': entry.to};
    if (entry.promotion != null) map['promotion'] = entry.promotion!;

    final isCapture = _chess.get(entry.to) != null;
    final wasWhite = isWhiteTurnNow;
    final dynamic result = _chess.move(map);
    if (result == null || result == false) return;

    // chess 0.8.1 move() returns bool — get SAN from history
    final List<dynamic> _h3 = _chess.getHistory();
    if (_h3.isNotEmpty) _moveHistory.add(_h3.last.toString());

    _lastFrom = entry.from;
    _lastTo = entry.to;
    _fenHistory.add(_chess.fen);
    _fromHistory.add(entry.from);
    _toHistory.add(entry.to);
    _promotionHistory.add(entry.promotion);

    _selectedSquare = null;
    _legalTargets = [];
    _addIncrement(wasWhite);
    _updateStatus();
    _playMoveSound(isCapture);
    _openingName = OpeningService.detect(_moveHistory);
    notifyListeners();

    if (!isGameOver && _mode == GameMode.vsAI && !isPlayerTurn) {
      _triggerAI();
    }
  }

  void importFen(String fen) {
    final newChess = ch.Chess.fromFEN(fen.trim()); // throws on invalid FEN
    _stopTicker();
    _statsRecorded = false;
    _openingName = null;
    _moveHistory.clear();
    _clearGameRecord();
    _chess = newChess;
    _mode = GameMode.twoPlayers;
    _status = GameStatus.playing;
    _selectedSquare = null;
    _legalTargets = [];
    _aiThinking = false;
    _boardFlipped = false;
    _lastFrom = null;
    _lastTo = null;
    _evalScore = null;
    _aiArrowFrom = null;
    _aiArrowTo = null;
    _fenHistory.add(_chess.fen);
    _fromHistory.add(null);
    _toHistory.add(null);
    _promotionHistory.add(null);
    _updateStatus();
    notifyListeners();
  }

  /// Start vs AI from an imported FEN position.
  void importFenVsAI(String fen, {int level = 3}) {
    importFen(fen);
    _mode = GameMode.vsAI;
    _aiLevel = level;
    _playerColor = _chess.turn == ch.Color.WHITE ? PlayerColor.white : PlayerColor.black;
    SavedGameService().clear();
    // If it's AI's turn immediately, trigger it
    if (!isGameOver && _chess.turn != (_playerColor == PlayerColor.white ? ch.Color.WHITE : ch.Color.BLACK)) {
      _triggerAI();
    }
    notifyListeners();
  }

  /// Start 2-player from an imported FEN position.
  void importFenTwoPlayers(String fen) {
    importFen(fen);
    _mode = GameMode.twoPlayers;
    SavedGameService().clear();
    notifyListeners();
  }

  void resign() {
    if (_mode == GameMode.challenge) {
      if (isChallengeOver) return;
      StockfishService().stop();
      _aiArrowFrom = null;
      _aiArrowTo = null;
      _stopTicker();
      _status = GameStatus.resigned;
      _challengeLost = true;
      notifyListeners();
      return;
    }
    if (isGameOver) return;
    StockfishService().stop();
    _aiArrowFrom = null;
    _aiArrowTo = null;
    _stopTicker();
    _status = GameStatus.resigned;
    _recordStats(_status);
    _saveGameToHistory();
    notifyListeners();
  }

  void flipBoard() {
    _boardFlipped = !_boardFlipped;
    notifyListeners();
  }

  // ── Analysis ──────────────────────────────────────────────────────────────

  void _clearGameRecord() {
    _fenHistory.clear();
    _fromHistory.clear();
    _toHistory.clear();
    _promotionHistory.clear();
    _redoStack.clear();
    _inAnalysis = false;
    _analysisGame = null;
    _analysisIndex = 0;
  }

  void enterAnalysis() {
    if (!isGameOver || _fenHistory.isEmpty) return;
    _inAnalysis = true;
    _analysisIndex = _fenHistory.length - 1;
    _analysisGame = ch.Chess.fromFEN(_fenHistory[_analysisIndex]);
    notifyListeners();
  }

  void exitAnalysis() {
    _inAnalysis = false;
    _analysisGame = null;
    notifyListeners();
  }

  void stepBackAnalysis() {
    if (!_inAnalysis || _analysisIndex <= 0) return;
    _analysisIndex--;
    _analysisGame = ch.Chess.fromFEN(_fenHistory[_analysisIndex]);
    notifyListeners();
  }

  void stepForwardAnalysis() {
    if (!_inAnalysis || _analysisIndex >= _fenHistory.length - 1) return;
    _analysisIndex++;
    _analysisGame = ch.Chess.fromFEN(_fenHistory[_analysisIndex]);
    notifyListeners();
  }

  void goToStartAnalysis() {
    if (!_inAnalysis) return;
    _analysisIndex = 0;
    _analysisGame = ch.Chess.fromFEN(_fenHistory[0]);
    notifyListeners();
  }

  void goToEndAnalysis() {
    if (!_inAnalysis) return;
    _analysisIndex = _fenHistory.length - 1;
    _analysisGame = ch.Chess.fromFEN(_fenHistory[_analysisIndex]);
    notifyListeners();
  }

  // Jump to a specific half-move in the move list (enters analysis mode if needed)
  void goToMoveAnalysis(int halfMoveIndex) {
    if (halfMoveIndex < 0 || halfMoveIndex >= _fenHistory.length) return;
    if (!_inAnalysis) _inAnalysis = true;
    _analysisIndex = halfMoveIndex;
    _analysisGame = ch.Chess.fromFEN(_fenHistory[halfMoveIndex]);
    notifyListeners();
  }

  // ── Share / copy ──────────────────────────────────────────────────────────

  Future<void> copyPositionToClipboard() async {
    final fen = _chess.fen;
    final pgn = _buildPgn();
    final text = 'FEN: $fen\n\nPGN: $pgn';
    await Clipboard.setData(ClipboardData(text: text));
  }

  String _buildPgn() {
    final buf = StringBuffer();
    for (int i = 0; i < _moveHistory.length; i++) {
      if (i % 2 == 0) buf.write('${i ~/ 2 + 1}. ');
      buf.write('${_moveHistory[i]} ');
    }
    return buf.toString().trim();
  }

  void _saveGameToHistory() {
    if (_mode == GameMode.puzzle) return;
    String result;
    if (_status == GameStatus.checkmate) {
      final playerIsWhite = _playerColor == PlayerColor.white;
      final whiteWon = _chess.turn == ch.Color.BLACK;
      if (_mode == GameMode.vsAI) {
        result = (playerIsWhite == whiteWon) ? 'win' : 'loss';
      } else {
        result = whiteWon ? 'win' : 'loss';
      }
    } else if (_status == GameStatus.resigned) {
      result = 'resigned';
    } else if (_status == GameStatus.timeout) {
      result = 'timeout';
    } else {
      result = 'draw';
    }
    final record = GameRecord(
      mode: _mode == GameMode.vsAI ? 'vsAI' : 'twoPlayers',
      result: result,
      aiLevel: _mode == GameMode.vsAI ? _aiLevel : null,
      movesCount: _moveHistory.length,
      pgn: _buildPgn(),
      date: DateTime.now(),
      opening: _openingName,
      playerColor: _mode == GameMode.vsAI
          ? (_playerColor == PlayerColor.white ? 'white' : 'black')
          : null,
    );
    GameHistoryService().save(record);
  }

  // ── Save / Resume ─────────────────────────────────────────────────────────

  void _saveCurrentGame() {
    if (isGameOver || _mode == GameMode.puzzle || _moveHistory.isEmpty) return;
    SavedGameService().save(SavedGame(
      fen: _chess.fen,
      mode: _mode,
      playerColor: _playerColor,
      aiLevel: _aiLevel,
      timeControl: _timeControl,
      moveHistory: List.from(_moveHistory),
      whiteTime: _whiteTime,
      blackTime: _blackTime,
      lastFrom: _lastFrom,
      lastTo: _lastTo,
    ));
  }

  void resumeGame(SavedGame saved) {
    _stopTicker();
    StockfishService().stop();
    _statsRecorded = false;
    _lastEloDelta = null;
    _openingName = OpeningService.detect(saved.moveHistory);
    _moveHistory = List.from(saved.moveHistory);
    _clearGameRecord();
    _chess = ch.Chess.fromFEN(saved.fen);
    _mode = saved.mode;
    _aiLevel = saved.aiLevel;
    _playerColor = saved.playerColor;
    _timeControl = saved.timeControl;
    _status = GameStatus.playing;
    if (_chess.in_check) _status = GameStatus.check;
    _selectedSquare = null;
    _legalTargets = [];
    _hintFrom = null;
    _hintTo = null;
    _hintLoading = false;
    _aiThinking = false;
    _inAnalysis = false;
    _boardFlipped = _mode == GameMode.vsAI
        ? saved.playerColor == PlayerColor.black
        : false;
    _lastFrom = saved.lastFrom;
    _lastTo = saved.lastTo;
    _evalScore = null;
    _aiArrowFrom = null;
    _aiArrowTo = null;
    // Seed fenHistory with current position so undo works going forward
    _fenHistory.add(_chess.fen);
    _fromHistory.add(null);
    _toHistory.add(null);
    _promotionHistory.add(null);

    if (_timeControl.seconds > 0) {
      _whiteTime = saved.whiteTime > 0 ? saved.whiteTime : _timeControl.seconds;
      _blackTime = saved.blackTime > 0 ? saved.blackTime : _timeControl.seconds;
    }

    _setupEvalListener();
    StockfishService().warmUp();
    notifyListeners();
    _startTicker();
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }

  String _alg(int idx) => '${'abcdefgh'[idx & 7]}${8 - (idx >> 4)}';
}

class _RedoEntry {
  final String from, to;
  final String? promotion;
  const _RedoEntry(this.from, this.to, this.promotion);
}
