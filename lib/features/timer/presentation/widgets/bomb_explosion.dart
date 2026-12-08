import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Animación de bomba: aparece, late con la mecha encendida y explota con
/// un destello que se desvanece. Se dispara con [play] y se oculta con [reset].
class BombExplosion extends StatefulWidget {
  const BombExplosion({super.key});

  @override
  State<BombExplosion> createState() => BombExplosionState();
}

class BombExplosionState extends State<BombExplosion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
  }

  /// Inicia la animación desde el principio.
  void play() => _anim.forward(from: 0);

  /// Detiene y oculta la animación.
  void reset() => _anim.reset();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          if (_anim.value == 0) return const SizedBox.shrink();
          return CustomPaint(
            painter: _BombPainter(_anim.value),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _BombPainter extends CustomPainter {
  /// Progreso total de la animación (0..1).
  final double t;

  _BombPainter(this.t);

  // Fases (fracción de t): bomba 0..0.7, explosión 0.7..1.
  static const double _bombEnd = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double base = math.min(size.width, size.height) * 0.45;

    if (t < _bombEnd) {
      _paintBomb(canvas, center, base, t / _bombEnd);
    } else {
      _paintExplosion(canvas, center, base, (t - _bombEnd) / (1 - _bombEnd));
    }
  }

  void _paintBomb(Canvas canvas, Offset center, double base, double p) {
    // Aparece con rebote y luego late cada vez más rápido.
    final double appear = Curves.elasticOut.transform(math.min(p / 0.25, 1));
    final double beatFreq = 3 + 9 * p;
    final double pulse = p < 0.25 ? 0 : math.sin(p * beatFreq * math.pi * 2);
    final double scale = appear * (1 + 0.08 * pulse + 0.25 * p);
    final double r = base * 0.45 * scale;
    final Offset c = center + Offset(0, r * 0.2);

    // Cuerpo
    final Paint body = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.4, -0.4),
        colors: [Color(0xFF555B66), Color(0xFF15171B)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, body);

    // Brillo
    canvas.drawCircle(
      c + Offset(-r * 0.35, -r * 0.35),
      r * 0.18,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );

    // Cuello
    final Rect neck = Rect.fromCenter(
      center: c + Offset(0, -r * 0.98),
      width: r * 0.5,
      height: r * 0.25,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(neck, Radius.circular(r * 0.06)),
      Paint()..color = const Color(0xFF2A2D33),
    );

    // Mecha: se acorta con el progreso.
    final Offset fuseStart = neck.topCenter;
    final Offset fuseCtrl = fuseStart + Offset(r * 0.1, -r * 0.4);
    final Offset fuseEnd = fuseStart + Offset(r * 0.45, -r * 0.55);
    final double burn = (p * 0.8).clamp(0.0, 1.0);
    final Path fuse = Path()
      ..moveTo(fuseStart.dx, fuseStart.dy)
      ..quadraticBezierTo(fuseCtrl.dx, fuseCtrl.dy, fuseEnd.dx, fuseEnd.dy);
    final Path remaining = fuse.computeMetrics().fold<Path>(Path(), (acc, m) {
      acc.addPath(m.extractPath(0, m.length * (1 - burn)), Offset.zero);
      return acc;
    });
    canvas.drawPath(
      remaining,
      Paint()
        ..color = const Color(0xFF8D6E4B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, r * 0.07)
        ..strokeCap = StrokeCap.round,
    );

    // Chispa en la punta de la mecha restante.
    final metrics = fuse.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final m = metrics.first;
      final Offset tip =
          m.getTangentForOffset(m.length * (1 - burn))?.position ?? fuseStart;
      final double flicker = 0.7 + 0.3 * math.sin(p * 60);
      canvas.drawCircle(
        tip,
        r * 0.16 * flicker,
        Paint()
          ..color = const Color(0xFFFFA726).withValues(alpha: 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.08),
      );
      canvas.drawCircle(tip, r * 0.07 * flicker,
          Paint()..color = const Color(0xFFFFEB3B));
    }
  }

  void _paintExplosion(Canvas canvas, Offset center, double base, double p) {
    final double maxR = math.max(base * 3, 1);
    final double fade = 1 - Curves.easeIn.transform(p);

    // Destello blanco inicial.
    final double flash = (1 - p * 4).clamp(0.0, 1.0);
    if (flash > 0) {
      canvas.drawRect(
        Offset.zero & Size(center.dx * 2, center.dy * 2),
        Paint()..color = Colors.white.withValues(alpha: flash * 0.9),
      );
    }

    // Bola de fuego en expansión.
    final double r = maxR * Curves.easeOutCubic.transform(p);
    final Rect rect = Rect.fromCircle(center: center, radius: math.max(r, 1));
    canvas.drawCircle(
      center,
      math.max(r, 1),
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFF59D).withValues(alpha: fade),
          const Color(0xFFFF9800).withValues(alpha: fade * 0.9),
          const Color(0xFFD32F2F).withValues(alpha: fade * 0.6),
          const Color(0xFFD32F2F).withValues(alpha: 0),
        ], stops: const [0.0, 0.35, 0.7, 1.0])
            .createShader(rect),
    );

    // Chispas radiales.
    final Paint spark = Paint()
      ..color = const Color(0xFFFFCA28).withValues(alpha: fade)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(2, base * 0.03);
    const int count = 16;
    for (int i = 0; i < count; i++) {
      final double a = i * 2 * math.pi / count;
      final Offset dir = Offset(math.cos(a), math.sin(a));
      final double d0 = r * 0.6;
      final double d1 = r * (0.8 + 0.2 * (i % 3) / 2);
      canvas.drawLine(center + dir * d0, center + dir * d1, spark);
    }
  }

  @override
  bool shouldRepaint(_BombPainter old) => old.t != t;
}
