import 'package:flutter/material.dart';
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
    final canSelect = widget.seatStatus == SeatStatus.available || widget.isSelected;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tierColor.withValues(alpha: 0.45), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x88000000),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tierColor.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility_rounded, size: 13, color: tierColor),
                      const SizedBox(width: 5),
                      Text(
                        'STAGE VIEW',
                        style: TextStyle(
                          color: tierColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${s.seat.shortLabel} · ${CurrencyFormatter.formatBdt(widget.priceBdt)}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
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
                    icon: const Icon(
                      Icons.swap_horiz_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
                  ),
                IconButton(
                  onPressed: widget.onClose,
                  tooltip: 'Close stage preview',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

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
                              height: 112,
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
            const SizedBox(height: 10),

            // Metrics & action strip (Wrap prevents overflow on narrow/scaled screens)
            Wrap(
              spacing: 6,
              runSpacing: 6,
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
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: Icon(
                      widget.isSelected
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                      size: 14,
                    ),
                    label: Text(widget.isSelected ? 'Selected' : 'Pick Seat'),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHighlight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      widget.seatStatus == SeatStatus.sold ? 'Sold' : 'Blocked',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${s.viewLabel} — ${s.viewSummary}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5,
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight
              ? AppColors.selected.withValues(alpha: 0.35)
              : AppColors.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
