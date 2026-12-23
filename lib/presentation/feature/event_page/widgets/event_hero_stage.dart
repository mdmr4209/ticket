import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';

/// Clean, flat, zero-gradient minimalist stage visual with subtle animated
/// acoustic arcs and minimal equalizer bars.
class EventHeroStage extends StatefulWidget {
  const EventHeroStage({super.key, this.height = 240});

  final double height;

  @override
  State<EventHeroStage> createState() => _EventHeroStageState();
}

class _EventHeroStageState extends State<EventHeroStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: _EventHeroPainter(animation: _controller),
        ),
      ),
    );
  }
}

class _EventHeroPainter extends CustomPainter {
  _EventHeroPainter({required this.animation}) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 2 * math.pi;
    final rect = Offset.zero & size;

    // Flat minimal surface backdrop (zero gradients)
    canvas.drawRect(rect, Paint()..color = AppColors.surfaceElevated);

    final stageCenter = Offset(size.width * 0.5, size.height * 0.72);

    // Subtle flat concentric acoustic rings
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 1; i <= 4; i++) {
      final phase = (animation.value * 2 + i * 0.25) % 1.0;
      final radius = 34.0 + phase * size.width * 0.42;
      final alpha = (1.0 - phase) * 0.22;
      arcPaint.color = AppColors.accent.withValues(alpha: alpha);
      canvas.drawArc(
        Rect.fromCircle(center: stageCenter, radius: radius),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
    }

    // Minimalist flat equalizer bars above stage line
    final barPaint = Paint()..strokeCap = StrokeCap.round;
    const barCount = 24;
    final startX = size.width * 0.24;
    final span = size.width * 0.52;
    for (var i = 0; i < barCount; i++) {
      final norm = i / (barCount - 1);
      final x = startX + norm * span;
      final envelope = math.sin(norm * math.pi);
      final wave = 0.35 + 0.65 * math.sin(t * 2 + i * 0.65).abs();
      final barH = 5 + 18 * envelope * wave;
      barPaint
        ..color = AppColors.accent.withValues(alpha: 0.16 + 0.22 * envelope)
        ..strokeWidth = 2.4;
      canvas.drawLine(
        Offset(x, size.height * 0.71),
        Offset(x, size.height * 0.71 - barH),
        barPaint,
      );
    }

    // Clean flat solid stage bar
    final deckRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.73),
        width: size.width * 0.46,
        height: 6,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(deckRect, Paint()..color = AppColors.textPrimary);

    // Bottom hairline divider
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()
        ..color = AppColors.borderSubtle
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _EventHeroPainter oldDelegate) => false;
}
