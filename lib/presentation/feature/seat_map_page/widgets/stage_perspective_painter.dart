import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';

/// Clean, flat, zero-gradient 2.5D concert arena sightline preview computed
/// purely from seat geometry (`distanceMeters`, `angleDegrees`, `elevationDegrees`).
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
    canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)));

    // Clean flat slate arena wall backdrop (zero gradients)
    canvas.drawRect(rect, Paint()..color = const Color(0xFF1E293B));

    final distNorm = ((distanceMeters - 6.0) / 70.0).clamp(0.0, 1.0);
    final angleNorm = (angleDegrees / 68.0).clamp(-1.0, 1.0);
    final elevNorm = (elevationDegrees / 34.0).clamp(0.0, 1.0);

    final horizonY = size.height * (0.58 - elevNorm * 0.16);
    final stageCenterX = size.width * (0.5 - angleNorm * 0.19);
    final foreshorten =
        math.cos(angleDegrees * math.pi / 180.0).clamp(0.45, 1.0);
    final stageWidth = size.width * (0.70 - distNorm * 0.36) * foreshorten;
    final stageHeight = size.height * (0.28 - distNorm * 0.14);

    // Subtle flat roof truss lines
    final trussPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.12 + i * 0.11);
      final curve = Path()
        ..moveTo(0, y + 8)
        ..quadraticBezierTo(size.width * 0.5, y - 10, size.width, y + 8);
      canvas.drawPath(curve, trussPaint);
    }

    // Minimal flat translucent spotlight cones (zero gradients)
    final rigY = horizonY - stageHeight * 0.92;
    final sweep = math.sin(spotlightPhase * 2 * math.pi) * 0.16;
    _drawFlatSpot(
      canvas,
      origin: Offset(stageCenterX - stageWidth * 0.30, rigY),
      target:
          Offset(stageCenterX - stageWidth * 0.08 + sweep * 70, horizonY + 14),
      width: stageWidth * 0.22,
      color: Colors.white.withValues(alpha: 0.06),
    );
    _drawFlatSpot(
      canvas,
      origin: Offset(stageCenterX + stageWidth * 0.30, rigY),
      target:
          Offset(stageCenterX + stageWidth * 0.08 - sweep * 70, horizonY + 14),
      width: stageWidth * 0.22,
      color: tierColor.withValues(alpha: 0.11),
    );

    // Flat perspective stage backdrop
    final tilt = angleNorm * stageHeight * 0.16;
    final backLeftTop =
        Offset(stageCenterX - stageWidth * 0.48, horizonY - stageHeight - tilt);
    final backRightTop =
        Offset(stageCenterX + stageWidth * 0.48, horizonY - stageHeight + tilt);
    final backRightBot =
        Offset(stageCenterX + stageWidth * 0.48, horizonY + tilt * 0.5);
    final backLeftBot =
        Offset(stageCenterX - stageWidth * 0.48, horizonY - tilt * 0.5);

    final screenPath = Path()
      ..moveTo(backLeftTop.dx, backLeftTop.dy)
      ..lineTo(backRightTop.dx, backRightTop.dy)
      ..lineTo(backRightBot.dx, backRightBot.dy)
      ..lineTo(backLeftBot.dx, backLeftBot.dy)
      ..close();

    canvas.drawPath(screenPath, Paint()..color = const Color(0xFF334155));
    canvas.drawPath(
      screenPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = tierColor.withValues(alpha: 0.8),
    );

    // Flat stage floor deck
    final deckDepth = stageHeight * (0.28 + elevNorm * 0.34);
    final deckPath = Path()
      ..moveTo(backLeftBot.dx, backLeftBot.dy)
      ..lineTo(backRightBot.dx, backRightBot.dy)
      ..lineTo(backRightBot.dx + stageWidth * 0.10, backRightBot.dy + deckDepth)
      ..lineTo(backLeftBot.dx - stageWidth * 0.10, backLeftBot.dy + deckDepth)
      ..close();

    canvas.drawPath(deckPath, Paint()..color = const Color(0xFF0F172A));

    // Clean stage front trim
    canvas.drawLine(
      Offset(backLeftBot.dx - stageWidth * 0.09, backLeftBot.dy + deckDepth),
      Offset(backRightBot.dx + stageWidth * 0.09, backRightBot.dy + deckDepth),
      Paint()
        ..color = tierColor
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Minimal performer silhouettes
    final performerScale = (1.0 - distNorm * 0.55).clamp(0.45, 1.0);
    final perfPaint = Paint()..color = const Color(0xFFCBD5E1);
    for (final offsetFrac in const [-0.18, 0.0, 0.17]) {
      final px = stageCenterX + stageWidth * offsetFrac;
      final py = horizonY + deckDepth * 0.35;
      final h = 10.5 * performerScale;
      canvas.drawCircle(Offset(px, py - h), 2.1 * performerScale, perfPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(px, py - h * 0.42),
            width: 4.2 * performerScale,
            height: h * 0.78,
          ),
          const Radius.circular(2),
        ),
        perfPaint,
      );
    }

    // Flat crowd seating rows
    final crowdRows = (2 + (distNorm * 5).round()).clamp(2, 7);
    final floorStartY = horizonY + deckDepth + 4;
    final floorSpan = math.max(12.0, size.height - floorStartY);

    for (var r = 0; r < crowdRows; r++) {
      final rowFrac = (r + 1) / (crowdRows + 0.3);
      final y = floorStartY + rowFrac * floorSpan;
      final headR = 2.2 + rowFrac * 3.4;
      final paint = Paint()
        ..color = const Color(0xFF0F172A)
            .withValues(alpha: 0.35 + rowFrac * 0.55);

      final step = headR * 2.4;
      for (var x = -step; x < size.width + step; x += step) {
        final jitter = math.sin(r * 13.7 + x * 0.17) * 2.0;
        canvas.drawCircle(Offset(x, y + jitter), headR, paint);
      }
    }

    if (deckLevel >= 1) {
      final railY = size.height - 10.0;
      canvas.drawLine(
        Offset(0, railY),
        Offset(size.width, railY),
        Paint()
          ..color = AppColors.border.withValues(alpha: 0.45)
          ..strokeWidth = 1.6,
      );
    }

    // Top angle indicator pill
    final indicatorX = (size.width * 0.5 - angleNorm * size.width * 0.32)
        .clamp(16.0, size.width - 16.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(indicatorX, 10), width: 22, height: 3),
        const Radius.circular(2),
      ),
      Paint()..color = tierColor,
    );

    canvas.restore();
  }

  void _drawFlatSpot(
    Canvas canvas, {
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
    canvas.drawPath(path, Paint()..color = color);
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
