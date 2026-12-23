import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';
import 'package:stageseat/domain/entities/venue.dart';

/// Static Layer 1 of the seat map: renders the clean flat architectural stage,
/// subtle acoustic guides, section deck pads, and section labels (zero gradients).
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

    // Subtle concentric arena depth arcs
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = AppColors.border.withValues(alpha: 0.45);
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

    // Flat solid concert stage deck
    final stageRect = RRect.fromRectAndCorners(
      stage.rect,
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
      bottomLeft: const Radius.circular(24),
      bottomRight: const Radius.circular(24),
    );
    canvas.drawRRect(stageRect, Paint()..color = AppColors.textPrimary);

    // Flat speaker wings
    final wingPaint = Paint()..color = AppColors.surfaceHighlight;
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
      center: Offset(stage.centerX, stage.y + stage.height * 0.5),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w800,
        letterSpacing: 4.0,
      ),
    );

    final sections = venue?.sections;
    if (sections == null || sections.isEmpty) {
      _paintInstantSilhouette(canvas);
      return;
    }

    final deckFill = Paint()..color = AppColors.surface;
    final deckBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.borderSubtle;

    for (final section in sections) {
      final padded = section.bounds.inflate(6);
      final rrect = RRect.fromRectAndRadius(padded, const Radius.circular(12));
      final tierColor = AppColors.forTier(section.primaryTier);

      canvas.drawRRect(rrect, deckFill);
      canvas.drawRRect(rrect, deckBorder);

      _drawCenteredText(
        canvas,
        text: section.id,
        center: Offset(padded.center.dx, padded.top - 10),
        style: TextStyle(
          color: tierColor,
          fontSize: lodBand >= 1 ? 10.5 : 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      );
    }

    // Sound mix booth between FLOOR-C and LOWER-C
    final fohRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(562, 256, 76, 16),
      const Radius.circular(5),
    );
    canvas.drawRRect(fohRect, Paint()..color = AppColors.surfaceElevated);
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
        letterSpacing: 1.0,
      ),
    );
  }

  void _paintInstantSilhouette(Canvas canvas) {
    final fill = Paint()..color = AppColors.surface;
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
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), fill);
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
