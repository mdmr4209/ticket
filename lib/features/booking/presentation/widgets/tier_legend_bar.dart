import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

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
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        children: [
          for (final tier in SeatTier.values) ...[
            _TierChip(
              tier: tier,
              price: priceByTier[tier] ?? 0,
              selected: activeTier == tier,
              onTap: () => onTierSelected(tier),
            ),
            const SizedBox(width: 8),
          ],
          _UtilityToggleChip(
            icon: Icons.accessible_rounded,
            label: 'Accessible',
            active: accessibleOnly,
            activeColor: AppColors.accent,
            onTap: onToggleAccessible,
          ),
          const SizedBox(width: 8),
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
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.22) : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              tier.label,
              style: TextStyle(
                color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              CurrencyFormatter.formatBdt(price),
              style: TextStyle(
                color: selected ? color : AppColors.textMuted,
                fontSize: 11.5,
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
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.16)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? activeColor : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? activeColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
