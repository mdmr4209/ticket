import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';

class TierLegendBar extends StatelessWidget {
  const TierLegendBar({
    super.key,
    required this.priceByTier,
    required this.activeTier,
    required this.accessibleOnly,
    required this.showSightlineBeams,
    required this.onTierSelected,
    required this.onToggleAccessible,
    required this.onToggleSightlines,
  });

  final Map<SeatTier, int> priceByTier;
  final SeatTier? activeTier;
  final bool accessibleOnly;
  final bool showSightlineBeams;
  final ValueChanged<SeatTier> onTierSelected;
  final VoidCallback onToggleAccessible;
  final VoidCallback onToggleSightlines;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38.r,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        children: [
          for (final tier in SeatTier.values) ...[
            _TierChip(
              tier: tier,
              price: priceByTier[tier] ?? 0,
              selected: activeTier == tier,
              onTap: () => onTierSelected(tier),
            ),
            SizedBox(width: 8.w),
          ],
          _UtilityToggleChip(
            icon: Icons.accessible_rounded,
            label: 'Accessible',
            active: accessibleOnly,
            activeColor: AppColors.accent,
            onTap: onToggleAccessible,
          ),
          SizedBox(width: 8.w),
          _UtilityToggleChip(
            icon: Icons.visibility_rounded,
            label: 'Sightlines',
            active: showSightlineBeams,
            activeColor: AppColors.selected,
            onTap: onToggleSightlines,
          ),
        ],
      ),
    );
  }
}

class _TierChip extends StatelessWidget {
  const _TierChip({
    required this.tier,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final SeatTier tier;
  final int price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forTier(tier);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 11.r, vertical: 6.r),
        decoration: BoxDecoration(
          color:
              selected ? color.withValues(alpha: 0.22) : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9.r,
              height: 9.r,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 6.r),
            Text(
              tier.label,
              style: TextStyle(
                color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 5.r),
            Text(
              CurrencyFormatter.formatBdt(price),
              style: TextStyle(
                color: selected ? color : AppColors.textMuted,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UtilityToggleChip extends StatelessWidget {
  const _UtilityToggleChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 10.r, vertical: 6.r),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.16)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: active ? activeColor : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14.r,
              color: active ? activeColor : AppColors.textSecondary,
            ),
            SizedBox(width: 5.r),
            Text(
              label,
              style: TextStyle(
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
