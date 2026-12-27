import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/design_tokens.dart';

/// Soft animated ambient light orbs rendered behind layered glass surfaces.
class AmbientBackground extends StatefulWidget {
  const AmbientBackground({
    super.key,
    required this.primaryGlow,
    required this.secondaryGlow,
    required this.accentGlow,
    required this.intensity,
    required this.child,
  });

  final Color primaryGlow;
  final Color secondaryGlow;
  final Color accentGlow;
  final double intensity;
  final Widget child;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alpha = (0.14 + (widget.intensity.clamp(0.0, 1.0) * 0.28));

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.canvas),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value * math.pi * 2;
              return CustomPaint(
                painter: _AmbientOrbsPainter(
                  primary: widget.primaryGlow.withValues(alpha: alpha),
                  secondary: widget.secondaryGlow.withValues(alpha: alpha * 0.85),
                  accent: widget.accentGlow.withValues(alpha: alpha * 0.65),
                  phase: t,
                ),
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AmbientOrbsPainter extends CustomPainter {
  _AmbientOrbsPainter({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.phase,
  });

  final Color primary;
  final Color secondary;
  final Color accent;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void drawOrb(Offset center, double radius, Color color) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0.0, 1.0],
        ).createShader(rect);
      canvas.drawCircle(center, radius, paint);
    }

    drawOrb(
      Offset(w * (0.18 + 0.08 * math.sin(phase)), h * (0.14 + 0.04 * math.cos(phase))),
      w * 0.62,
      primary,
    );
    drawOrb(
      Offset(w * (0.86 + 0.06 * math.cos(phase)), h * (0.34 + 0.06 * math.sin(phase))),
      w * 0.56,
      secondary,
    );
    drawOrb(
      Offset(w * (0.48 + 0.1 * math.sin(phase * 0.7)), h * (0.88 + 0.04 * math.cos(phase))),
      w * 0.68,
      accent,
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientOrbsPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.accent != accent;
  }
}
