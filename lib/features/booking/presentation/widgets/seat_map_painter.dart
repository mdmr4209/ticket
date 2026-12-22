import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/features/booking/presentation/providers/seat_render_store.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

/// High-performance Layer 2 painter rendering all 2,880 seats on a single Canvas.
///
/// Key optimizations:
/// - Driven directly by [SeatRenderStore.repaintNotifier] so live demand ticks
///   never rebuild the widget tree.
/// - Viewport culling via `canvas.getLocalClipBounds()` skips off-screen seats.
/// - Zero per-seat `Paint` allocations (all paints pre-allocated per tier/state).
/// - Static pre-laid-out `TextPainter` cache for seat numbers 1..40 when zoomed
///   into LOD band >= 2 (zero `TextPainter.layout()` inside `paint`).
class SeatMapPainter extends CustomPainter {
  SeatMapPainter({
    required this.store,
    required this.lodBand,
  }) : super(repaint: store.repaintNotifier);

  final SeatRenderStore store;
  final int lodBand;

  // Pre-allocated paints (zero GC churn per frame)
  static final Map<SeatTier, Paint> _tierPaints = {
    for (final tier in SeatTier.values)
      tier: Paint()
        ..color = AppColors.forTier(tier)
        ..isAntiAlias = true,
  };

  static final Map<SeatTier, Paint> _dimmedTierPaints = {
    for (final tier in SeatTier.values)
      tier: Paint()
        ..color = AppColors.forTier(tier).withValues(alpha: 0.16)
        ..isAntiAlias = true,
  };

  static final Paint _soldPaint = Paint()
    ..color = AppColors.seatSold
    ..isAntiAlias = true;

  static final Paint _blockedPaint = Paint()
    ..color = AppColors.seatBlocked
    ..isAntiAlias = true;

  static final Paint _blockedCrossPaint = Paint()
    ..color = AppColors.seatBlockedMark
    ..strokeWidth = 0.9
    ..isAntiAlias = true;

  static final Paint _selectedFillPaint = Paint()
    ..color = AppColors.selected
    ..isAntiAlias = true;

  static final Paint _selectedRingPaint = Paint()
    ..color = AppColors.selectedStroke
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.35
    ..isAntiAlias = true;

  static final Paint _selectedHaloPaint = Paint()
    ..color = AppColors.selected.withValues(alpha: 0.28)
    ..isAntiAlias = true;

  static final Paint _conflictLostPaint = Paint()
    ..color = AppColors.conflict
    ..isAntiAlias = true;

  static final Paint _accessibleDotPaint = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..isAntiAlias = true;

  static final Paint _accessibleRingPaint = Paint()
    ..color = const Color(0xFF7DD3FC)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.95
    ..isAntiAlias = true;

  // Pre-laid-out seat number labels 1..40 (allocated once for the whole app)
  static final List<TextPainter> _darkNumLabels = List<TextPainter>.generate(
    41,
    (n) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$n',
          style: const TextStyle(
            color: Color(0xFF0A0E17),
            fontSize: 3.4,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      return tp;
    },
    growable: false,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final seats = store.seats;
    if (seats.isEmpty) return;

    final statuses = store.statuses;
    final selected = store.selectedIndices;
    final tierFilter = store.tierFilter;
    final accessibleOnly = store.accessibleOnly;
    final conflictLost = store.conflictLostIndex;

    // Exact visible bounds in 1200x760 venue coordinates for fast culling
    final clip = canvas.getLocalClipBounds().inflate(14.0);
    final minX = clip.left;
    final maxX = clip.right;
    final minY = clip.top;
    final maxY = clip.bottom;

    final showDetails = lodBand >= 1;
    final showNumbers = lodBand >= 2;
    const double seatRadius = 3.55;

    for (var i = 0; i < seats.length; i++) {
      final seat = seats[i];
      final x = seat.x;
      final y = seat.y;

      // Viewport culling: 4 cheap float comparisons skip off-screen seats
      if (x < minX || x > maxX || y < minY || y > maxY) continue;

      final isSelected = selected.contains(i);
      final status = statuses[i];

      if (isSelected) {
        final center = Offset(x, y);
        canvas.drawCircle(center, seatRadius + 2.1, _selectedHaloPaint);
        canvas.drawCircle(center, seatRadius + 0.35, _selectedFillPaint);
        canvas.drawCircle(center, seatRadius + 0.35, _selectedRingPaint);
        if (showNumbers && seat.number >= 1 && seat.number < _darkNumLabels.length) {
          final tp = _darkNumLabels[seat.number];
          tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
        }
        continue;
      }

      if (i == conflictLost) {
        canvas.drawCircle(Offset(x, y), seatRadius + 0.2, _conflictLostPaint);
        continue;
      }

      if (status == SeatStatus.sold) {
        canvas.drawCircle(Offset(x, y), seatRadius - 0.5, _soldPaint);
        continue;
      }

      if (status == SeatStatus.blocked) {
        final c = Offset(x, y);
        canvas.drawCircle(c, seatRadius - 0.5, _blockedPaint);
        if (showDetails) {
          const d = 1.6;
          canvas.drawLine(Offset(x - d, y - d), Offset(x + d, y + d), _blockedCrossPaint);
          canvas.drawLine(Offset(x + d, y - d), Offset(x - d, y + d), _blockedCrossPaint);
        }
        continue;
      }

      // Available seat
      final matchesFilter = (tierFilter == null || seat.tier == tierFilter) &&
          (!accessibleOnly || seat.accessible);
      final paint = matchesFilter
          ? _tierPaints[seat.tier]!
          : _dimmedTierPaints[seat.tier]!;

      if (showDetails) {
        // Slightly contoured theater-seat rounded rect when zoomed in
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromCenter(center: Offset(x, y), width: 7.2, height: 6.8),
            topLeft: const Radius.circular(2.8),
            topRight: const Radius.circular(2.8),
            bottomLeft: const Radius.circular(1.6),
            bottomRight: const Radius.circular(1.6),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset(x, y), seatRadius, paint);
      }

      if (seat.accessible && matchesFilter) {
        if (showDetails) {
          canvas.drawCircle(Offset(x, y), seatRadius + 0.7, _accessibleRingPaint);
        } else if (accessibleOnly) {
          canvas.drawCircle(Offset(x, y), 1.4, _accessibleDotPaint);
        }
      }

      if (showNumbers &&
          matchesFilter &&
          seat.number >= 1 &&
          seat.number < _darkNumLabels.length) {
        final tp = _darkNumLabels[seat.number];
        tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant SeatMapPainter oldDelegate) {
    return oldDelegate.store != store || oldDelegate.lodBand != lodBand;
  }
}
