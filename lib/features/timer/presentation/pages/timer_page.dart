import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kronos/core/widgets/NeuButtonCard.dart';
import 'package:kronos/features/timer/domain/entities/timer_config.dart';
import 'package:kronos/features/timer/presentation/controller/timer_controller.dart';
import 'package:kronos/features/timer/presentation/widgets/bomb_explosion.dart';

import '../../../../core/theme/silk_theme.dart';

class TimerPage extends StatefulWidget {
  final double minutos;
  final double segundos;

  const TimerPage({super.key, required this.minutos, required this.segundos});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  late TimerController _controller;
  final GlobalKey<BombExplosionState> _bombKey = GlobalKey();

  /// Evita disparar la animación más de una vez por cuenta.
  bool _bombPlayed = false;

  @override
  void initState() {
    super.initState();
    _controller = TimerController(
        config: TimerConfig(
      minutes: widget.minutos.toInt(),
      seconds: widget.segundos.toInt(),
    ));
    _controller.addListener(_onTimerChanged);
  }

  /// Dispara la animación una sola vez al llegar a 0 y la reinicia al resetear.
  void _onTimerChanged() {
    if (_controller.isFinished && !_bombPlayed) {
      _bombPlayed = true;
      _bombKey.currentState?.play();
    } else if (!_controller.isFinished && _bombPlayed) {
      _bombPlayed = false;
      _bombKey.currentState?.reset();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTimerChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Timer'),
        centerTitle: true,
        elevation: context.silk.raised[0].blurRadius,
        backgroundColor: context.silk.background,
        titleTextStyle: Theme.of(context).textTheme.headlineMedium?.copyWith(
          color: context.silk.primary,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: context.silk.primary),
      ),
      body: Stack(
        children: [
          // La tarjeta ocupa todo el espacio disponible del body.
          Positioned.fill(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, child) {
                int displayMinutes = _controller.remainingSeconds ~/ 60;
                int displaySeconds = _controller.remainingSeconds % 60;
                Color statusColor =
                    _getColorForTime(displayMinutes, displaySeconds);

                return NeuButtonCard(
                  width: double.infinity,
                  height: double.infinity,
                  onTap: () => _controller.resetTimer(),
                  child: LayoutBuilder(builder: (context, constraints) {
                    // Tamaño proporcional al espacio disponible; si aún no
                    // cabe, FittedBox lo reduce.
                    final double fontSize = math.min(
                        constraints.maxWidth * 0.26,
                        constraints.maxHeight * 0.6);
                    final TextStyle? style = Theme.of(context)
                        .textTheme
                        .headlineLarge
                        ?.copyWith(
                          fontSize: fontSize,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        );
                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(displayMinutes.toString().padLeft(2, '0'),
                              style: style),
                          SizedBox(width: fontSize * 0.2),
                          Text(':', style: style),
                          SizedBox(width: fontSize * 0.2),
                          Text(displaySeconds.toString().padLeft(2, '0'),
                              style: style),
                        ],
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          // Bomba/explosión sobre el centro de la pantalla.
          Positioned.fill(child: BombExplosion(key: _bombKey)),
        ],
      ),
    );
  }

  Color _getColorForTime(int displayMinutes, int displaySeconds) {
    if (displayMinutes == 0 && displaySeconds <= 10) {
      return context.silk.onError;
    } else if (displayMinutes == 0 && displaySeconds <= 30) {
      return context.silk.onWarning;
    } else {
      return context.silk.onSurface;
    }
  }
}
