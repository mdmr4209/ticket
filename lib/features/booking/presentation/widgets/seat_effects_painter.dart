import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/features/booking/presentation/providers/seat_render_store.dart';

/// Layer 3 animated overlay painter for transient effects:
/// - Volumetric sightline beams from selected/focused seats to the stage
/// - Expanding live-buyer ripples & selection pop halos
/// - Conflict recovery pulsing beacon & curved dashed connector arc
///
/// Only ticks when animations are active, keeping idle CPU/GPU cost at 0%.
class SeatEffectsPainter extends CustomPainter {
  SeatEffectsPainter({
    required this.store,
    required this.clock,
  }) : super(repaint: Listenable.merge([store.effectsNotifier, clock]));

  final SeatRenderStore store;
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final venue = store.venue;
    if (venue == null) return;
    final seats = store.seats;

    // 1. Volumetric Stage Sightline Beams (Signature Moment visual anchor)
    if (store.showSightlineBeams) {
      final stageLeft = Offset(venue.stage.x + 28, venue.stage.frontY);
      final stageRight =
          Offset(venue.stage.x + venue.stage.width - 28, venue.stage.frontY);
      final focusIdx = store.sightlineFocusIndex;

      if (focusIdx != null && focusIdx >= 0 && focusIdx < seats.length) {
        final s = seats[focusIdx];
        _drawSightlineCone(
          canvas,
          origin: Offset(s.x, s.y),
          stageLeft: stageLeft,
          stageRight: stageRight,
          color: AppColors.accent,
          strength: 0.22,
        );
      } else if (store.selectedIndices.isNotEmpty) {
        // Draw gentle unified beam from the centroid of the user's selected seats
        var sumX = 0.0;
        var sumY = 0.0;
        for (final idx in store.selectedIndices) {
          sumX += seats[idx].x;
          sumY += seats[idx].y;
        }
        final count = store.selectedIndices.length;
        _drawSightlineCone(
          canvas,
          origin: Offset(sumX / count, sumY / count),
          stageLeft: stageLeft,
          stageRight: stageRight,
          color: AppColors.selected,
          strength: 0.13,
        );
      }
    }

    // 2. Transient ripples (live sales, selection pop, conflict flash)
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final pulses = store.pulses;
    for (var i = 0; i < pulses.length; i++) {
      final p = pulses[i];
      final elapsed = nowMs - p.createdAtMs;
      if (elapsed < 0 || elapsed >= p.durationMs) continue;
      final t = (elapsed / p.durationMs).clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(t);
      final alpha = (1.0 - eased);

      final (Color color, double maxRadius, double strokeWidth) = switch (p.kind) {
        SeatPulseKind.liveSold => (AppColors.livePulse, 15.0, 1.6),
        SeatPulseKind.selected => (AppColors.selected, 14.0, 1.8),
        SeatPulseKind.deselected => (AppColors.textSecondary, 10.0, 1.2),
        SeatPulseKind.conflict => (AppColors.conflict, 26.0, 2.4),
      };

      canvas.drawCircle(
        Offset(p.x, p.y),
        4.0 + eased * maxRadius,
        Paint()
          ..color = color.withValues(alpha: alpha * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
    }

    // 3. Active conflict recovery beacon & curved connector arc
    final lostIdx = store.conflictLostIndex;
    final replIdx = store.conflictReplacementIndex;
    final phase = (clock.value * 2 * math.pi);
    final breathe = 0.5 + 0.5 * math.sin(phase);

    if (lostIdx != null && lostIdx < seats.length) {
      final lost = seats[lostIdx];
      final lostPos = Offset(lost.x, lost.y);

      canvas.drawCircle(
        lostPos,
        8.5 + breathe * 6.0,
        Paint()
          ..color = AppColors.conflict.withValues(alpha: 0.25 + (1 - breathe) * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      if (replIdx != null && replIdx < seats.length) {
        final repl = seats[replIdx];
        final replPos = Offset(repl.x, repl.y);

        // Animated glowing replacement beacon
        canvas.drawCircle(
          replPos,
          5.0 + breathe * 6.5,
          Paint()
            ..color = AppColors.selected.withValues(alpha: 0.30 + (1 - breathe) * 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        canvas.drawCircle(
          replPos,
          4.4,
          Paint()
            ..color = AppColors.selected.withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );

        // Curved dashed connector from lost seat to smart replacement
        _drawDashedArc(canvas, lostPos, replPos);
      }
    }
  }

  void _drawSightlineCone(
    Canvas canvas, {
    required Offset origin,
    required Offset stageLeft,
    required Offset stageRight,
    required Color color,
    required double strength,
  }) {
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(stageLeft.dx, stageLeft.dy)
      ..lineTo(stageRight.dx, stageRight.dy)
      ..close();

    final rect = Rect.fromPoints(
      Offset(math.min(origin.dx, stageLeft.dx), stageLeft.dy),
      Offset(math.max(origin.dx, stageRight.dx), origin.dy),
    );

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            color.withValues(alpha: strength),
            color.withValues(alpha: strength * 0.35),
            color.withValues(alpha: 0.02),
          ],
        ).createShader(rect),
    );

    final edgePaint = Paint()
      ..color = color.withValues(alpha: strength * 1.45)
      ..strokeWidth = 1.0;
    canvas.drawLine(origin, stageLeft, edgePaint);
    canvas.drawLine(origin, stageRight, edgePaint);
  }

  void _drawDashedArc(Canvas canvas, Offset from, Offset to) {
    final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
    final dist = (to - from).distance;
    final lift = math.min(48.0, math.max(14.0, dist * 0.32));
    final control = Offset(mid.dx, mid.dy - lift);

    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);

    final paint = Paint()
      ..color = AppColors.selected.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      const dash = 5.0;
      const gap = 4.0;
      while (d < metric.length) {
        final next = math.min(d + dash, metric.length);
        canvas.drawPath(metric.extractPath(d, next), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant SeatEffectsPainter oldDelegate) => false;
}
