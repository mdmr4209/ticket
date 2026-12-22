import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/features/booking/presentation/providers/booking_state.dart';

/// Non-blocking empathetic conflict recovery banner shown whenever another
/// buyer purchases one of the user's selected seats.
class ConflictRecoveryBanner extends StatelessWidget {
  const ConflictRecoveryBanner({
    super.key,
    required this.conflict,
    required this.remainingCount,
    required this.onAcceptReplacement,
    required this.onDismiss,
    this.onLocateOnMap,
  });

  final SeatConflictAlert conflict;
  final int remainingCount;
  final VoidCallback onAcceptReplacement;
  final VoidCallback onDismiss;
  final VoidCallback? onLocateOnMap;

  @override
  Widget build(BuildContext context) {
    final suggestion = conflict.suggestion;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.conflictSurface.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.conflict.withValues(alpha: 0.65), width: 1.3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x88000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.conflict.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: AppColors.conflict,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${conflict.lostSeat.shortLabel} was just taken',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        suggestion != null
                            ? '${suggestion.reason} · ${CurrencyFormatter.formatDelta(suggestion.priceDelta)}'
                            : remainingCount > 0
                                ? 'Your other $remainingCount seat(s) are still held.'
                                : 'Tap any highlighted seat on the map to pick another.',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  tooltip: 'Dismiss',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (suggestion != null)
                  FilledButton.icon(
                    onPressed: onAcceptReplacement,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.selected,
                      foregroundColor: const Color(0xFF042015),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 15),
                    label: Text(
                      'Swap to ${suggestion.replacementSeat.section} R${suggestion.replacementSeat.row} S${suggestion.replacementSeat.number}',
                    ),
                  ),
                if (onLocateOnMap != null)
                  OutlinedButton.icon(
                    onPressed: onLocateOnMap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: BorderSide(color: AppColors.textPrimary.withValues(alpha: 0.25)),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: const Icon(Icons.my_location_rounded, size: 14),
                    label: const Text('Show on map'),
                  ),
                TextButton(
                  onPressed: onDismiss,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(
                    remainingCount > 0 ? 'Keep $remainingCount left' : 'Dismiss',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
