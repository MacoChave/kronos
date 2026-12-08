import 'package:flutter_test/flutter_test.dart';
import 'package:kronos/features/timer/data/service/audio_service.dart';
import 'package:kronos/features/timer/data/service/vibration_service.dart';
import 'package:kronos/features/timer/domain/entities/timer_config.dart';
import 'package:kronos/features/timer/presentation/controller/timer_controller.dart';

class FakeAudioService extends AudioService {
  final List<String> calls = [];

  @override
  Future<void> preload() async {}

  @override
  Future<void> playBeep(double volume) async => calls.add('beep:$volume');

  @override
  Future<void> playDoubleBeep() async => calls.add('double');

  @override
  Future<void> playExplosion() async => calls.add('explosion');

  @override
  void stop() => calls.add('stop');

  @override
  void dispose() {}
}

class FakeVibrationService extends VibrationService {
  final List<double> intensities = [];

  @override
  Future<void> vibrateWithIntensity(double intensity) async =>
      intensities.add(intensity);

  @override
  void cancel() {}
}

/// Crea un controlador con [totalSeconds] y devuelve los servicios falsos.
TimerController _controller(
  int totalSeconds,
  FakeAudioService audio,
  FakeVibrationService vibration,
) {
  final controller = TimerController(
    config: TimerConfig(minutes: 0, seconds: totalSeconds),
    audioService: audio,
    vibrationService: vibration,
  );
  // Descarta los efectos del arranque (stop inicial, sin doble bip).
  audio.calls.clear();
  vibration.intensities.clear();
  return controller;
}

void main() {
  testWidgets('bip simple al llegar a 1:00 (no doble)', (tester) async {
    final audio = FakeAudioService();
    final vibration = FakeVibrationService();
    final controller = _controller(61, audio, vibration);

    await tester.pump(const Duration(seconds: 1)); // 61 -> 60

    expect(controller.remainingSeconds, 60);
    expect(audio.calls, contains('beep:1.0'));
    expect(audio.calls, isNot(contains('double')));
    controller.dispose();
  });

  testWidgets('bip simple al llegar a 0:30 y vibración fuerte desde el 30',
      (tester) async {
    final audio = FakeAudioService();
    final vibration = FakeVibrationService();
    final controller = _controller(31, audio, vibration);

    await tester.pump(const Duration(seconds: 1)); // 31 -> 30

    expect(controller.remainingSeconds, 30);
    expect(audio.calls, contains('beep:1.0'));
    expect(audio.calls, isNot(contains('double')));
    expect(vibration.intensities, [1.0]);
    controller.dispose();
  });

  testWidgets('no vibra ni suena antes del segundo 30', (tester) async {
    final audio = FakeAudioService();
    final vibration = FakeVibrationService();
    final controller = _controller(32, audio, vibration);

    await tester.pump(const Duration(seconds: 1)); // 32 -> 31

    expect(controller.remainingSeconds, 31);
    expect(vibration.intensities, isEmpty);
    expect(audio.calls, isEmpty);
    controller.dispose();
  });

  testWidgets('bip desde el segundo 20 (no antes)', (tester) async {
    final audio = FakeAudioService();
    final vibration = FakeVibrationService();

    final at21 = _controller(22, audio, vibration);
    await tester.pump(const Duration(seconds: 1)); // 22 -> 21
    expect(audio.calls.where((c) => c.startsWith('beep')), isEmpty);
    at21.dispose();

    final at20 = _controller(21, audio, vibration);
    await tester.pump(const Duration(seconds: 1)); // 21 -> 20
    expect(at20.remainingSeconds, 20);
    expect(audio.calls, contains('beep:1.0'));
    at20.dispose();
  });

  testWidgets('explosión al terminarse el tiempo', (tester) async {
    final audio = FakeAudioService();
    final vibration = FakeVibrationService();
    final controller = _controller(1, audio, vibration);

    await tester.pump(const Duration(seconds: 1)); // 1 -> 0

    expect(controller.remainingSeconds, 0);
    expect(audio.calls.last, 'explosion');
    expect(audio.calls, isNot(contains('triple')));
    controller.dispose();
  });

  testWidgets('isFinished es true al llegar a 0 y resetTimer lo apaga',
      (tester) async {
    final audio = FakeAudioService();
    final vibration = FakeVibrationService();
    final controller = _controller(1, audio, vibration);
    expect(controller.isFinished, isFalse);

    await tester.pump(const Duration(seconds: 1)); // 1 -> 0
    expect(controller.isFinished, isTrue);

    controller.resetTimer();
    expect(controller.isFinished, isFalse);
    controller.dispose();
  });

  testWidgets('reiniciar detiene sonidos y suena doble bip', (tester) async {
    final audio = FakeAudioService();
    final vibration = FakeVibrationService();
    final controller = _controller(10, audio, vibration);
    expect(audio.calls, isEmpty, reason: 'el arranque no suena');

    controller.resetTimer();

    expect(audio.calls, ['stop', 'double']);
    expect(controller.remainingSeconds, 10);
    controller.dispose();
  });
}
