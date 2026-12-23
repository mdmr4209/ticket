import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_state.dart';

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
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: AppColors.conflict.withValues(alpha: 0.65),
            width: 1.3,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x180F172A),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(14.r, 12.r, 10.r, 12.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30.r,
                  height: 30.r,
                  decoration: BoxDecoration(
                    color: AppColors.conflict.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(9.r),
                  ),
                  child: Icon(
                    Icons.bolt_rounded,
                    color: AppColors.conflict,
                    size: 18.r,
                  ),
                ),
                SizedBox(width: 10.r),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${conflict.lostSeat.shortLabel} was just taken',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        suggestion != null
                            ? '${suggestion.reason} · ${CurrencyFormatter.formatDelta(suggestion.priceDelta)}'
                            : remainingCount > 0
                                ? 'Your other $remainingCount seat(s) are still held.'
                                : 'Tap any highlighted seat on the map to pick another.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  tooltip: 'Dismiss',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18.r,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 8.r,
              runSpacing: 8.r,
              children: [
                if (suggestion != null)
                  FilledButton.icon(
                    onPressed: onAcceptReplacement,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.selected,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: 13.r,
                        vertical: 8.r,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    icon: Icon(Icons.auto_fix_high_rounded, size: 15.r),
                    label: Text(
                      'Swap to ${suggestion.replacementSeat.section} R${suggestion.replacementSeat.row} S${suggestion.replacementSeat.number}',
                    ),
                  ),
                if (onLocateOnMap != null)
                  OutlinedButton.icon(
                    onPressed: onLocateOnMap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: BorderSide(
                        color: AppColors.textPrimary.withValues(alpha: 0.25),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 11.r,
                        vertical: 8.r,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: Icon(Icons.my_location_rounded, size: 14.r),
                    label: const Text('Show on map'),
                  ),
                TextButton(
                  onPressed: onDismiss,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.r,
                      vertical: 8.r,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: TextStyle(
                      fontSize: 12.sp,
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
