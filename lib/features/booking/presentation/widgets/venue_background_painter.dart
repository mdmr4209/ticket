import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

/// Static Layer 1 of the seat map: renders the illuminated stage, acoustic rings,
/// section deck pads, and section titles. Wrapped in its own `RepaintBoundary`
/// so live seat status ticks never repaint the venue architecture.
class VenueBackgroundPainter extends CustomPainter {
  VenueBackgroundPainter({
    required this.venue,
    required this.lodBand,
  });

  final Venue? venue;
  final int lodBand;

  @override
  void paint(Canvas canvas, Size size) {
    final stage = venue?.stage ??
        const StageBounds(x: 400, y: 20, width: 400, height: 70);

    // Subtle radial arena glow behind the stage
    final stageGlow = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.55,
        colors: [
          AppColors.stageGold.withValues(alpha: 0.14),
          AppColors.tierPlatinum.withValues(alpha: 0.04),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(stage.centerX, stage.frontY + 40),
          width: 900,
          height: 520,
        ),
      );
    canvas.drawRect(Offset.zero & size, stageGlow);

    // Subtle concentric arena depth arcs
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = AppColors.border.withValues(alpha: 0.35);
    final stageOrigin = Offset(stage.centerX, stage.frontY);
    for (final radius in const [210.0, 410.0, 620.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: stageOrigin, radius: radius),
        0.15,
        math.pi - 0.30,
        false,
        arcPaint,
      );
    }

    // Illuminated concert stage deck
    final stageRect = RRect.fromRectAndCorners(
      stage.rect,
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
      bottomLeft: const Radius.circular(28),
      bottomRight: const Radius.circular(28),
    );
    canvas.drawRRect(
      stageRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF2B2214),
            Color(0xFF1D1A18),
          ],
        ).createShader(stage.rect),
    );
    canvas.drawRRect(
      stageRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..shader = const LinearGradient(
          colors: [
            Color(0x66F5B742),
            AppColors.stageGold,
            Color(0xFFFFE7A6),
            AppColors.stageGold,
            Color(0x66F5B742),
          ],
        ).createShader(stage.rect),
    );

    // Stage front light strip
    canvas.drawLine(
      Offset(stage.x + 32, stage.frontY - 2),
      Offset(stage.x + stage.width - 32, stage.frontY - 2),
      Paint()
        ..color = AppColors.stageGold.withValues(alpha: 0.85)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Stage speaker wings
    final wingPaint = Paint()..color = const Color(0xFF1A2033);
    final wingStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.border;
    final leftWing = RRect.fromRectAndRadius(
      Rect.fromLTWH(stage.x - 42, stage.y + 12, 30, 46),
      const Radius.circular(6),
    );
    final rightWing = RRect.fromRectAndRadius(
      Rect.fromLTWH(stage.x + stage.width + 12, stage.y + 12, 30, 46),
      const Radius.circular(6),
    );
    canvas.drawRRect(leftWing, wingPaint);
    canvas.drawRRect(leftWing, wingStroke);
    canvas.drawRRect(rightWing, wingPaint);
    canvas.drawRRect(rightWing, wingStroke);

    // "MAIN STAGE" label
    _drawCenteredText(
      canvas,
      text: 'MAIN STAGE',
      center: Offset(stage.centerX, stage.y + stage.height * 0.48),
      style: const TextStyle(
        color: AppColors.stageGold,
        fontSize: 16,
        fontWeight: FontWeight.w800,
        letterSpacing: 4.5,
      ),
    );

    // Section deck plates + headers
    final sections = venue?.sections;
    if (sections == null || sections.isEmpty) {
      // Instant silhouette placeholder during the ~10ms isolate parse (no spinner!)
      _paintInstantSilhouette(canvas);
      return;
    }

    final deckFill = Paint()..color = const Color(0xFF101522);
    final deckBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final section in sections) {
      final padded = section.bounds.inflate(6);
      final rrect = RRect.fromRectAndRadius(padded, const Radius.circular(14));
      final tierColor = AppColors.forTier(section.primaryTier);

      canvas.drawRRect(rrect, deckFill);
      deckBorder.color = tierColor.withValues(alpha: 0.24);
      canvas.drawRRect(rrect, deckBorder);

      // Section label badge above top edge
      _drawCenteredText(
        canvas,
        text: section.id,
        center: Offset(padded.center.dx, padded.top - 10),
        style: TextStyle(
          color: tierColor.withValues(alpha: lodBand >= 1 ? 0.92 : 0.78),
          fontSize: lodBand >= 1 ? 10.5 : 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
        ),
      );
    }

    // Soundboard / FOH booth subtly placed between FLOOR-C and LOWER-C
    final fohRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(562, 256, 76, 16),
      const Radius.circular(5),
    );
    canvas.drawRRect(fohRect, Paint()..color = const Color(0xFF192033));
    canvas.drawRRect(
      fohRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = AppColors.border,
    );
    _drawCenteredText(
      canvas,
      text: 'SOUND MIX',
      center: fohRect.outerRect.center,
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 7.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }

  void _paintInstantSilhouette(Canvas canvas) {
    final fill = Paint()..color = const Color(0xFF111727);
    const rects = [
      Rect.fromLTRB(320, 120, 490, 250),
      Rect.fromLTRB(510, 120, 680, 250),
      Rect.fromLTRB(700, 120, 870, 250),
      Rect.fromLTRB(90, 130, 280, 308),
      Rect.fromLTRB(910, 130, 1100, 308),
      Rect.fromLTRB(440, 280, 750, 482),
      Rect.fromLTRB(50, 330, 300, 532),
      Rect.fromLTRB(890, 330, 1140, 532),
      Rect.fromLTRB(410, 510, 780, 736),
    ];
    for (final r in rects) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)), fill);
    }
  }

  void _drawCenteredText(
    Canvas canvas, {
    required String text,
    required Offset center,
    required TextStyle style,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant VenueBackgroundPainter oldDelegate) {
    return oldDelegate.venue != venue || oldDelegate.lodBand != lodBand;
  }
}
