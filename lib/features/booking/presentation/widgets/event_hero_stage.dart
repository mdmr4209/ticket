import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';

/// Atmospheric 60fps concert-stage visual painted purely on Canvas with
/// sweeping spotlights and subtle soundwave horizon — renders at frame 0 with
/// zero network or image-decoding latency.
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

    // Deep arena night gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF141B31),
          Color(0xFF0E1324),
          AppColors.background,
        ],
        stops: [0.0, 0.62, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final stageCenter = Offset(size.width * 0.5, size.height * 0.82);

    // Warm golden stage halo
    final haloPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.65,
        colors: [
          AppColors.stageGold.withValues(alpha: 0.34),
          AppColors.stageAmber.withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCenter(
          center: stageCenter,
          width: size.width * 1.1,
          height: size.height * 0.9,
        ),
      );
    canvas.drawRect(rect, haloPaint);

    // Sweeping concert light beams
    _drawBeam(
      canvas,
      size,
      origin: Offset(size.width * 0.24, size.height * 0.86),
      angle: -math.pi * 0.36 + math.sin(t) * 0.16,
      spread: 0.15,
      color: AppColors.tierPlatinum.withValues(alpha: 0.16),
    );
    _drawBeam(
      canvas,
      size,
      origin: Offset(size.width * 0.50, size.height * 0.86),
      angle: -math.pi * 0.50 + math.cos(t * 0.8) * 0.12,
      spread: 0.19,
      color: AppColors.stageGold.withValues(alpha: 0.20),
    );
    _drawBeam(
      canvas,
      size,
      origin: Offset(size.width * 0.76, size.height * 0.86),
      angle: -math.pi * 0.64 - math.sin(t * 1.1) * 0.15,
      spread: 0.15,
      color: AppColors.accent.withValues(alpha: 0.15),
    );

    // Acoustic wave arcs radiating upward
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var i = 1; i <= 4; i++) {
      final phase = ((animation.value * 2 + i * 0.25) % 1.0);
      final radius = 36.0 + phase * size.width * 0.45;
      final alpha = (1.0 - phase) * 0.18;
      arcPaint.color = AppColors.stageGold.withValues(alpha: alpha);
      canvas.drawArc(
        Rect.fromCircle(center: stageCenter, radius: radius),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
    }

    // Illuminated stage deck bar
    final deckWidth = size.width * 0.58;
    final deckRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.84),
        width: deckWidth,
        height: 8,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      deckRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x33F5B742),
            AppColors.stageGold,
            Color(0xFFFFE4A3),
            AppColors.stageGold,
            Color(0x33F5B742),
          ],
        ).createShader(deckRect.outerRect),
    );

    // Subtle acoustic equalizer bars along horizon
    final barPaint = Paint()..strokeCap = StrokeCap.round;
    const barCount = 28;
    final startX = size.width * 0.22;
    final span = size.width * 0.56;
    for (var i = 0; i < barCount; i++) {
      final norm = i / (barCount - 1);
      final x = startX + norm * span;
      final envelope = math.sin(norm * math.pi);
      final wave = 0.4 + 0.6 * math.sin(t * 2 + i * 0.65).abs();
      final barH = (6 + 24 * envelope * wave);
      barPaint
        ..color = Color.lerp(AppColors.stageGold, AppColors.accent, norm)!
            .withValues(alpha: 0.22 + 0.22 * envelope)
        ..strokeWidth = 2.2;
      canvas.drawLine(
        Offset(x, size.height * 0.82),
        Offset(x, size.height * 0.82 - barH),
        barPaint,
      );
    }
  }

  void _drawBeam(
    Canvas canvas,
    Size size, {
    required Offset origin,
    required double angle,
    required double spread,
    required Color color,
  }) {
    final len = size.height * 1.15;
    final p1 = origin + Offset(math.cos(angle - spread) * len, math.sin(angle - spread) * len);
    final p2 = origin + Offset(math.cos(angle + spread) * len, math.sin(angle + spread) * len);
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [color, color.withValues(alpha: 0.0)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EventHeroPainter oldDelegate) => false;
}
