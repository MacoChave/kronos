import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

/// Estados de sonido: cada uno reemplaza al anterior, nunca suenan dos a la vez.
enum AudioCue { none, beep, doubleBeep, tripleBeep }

class AudioService {
  static const String beepSound = 'beep.wav';
  static const String doubleBeepSound = 'double_beep.wav';
  static const String tripleBeepSound = 'triple_beep.wav';

  /// Único reproductor compartido: garantiza que solo suene un sonido.
  AudioPlayer? _player;

  /// Estado (cue) activo actualmente.
  AudioCue _currentCue = AudioCue.none;
  AudioCue get currentCue => _currentCue;

  /// Token incremental; invalida reproducciones en vuelo que ya fueron
  /// reemplazadas por un estado más nuevo (o canceladas por stop).
  int _generation = 0;

  Future<void> preload() async {
    try {
      await FlameAudio.audioCache.loadAll([
        beepSound,
        doubleBeepSound,
        tripleBeepSound,
      ]);
    } catch (e) {
      if (kDebugMode) {
        print('Error preloading audio files: $e');
      }
    }
  }

  /// Bip con volumen creciente: [volume] entre 0.0 y 1.0.
  Future<void> playBeep(double volume) {
    return _playCue(AudioCue.beep, beepSound, volume.clamp(0.0, 1.0));
  }

  /// Doble bip (reinicio del contador).
  Future<void> playDoubleBeep() {
    return _playCue(AudioCue.doubleBeep, doubleBeepSound, 1.0);
  }

  /// Triple bip (fin del contador).
  Future<void> playTripleBeep() {
    return _playCue(AudioCue.tripleBeep, tripleBeepSound, 1.0);
  }

  /// Cambia al nuevo estado: detiene el sonido anterior y reproduce solo
  /// el actual. No encola; si llega otro cue mientras se prepara, este se
  /// descarta.
  Future<void> _playCue(AudioCue cue, String file, double volume) async {
    final int token = ++_generation;
    _currentCue = cue;
    try {
      final AudioPlayer player = _player ??= _createPlayer();
      await player.stop();
      if (token != _generation) return; // Ya fue reemplazado o cancelado.
      await player.play(
        AssetSource(file),
        volume: volume,
        mode: PlayerMode.lowLatency,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error playing $cue: $e');
      }
    }
  }

  AudioPlayer _createPlayer() {
    final AudioPlayer player = AudioPlayer();
    // Usa el caché global de FlameAudio (prefijo assets/audio/).
    player.audioCache = FlameAudio.audioCache;
    player.setReleaseMode(ReleaseMode.stop);
    return player;
  }

  /// Cancela y detiene cualquier sonido en curso (efectos incluidos).
  void stop() {
    _generation++;
    _currentCue = AudioCue.none;
    try {
      _player?.stop();
      FlameAudio.bgm.stop();
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping audio: $e');
      }
    }
  }

  /// Detiene y libera el reproductor (usar al destruir el controlador).
  void dispose() {
    stop();
    final AudioPlayer? player = _player;
    _player = null;
    try {
      player?.dispose();
    } catch (e) {
      if (kDebugMode) {
        print('Error disposing audio: $e');
      }
    }
  }
}
