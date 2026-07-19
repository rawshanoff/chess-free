import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static final SettingsService _i = SettingsService._();
  factory SettingsService() => _i;
  SettingsService._();

  static const _kSound      = 'snd';
  static const _kTheme      = 'theme';
  static const _kAiLevel    = 'ai_level';
  static const _kAiColor    = 'ai_color';  // 'white' | 'black'
  static const _kTimeCtrl   = 'time_ctrl'; // index into TimeControl.options
  static const _kSoundTheme  = 'sound_theme';
  static const _kPieceTheme = 'piece_theme';
  static const _kBoardPosition = 'board_position'; // 'top' | 'center' | 'bottom'

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // ── Sound ────────────────────────────────────────────────────────────────
  bool get soundEnabled => _prefs?.getBool(_kSound) ?? true;
  Future<void> setSoundEnabled(bool v) => _prefs!.setBool(_kSound, v);

  // ── Board theme ──────────────────────────────────────────────────────────
  String get themeName => _prefs?.getString(_kTheme) ?? 'Классика';
  Future<void> setThemeName(String name) => _prefs!.setString(_kTheme, name);

  // ── AI settings ──────────────────────────────────────────────────────────
  int get aiLevel => _prefs?.getInt(_kAiLevel) ?? 3;
  Future<void> setAiLevel(int v) => _prefs!.setInt(_kAiLevel, v);

  String get aiColor => _prefs?.getString(_kAiColor) ?? 'white';
  Future<void> setAiColor(String v) => _prefs!.setString(_kAiColor, v);

  // ── Time control ─────────────────────────────────────────────────────────
  int get timeControlIndex => _prefs?.getInt(_kTimeCtrl) ?? 0;
  Future<void> setTimeControlIndex(int v) => _prefs!.setInt(_kTimeCtrl, v);

  // ── Sound theme ──────────────────────────────────────────────────────────
  String get soundThemeName => _prefs?.getString(_kSoundTheme) ?? 'Классика';
  Future<void> setSoundThemeName(String v) => _prefs!.setString(_kSoundTheme, v);

  // ── Piece theme ──────────────────────────────────────────────────────────
  String get pieceThemeName => _prefs?.getString(_kPieceTheme) ?? 'Классика';
  Future<void> setPieceThemeName(String v) => _prefs!.setString(_kPieceTheme, v);

  // ── Board position ───────────────────────────────────────────────────────
  String get boardPosition => _prefs?.getString(_kBoardPosition) ?? 'center';
  Future<void> setBoardPosition(String v) => _prefs!.setString(_kBoardPosition, v);
}
