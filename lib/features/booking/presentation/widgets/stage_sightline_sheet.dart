import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/features/booking/presentation/widgets/stage_perspective_painter.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/stage_sightline.dart';

/// Signature Moment UI: Interactive Live Stage Sightline Preview card.
/// Morphs smoothly as the user taps or long-presses seats anywhere in the venue.
class StageSightlineCard extends StatefulWidget {
  const StageSightlineCard({
    super.key,
    required this.sightline,
    required this.priceBdt,
    required this.seatStatus,
    required this.isSelected,
    required this.onToggleSelect,
    required this.onClose,
    this.onCycleSeat,
    this.selectedCount = 0,
  });

  final StageSightline sightline;
  final int priceBdt;
  final SeatStatus seatStatus;
  final bool isSelected;
  final VoidCallback onToggleSelect;
  final VoidCallback onClose;
  final VoidCallback? onCycleSeat;
  final int selectedCount;

  @override
  State<StageSightlineCard> createState() => _StageSightlineCardState();
}

class _StageSightlineCardState extends State<StageSightlineCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spotlightController;

  @override
  void initState() {
    super.initState();
    _spotlightController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _spotlightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sightline;
    final tierColor = AppColors.forTier(s.seat.tier);
    final canSelect =
        widget.seatStatus == SeatStatus.available || widget.isSelected;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(18.r),
          border:
              Border.all(color: tierColor.withValues(alpha: 0.45), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x88000000),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        padding: EdgeInsets.all(12.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.r, vertical: 3.r),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(color: tierColor.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility_rounded,
                          size: 13.r, color: tierColor),
                      SizedBox(width: 5.r),
                      Text(
                        'STAGE VIEW',
                        style: TextStyle(
                          color: tierColor,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.r),
                Expanded(
                  child: Text(
                    '${s.seat.shortLabel} · ${CurrencyFormatter.formatBdt(widget.priceBdt)}',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (widget.onCycleSeat != null && widget.selectedCount > 1)
                  IconButton(
                    onPressed: widget.onCycleSeat,
                    tooltip: 'Next selected seat',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.swap_horiz_rounded,
                      size: 18.r,
                      color: AppColors.accent,
                    ),
                  ),
                IconButton(
                  onPressed: widget.onClose,
                  tooltip: 'Close stage preview',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18.r,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),

            // Animated 2.5D First-Person Stage Perspective
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(end: s.angleDegrees),
              builder: (context, animAngle, _) {
                return TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(end: s.distanceMeters),
                  builder: (context, animDist, _) {
                    return TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutCubic,
                      tween: Tween<double>(end: s.elevationDegrees),
                      builder: (context, animElev, _) {
                        return AnimatedBuilder(
                          animation: _spotlightController,
                          builder: (context, _) {
                            return SizedBox(
                              height: 112.r,
                              width: double.infinity,
                              child: CustomPaint(
                                painter: StagePerspectivePainter(
                                  distanceMeters: animDist,
                                  angleDegrees: animAngle,
                                  elevationDegrees: animElev,
                                  deckLevel: s.deckLevel,
                                  tierColor: tierColor,
                                  spotlightPhase: _spotlightController.value,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
            SizedBox(height: 10.h),

            Wrap(
              spacing: 6.r,
              runSpacing: 6.r,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _MetricPill(
                  icon: Icons.straighten_rounded,
                  label: '${s.distanceMeters.toStringAsFixed(0)}m',
                ),
                _MetricPill(
                  icon: Icons.explore_rounded,
                  label: s.angleDescription,
                ),
                _MetricPill(
                  icon: Icons.graphic_eq_rounded,
                  label: 'Audio ${s.acousticScore}%',
                  highlight: s.acousticScore >= 85,
                ),
                if (canSelect)
                  FilledButton.tonalIcon(
                    onPressed: widget.onToggleSelect,
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.isSelected
                          ? AppColors.selected.withValues(alpha: 0.18)
                          : AppColors.stageGold,
                      foregroundColor: widget.isSelected
                          ? AppColors.selected
                          : const Color(0xFF1A1204),
                      padding: EdgeInsets.symmetric(
                        horizontal: 11.r,
                        vertical: 5.r,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: Icon(
                      widget.isSelected
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                      size: 14.r,
                    ),
                    label: Text(widget.isSelected ? 'Selected' : 'Pick Seat'),
                  )
                else
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.r,
                      vertical: 5.r,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHighlight,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      widget.seatStatus == SeatStatus.sold ? 'Sold' : 'Blocked',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              '${s.viewLabel} — ${s.viewSummary}',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5.sp,
                height: 1.35,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? AppColors.selected : AppColors.textSecondary;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.r, vertical: 4.r),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: highlight
              ? AppColors.selected.withValues(alpha: 0.35)
              : AppColors.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.r, color: fg),
          SizedBox(width: 4.r),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
