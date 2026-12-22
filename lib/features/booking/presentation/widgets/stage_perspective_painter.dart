import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';

/// First-person 2.5D concert arena view painted purely from seat geometry.
/// Smoothly reacts to [distanceMeters], [angleDegrees], and [elevationDegrees]
/// so buyers can feel their vantage point before confirming seats.
class StagePerspectivePainter extends CustomPainter {
  StagePerspectivePainter({
    required this.distanceMeters,
    required this.angleDegrees,
    required this.elevationDegrees,
    required this.deckLevel,
    required this.tierColor,
    required this.spotlightPhase,
  });

  final double distanceMeters;
  final double angleDegrees;
  final double elevationDegrees;
  final int deckLevel;
  final Color tierColor;
  final double spotlightPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)));

    // Arena ceiling & atmosphere
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0A0F1D),
            Color(0xFF131B31),
            Color(0xFF0B0E17),
          ],
          stops: [0.0, 0.56, 1.0],
        ).createShader(rect),
    );

    // Normalized perspective parameters
    // Closer seats -> larger stage; farther seats -> smaller, wider arena
    final distNorm = ((distanceMeters - 6.0) / 70.0).clamp(0.0, 1.0);
    final angleNorm = (angleDegrees / 68.0).clamp(-1.0, 1.0);
    final elevNorm = (elevationDegrees / 34.0).clamp(0.0, 1.0);

    // Horizon shifts higher when sitting in elevated decks looking downward
    final horizonY = size.height * (0.58 - elevNorm * 0.16);
    // Stage center shifts horizontally opposite to seat offset (parallax)
    final stageCenterX = size.width * (0.5 - angleNorm * 0.19);
    // Stage apparent width shrinks with distance and foreshortens with side angle
    final foreshorten = math.cos(angleDegrees * math.pi / 180.0).clamp(0.45, 1.0);
    final stageWidth = size.width * (0.70 - distNorm * 0.36) * foreshorten;
    final stageHeight = size.height * (0.28 - distNorm * 0.14);

    // Ambient golden stage haze
    canvas.drawCircle(
      Offset(stageCenterX, horizonY - stageHeight * 0.3),
      stageWidth * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.stageGold.withValues(alpha: 0.34),
            tierColor.withValues(alpha: 0.10),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(stageCenterX, horizonY - stageHeight * 0.3),
            radius: stageWidth * 0.72,
          ),
        ),
    );

    // Arena roof truss arcs for architectural depth
    final trussPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.10 + i * 0.11);
      final curve = Path()
        ..moveTo(0, y + 10)
        ..quadraticBezierTo(size.width * 0.5, y - 14, size.width, y + 10);
      canvas.drawPath(curve, trussPaint);
    }

    // Sweeping volumetric spotlights from stage rig
    final rigY = horizonY - stageHeight * 0.92;
    final sweep = math.sin(spotlightPhase * 2 * math.pi) * 0.18;
    _drawSpot(
      canvas,
      size,
      origin: Offset(stageCenterX - stageWidth * 0.32, rigY),
      target: Offset(stageCenterX - stageWidth * 0.08 + sweep * 80, horizonY + 18),
      width: stageWidth * 0.24,
      color: AppColors.tierPlatinum.withValues(alpha: 0.22),
    );
    _drawSpot(
      canvas,
      size,
      origin: Offset(stageCenterX, rigY),
      target: Offset(stageCenterX - sweep * 60, horizonY + 14),
      width: stageWidth * 0.30,
      color: AppColors.stageGold.withValues(alpha: 0.25),
    );
    _drawSpot(
      canvas,
      size,
      origin: Offset(stageCenterX + stageWidth * 0.32, rigY),
      target: Offset(stageCenterX + stageWidth * 0.10 + sweep * 70, horizonY + 18),
      width: stageWidth * 0.24,
      color: AppColors.accent.withValues(alpha: 0.20),
    );

    // Trapezoidal perspective stage backdrop (tilts slightly with viewing angle)
    final tilt = angleNorm * stageHeight * 0.16;
    final backLeftTop = Offset(stageCenterX - stageWidth * 0.48, horizonY - stageHeight - tilt);
    final backRightTop = Offset(stageCenterX + stageWidth * 0.48, horizonY - stageHeight + tilt);
    final backRightBot = Offset(stageCenterX + stageWidth * 0.48, horizonY + tilt * 0.5);
    final backLeftBot = Offset(stageCenterX - stageWidth * 0.48, horizonY - tilt * 0.5);

    final screenPath = Path()
      ..moveTo(backLeftTop.dx, backLeftTop.dy)
      ..lineTo(backRightTop.dx, backRightTop.dy)
      ..lineTo(backRightBot.dx, backRightBot.dy)
      ..lineTo(backLeftBot.dx, backLeftBot.dy)
      ..close();

    canvas.drawPath(
      screenPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF282040),
            AppColors.stageAmber.withValues(alpha: 0.45),
            const Color(0xFF1F1926),
          ],
        ).createShader(screenPath.getBounds()),
    );
    canvas.drawPath(
      screenPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.stageGold.withValues(alpha: 0.7),
    );

    // Stage floor deck extending forward toward viewer
    final deckDepth = stageHeight * (0.28 + elevNorm * 0.34);
    final deckPath = Path()
      ..moveTo(backLeftBot.dx, backLeftBot.dy)
      ..lineTo(backRightBot.dx, backRightBot.dy)
      ..lineTo(backRightBot.dx + stageWidth * 0.10, backRightBot.dy + deckDepth)
      ..lineTo(backLeftBot.dx - stageWidth * 0.10, backLeftBot.dy + deckDepth)
      ..close();

    canvas.drawPath(
      deckPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF3A2D1E),
            Color(0xFF1A1622),
          ],
        ).createShader(deckPath.getBounds()),
    );

    // Stage lip neon trim
    canvas.drawLine(
      Offset(backLeftBot.dx - stageWidth * 0.09, backLeftBot.dy + deckDepth),
      Offset(backRightBot.dx + stageWidth * 0.09, backRightBot.dy + deckDepth),
      Paint()
        ..color = AppColors.stageGold
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // Subtle performer silhouettes on stage
    final performerScale = (1.0 - distNorm * 0.55).clamp(0.45, 1.0);
    final perfPaint = Paint()..color = const Color(0xFF0A0D16);
    for (final offsetFrac in const [-0.18, 0.0, 0.17]) {
      final px = stageCenterX + stageWidth * offsetFrac;
      final py = horizonY + deckDepth * 0.35;
      final h = 11.0 * performerScale;
      canvas.drawCircle(Offset(px, py - h), 2.2 * performerScale, perfPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(px, py - h * 0.42),
            width: 4.5 * performerScale,
            height: h * 0.8,
          ),
          const Radius.circular(2),
        ),
        perfPaint,
      );
    }

    // Crowd / seating bowl depth rows in front of the viewer
    final crowdRows = (2 + (distNorm * 5).round()).clamp(2, 7);
    final floorStartY = horizonY + deckDepth + 4;
    final floorSpan = math.max(12.0, size.height - floorStartY);

    for (var r = 0; r < crowdRows; r++) {
      final rowFrac = (r + 1) / (crowdRows + 0.3);
      final y = floorStartY + rowFrac * floorSpan;
      final alpha = 0.28 + rowFrac * 0.58;
      final headR = 2.2 + rowFrac * 3.6;
      final rowColor = Color.lerp(
        const Color(0xFF1A2034),
        const Color(0xFF070910),
        rowFrac,
      )!
          .withValues(alpha: alpha);
      final paint = Paint()..color = rowColor;

      final step = headR * 2.35;
      for (var x = -step; x < size.width + step; x += step) {
        final jitter = math.sin(r * 13.7 + x * 0.17) * 2.2;
        canvas.drawCircle(Offset(x, y + jitter), headR, paint);
      }
    }

    // Balcony railing line for Upper Deck / Lower Bowl front vantage
    if (deckLevel >= 1) {
      final railY = size.height - 10.0;
      canvas.drawLine(
        Offset(0, railY),
        Offset(size.width, railY),
        Paint()
          ..color = tierColor.withValues(alpha: 0.35)
          ..strokeWidth = 2.0,
      );
    }

    // Subtle viewing angle crosshair indicator at top
    final indicatorX = (size.width * 0.5 - angleNorm * size.width * 0.32)
        .clamp(16.0, size.width - 16.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(indicatorX, 10), width: 22, height: 3),
        const Radius.circular(2),
      ),
      Paint()..color = tierColor.withValues(alpha: 0.8),
    );

    canvas.restore();
  }

  void _drawSpot(
    Canvas canvas,
    Size size, {
    required Offset origin,
    required Offset target,
    required double width,
    required Color color,
  }) {
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(target.dx - width * 0.5, target.dy)
      ..lineTo(target.dx + width * 0.5, target.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color.withValues(alpha: 0.0)],
        ).createShader(path.getBounds()),
    );
  }

  @override
  bool shouldRepaint(covariant StagePerspectivePainter oldDelegate) {
    return oldDelegate.distanceMeters != distanceMeters ||
        oldDelegate.angleDegrees != angleDegrees ||
        oldDelegate.elevationDegrees != elevationDegrees ||
        oldDelegate.deckLevel != deckLevel ||
        oldDelegate.tierColor != tierColor ||
        oldDelegate.spotlightPhase != spotlightPhase;
  }
}
