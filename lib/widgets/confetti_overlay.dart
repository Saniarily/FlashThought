import 'dart:math';
import 'package:flutter/material.dart';

/// A lightweight confetti celebration effect.
/// Call `ConfettiOverlay.show(context)` to trigger from anywhere.
class ConfettiOverlay {
  static void show(BuildContext context) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ConfettiAnimation(onDone: () => entry.remove()),
    );
    overlay.insert(entry);
  }
}

class _ConfettiAnimation extends StatefulWidget {
  final VoidCallback onDone;
  const _ConfettiAnimation({required this.onDone});

  @override
  State<_ConfettiAnimation> createState() => _ConfettiAnimationState();
}

class _ConfettiAnimationState extends State<_ConfettiAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late List<_Particle> _particles;
  final _rand = Random();

  static const _colors = [
    Color(0xFF7C9A82), // sage
    Color(0xFFC8956C), // amber
    Color(0xFF8FAABE), // blue
    Color(0xFFB08EAD), // purple
    Color(0xFFA3C9A8), // green
    Color(0xFFE8B4B8), // pink
    Color(0xFFFFD700), // gold
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      });

    _particles = List.generate(40, (_) {
      return _Particle(
        x: _rand.nextDouble(),
        y: -0.1 - _rand.nextDouble() * 0.3,
        vx: (_rand.nextDouble() - 0.5) * 0.4,
        vy: 0.3 + _rand.nextDouble() * 0.5,
        rotation: _rand.nextDouble() * 2 * pi,
        rotationSpeed: (_rand.nextDouble() - 0.5) * 6,
        size: 6 + _rand.nextDouble() * 6,
        color: _colors[_rand.nextInt(_colors.length)],
        shape: _rand.nextInt(3), // 0=circle, 1=rect, 2=star
      );
    });

    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _ctrl.value,
            ),
          );
        },
      ),
    );
  }
}

class _Particle {
  double x, y, vx, vy, rotation, rotationSpeed, size;
  Color color;
  int shape;

  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rotation,
    required this.rotationSpeed,
    required this.size,
    required this.color,
    required this.shape,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = (1.0 - progress).clamp(0.0, 1.0);

    for (final p in particles) {
      final x = (p.x + p.vx * progress) * size.width;
      final y = (p.y + p.vy * progress + 0.3 * progress * progress) *
          size.height;
      final rot = p.rotation + p.rotationSpeed * progress;

      if (y > size.height || y < -20) continue;

      final paint = Paint()
        ..color = p.color.withValues(alpha: opacity * 0.85)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot);

      switch (p.shape) {
        case 0: // circle
          canvas.drawCircle(Offset.zero, p.size / 2, paint);
          break;
        case 1: // rectangle
          canvas.drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: p.size, height: p.size * 0.6),
            paint,
          );
          break;
        default: // star/diamond
          final path = Path()
            ..moveTo(0, -p.size / 2)
            ..lineTo(p.size / 3, 0)
            ..lineTo(0, p.size / 2)
            ..lineTo(-p.size / 3, 0)
            ..close();
          canvas.drawPath(path, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.progress != progress;
}
