import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

enum ChessSound { move, capture, check, gameWin, gameLose }

enum SoundTheme {
  classic('Классика'),
  wood('Дерево'),
  metal('Металл'),
  minimal('Минимал');

  final String label;
  const SoundTheme(this.label);
}

// Sound parameters per theme: (moveHz, captureHz, checkHz, volume multiplier)
typedef _ThemeParams = ({double move, double capture, double check, double vol, double dur});

class SoundService {
  static final SoundService _instance = SoundService._();
  factory SoundService() => _instance;
  SoundService._();

  bool enabled = true;
  SoundTheme _theme = SoundTheme.classic;
  SoundTheme get theme => _theme;

  // Cached WAV bytes per theme
  final Map<SoundTheme, Map<ChessSound, Uint8List>> _cache = {};

  void setTheme(SoundTheme t) {
    _theme = t;
    // Clear cache for re-generation
    _cache.remove(t);
  }

  static const _params = <SoundTheme, _ThemeParams>{
    SoundTheme.classic: (move: 600,  capture: 280,  check: 880,  vol: 0.45, dur: 1.0),
    SoundTheme.wood:    (move: 350,  capture: 200,  check: 520,  vol: 0.55, dur: 1.3),
    SoundTheme.metal:   (move: 1200, capture: 600,  check: 1760, vol: 0.35, dur: 0.8),
    SoundTheme.minimal: (move: 800,  capture: 400,  check: 1000, vol: 0.25, dur: 0.5),
  };

  Map<ChessSound, Uint8List> _buildCache(SoundTheme t) {
    final p = _params[t]!;
    return {
      ChessSound.move:     _makeWav(p.move,    0.06 * p.dur, volume: p.vol * 0.9),
      ChessSound.capture:  _makeWav(p.capture, 0.10 * p.dur, volume: p.vol),
      ChessSound.check:    _makeWav(p.check,   0.14 * p.dur, volume: p.vol * 0.85),
      ChessSound.gameWin:  _makeMelody(
        [523 * p.move / 600, 659 * p.move / 600, 784 * p.move / 600, 1047 * p.move / 600],
        0.12 * p.dur, volume: p.vol * 0.9,
      ),
      ChessSound.gameLose: _makeMelody(
        [784 * p.move / 600, 659 * p.move / 600, 523 * p.move / 600, 392 * p.move / 600],
        0.12 * p.dur, volume: p.vol * 0.9,
      ),
    };
  }

  Uint8List _getWav(ChessSound sound) {
    _cache[_theme] ??= _buildCache(_theme);
    return _cache[_theme]![sound]!;
  }

  Future<void> play(ChessSound sound) async {
    if (!enabled) return;
    final wav = _getWav(sound);
    final player = AudioPlayer();
    try {
      await player.play(BytesSource(wav));
      player.onPlayerComplete.first.then((_) => player.dispose());
    } catch (_) {
      player.dispose();
    }
  }

  // Generate a single-tone WAV with exponential decay envelope
  static Uint8List _makeWav(double hz, double seconds, {double volume = 0.5}) {
    const rate = 44100;
    final n = (rate * seconds).round();
    final buf = ByteData(44 + n * 2);
    _writeHeader(buf, n);

    for (int i = 0; i < n; i++) {
      final env = i < n * 0.05
          ? i / (n * 0.05)
          : math.exp(-(i - n * 0.05) / (n * 0.35));
      final v = (math.sin(2 * math.pi * hz * i / rate) * env * volume * 32767)
          .round()
          .clamp(-32767, 32767);
      buf.setInt16(44 + i * 2, v, Endian.little);
    }
    return buf.buffer.asUint8List();
  }

  // Generate a melody (sequence of notes)
  static Uint8List _makeMelody(List<double> freqs, double noteDur, {double volume = 0.4}) {
    const rate = 44100;
    final noteLen = (rate * noteDur).round();
    final total = noteLen * freqs.length;
    final buf = ByteData(44 + total * 2);
    _writeHeader(buf, total);

    for (int ni = 0; ni < freqs.length; ni++) {
      final hz = freqs[ni];
      for (int i = 0; i < noteLen; i++) {
        final env = i < noteLen * 0.05
            ? i / (noteLen * 0.05)
            : math.exp(-(i - noteLen * 0.05) / (noteLen * 0.4));
        final v = (math.sin(2 * math.pi * hz * i / rate) * env * volume * 32767)
            .round()
            .clamp(-32767, 32767);
        buf.setInt16(44 + (ni * noteLen + i) * 2, v, Endian.little);
      }
    }
    return buf.buffer.asUint8List();
  }

  static void _writeHeader(ByteData buf, int numSamples) {
    void str(int off, String s) {
      for (int i = 0; i < s.length; i++) {
        buf.setUint8(off + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    buf.setUint32(4, 36 + numSamples * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    buf.setUint32(16, 16, Endian.little);
    buf.setUint16(20, 1, Endian.little);  // PCM
    buf.setUint16(22, 1, Endian.little);  // mono
    buf.setUint32(24, 44100, Endian.little);
    buf.setUint32(28, 88200, Endian.little);
    buf.setUint16(32, 2, Endian.little);
    buf.setUint16(34, 16, Endian.little);
    str(36, 'data');
    buf.setUint32(40, numSamples * 2, Endian.little);
  }
}
