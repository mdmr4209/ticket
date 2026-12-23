import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_state.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';

/// Draggable bottom sheet for phones: always starts tucked compactly at the
/// bottom so the seat map gets maximum space, and slides smoothly upward when
/// dragged (or tapped on its handle/header) to reveal selection details,
/// quick-pick adjacent seats, and per-tier price breakdown.
class PhoneOrderBottomSheet extends StatelessWidget {
  const PhoneOrderBottomSheet({
    super.key,
    required this.state,
    required this.controller,
    required this.availableHeight,
    required this.collapsedHeight,
    required this.onRemoveSeat,
    required this.onInspectSeat,
    required this.onClearAll,
    required this.onFindTogether,
    required this.onProceedToCheckout,
    this.onSimulateConflict,
  });

  final BookingState state;
  final DraggableScrollableController controller;
  final double availableHeight;
  final double collapsedHeight;
  final ValueChanged<int> onRemoveSeat;
  final ValueChanged<Seat> onInspectSeat;
  final VoidCallback onClearAll;
  final ValueChanged<int> onFindTogether;
  final VoidCallback onProceedToCheckout;
  final VoidCallback? onSimulateConflict;

  void _toggleSheet(double minSize, double maxSize) {
    if (!controller.isAttached) return;
    final midpoint = (minSize + maxSize) / 2;
    final target = controller.size > midpoint ? minSize : maxSize;
    controller.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final effectiveHeight = availableHeight > 0 ? availableHeight : 600.0;
    final minSize =
        ((collapsedHeight + safeBottom) / effectiveHeight).clamp(0.16, 0.34);
    final maxSize = (0.64).clamp(minSize + 0.18, 0.80);

    final pricing = state.pricing;
    final hasSelection = state.hasSelection;

    return DraggableScrollableSheet(
      controller: controller,
      initialChildSize: minSize,
      minChildSize: minSize,
      maxChildSize: maxSize,
      snap: true,
      snapSizes: [minSize, maxSize],
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
            border: const Border(top: BorderSide(color: AppColors.border)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 22,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: CustomScrollView(
            controller: scrollController,
            physics: const ClampingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Drag handle + compact header (always visible at bottom, tap or drag up)
                    GestureDetector(
                      key: const ValueKey('order_sheet_drag_handle'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _toggleSheet(minSize, maxSize),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 8.r, 16.w, 8.r),
                        child: Column(
                          children: [
                            Container(
                              width: 38.r,
                              height: 4.r,
                              decoration: BoxDecoration(
                                color: AppColors.border,
                                borderRadius: BorderRadius.circular(2.r),
                              ),
                            ),
                            SizedBox(height: 8.r),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Your Selection',
                                    style: Theme.of(context).textTheme.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 8.r),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.r,
                                    vertical: 2.r,
                                  ),
                                  decoration: BoxDecoration(
                                    color: hasSelection
                                        ? AppColors.selected
                                            .withValues(alpha: 0.16)
                                        : AppColors.surfaceHighlight,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Text(
                                    '${state.selectedCount} / ${state.maxSeats}',
                                    style: TextStyle(
                                      color: hasSelection
                                          ? AppColors.selected
                                          : AppColors.textMuted,
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      hasSelection ? 'Details' : 'Quick pick',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(width: 2.r),
                                    Icon(
                                      Icons.keyboard_arrow_up_rounded,
                                      size: 16.r,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Always-visible compact Total + Checkout CTA bar
                    Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.r),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TOTAL (BDT)',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 9.5.sp,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Text(
                                  CurrencyFormatter.formatBdt(pricing.total),
                                  key: ValueKey(pricing.total),
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 20.sp,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(width: 14.w),
                          Expanded(
                            child: SizedBox(
                              height: 44.r,
                              child: ElevatedButton.icon(
                                key: const ValueKey('checkout_cta_button'),
                                onPressed:
                                    hasSelection ? onProceedToCheckout : null,
                                style: ElevatedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14.r,
                                    vertical: 10.r,
                                  ),
                                ),
                                icon: Icon(
                                  Icons.confirmation_number_rounded,
                                  size: 17.r,
                                ),
                                label: Text(
                                  hasSelection
                                      ? 'Checkout (${state.selectedCount})'
                                      : 'Select Seats',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Expandable drawer content revealed when sliding upward
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16.w,
                        14.r,
                        16.w,
                        16.r + safeBottom,
                      ),
                      child: !hasSelection
                          ? _EmptyQuickPickCard(onFindTogether: onFindTogether)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'SELECTED SEATS',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: onClearAll,
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.textSecondary,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8.r,
                                          vertical: 2.r,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        'Clear all',
                                        style: TextStyle(fontSize: 12.sp),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8.r),
                                _SelectedSeatsList(
                                  seats: state.selectedSeats,
                                  priceByTier: state.priceByTier,
                                  onInspectSeat: onInspectSeat,
                                  onRemoveSeat: onRemoveSeat,
                                ),
                                SizedBox(height: 10.r),
                                _TierBreakdownCard(state: state),
                                if (onSimulateConflict != null) ...[
                                  SizedBox(height: 10.r),
                                  _LiveDemandTestStrip(
                                    onSimulateConflict: onSimulateConflict!,
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Persistent side panel used on tablets (`width >= 840`).
class OrderSummaryPanel extends StatelessWidget {
  const OrderSummaryPanel({
    super.key,
    required this.state,
    required this.isSidePanel,
    required this.onRemoveSeat,
    required this.onInspectSeat,
    required this.onClearAll,
    required this.onFindTogether,
    required this.onProceedToCheckout,
    this.onSimulateConflict,
  });

  final BookingState state;
  final bool isSidePanel;
  final ValueChanged<int> onRemoveSeat;
  final ValueChanged<Seat> onInspectSeat;
  final VoidCallback onClearAll;
  final ValueChanged<int> onFindTogether;
  final VoidCallback onProceedToCheckout;
  final VoidCallback? onSimulateConflict;

  @override
  Widget build(BuildContext context) {
    final pricing = state.pricing;
    final hasSelection = state.hasSelection;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: EdgeInsets.all(18.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  'Your Selection',
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 8.r),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.r, vertical: 3.r),
                decoration: BoxDecoration(
                  color: hasSelection
                      ? AppColors.selected.withValues(alpha: 0.16)
                      : AppColors.surfaceHighlight,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  '${state.selectedCount} / ${state.maxSeats}',
                  style: TextStyle(
                    color: hasSelection ? AppColors.selected : AppColors.textMuted,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const Spacer(),
              if (hasSelection)
                TextButton(
                  onPressed: onClearAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: EdgeInsets.symmetric(horizontal: 8.r, vertical: 4.r),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text('Clear', style: TextStyle(fontSize: 12.sp)),
                ),
            ],
          ),
          SizedBox(height: 12.r),

          if (!hasSelection) ...[
            _EmptyQuickPickCard(onFindTogether: onFindTogether),
            const Spacer(),
          ] else
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _SelectedSeatsList(
                    seats: state.selectedSeats,
                    priceByTier: state.priceByTier,
                    onInspectSeat: onInspectSeat,
                    onRemoveSeat: onRemoveSeat,
                  ),
                  SizedBox(height: 14.r),
                  _TierBreakdownCard(state: state),
                  if (onSimulateConflict != null) ...[
                    SizedBox(height: 12.r),
                    _LiveDemandTestStrip(onSimulateConflict: onSimulateConflict!),
                  ],
                ],
              ),
            ),

          SizedBox(height: 12.r),
          const Divider(height: 1, color: AppColors.borderSubtle),
          SizedBox(height: 12.r),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOTAL (BDT)',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 2.r),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      CurrencyFormatter.formatBdt(pricing.total),
                      key: ValueKey(pricing.total),
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(width: 14.r),
              Expanded(
                child: ElevatedButton.icon(
                  key: const ValueKey('checkout_cta_button'),
                  onPressed: hasSelection ? onProceedToCheckout : null,
                  icon: Icon(Icons.confirmation_number_rounded, size: 18.r),
                  label: Text(
                    hasSelection
                        ? 'Checkout (${state.selectedCount})'
                        : 'Select Seats',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyQuickPickCard extends StatelessWidget {
  const _EmptyQuickPickCard({required this.onFindTogether});

  final ValueChanged<int> onFindTogether;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tap any colored seat to pick, or hold a seat to preview the stage sightline.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5.sp,
              height: 1.4,
            ),
          ),
          SizedBox(height: 12.r),
          Text(
            'QUICK PICK ADJACENT SEATS',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 10.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          SizedBox(height: 8.r),
          Wrap(
            spacing: 8.r,
            runSpacing: 8.r,
            children: [
              for (final n in const [2, 3, 4])
                ActionChip(
                  onPressed: () => onFindTogether(n),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(
                    Icons.groups_2_rounded,
                    size: 15.r,
                    color: AppColors.stageGold,
                  ),
                  label: Text(
                    'Best $n together',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectedSeatsList extends StatelessWidget {
  const _SelectedSeatsList({
    required this.seats,
    required this.priceByTier,
    required this.onInspectSeat,
    required this.onRemoveSeat,
  });

  final List<Seat> seats;
  final Map<dynamic, int> priceByTier;
  final ValueChanged<Seat> onInspectSeat;
  final ValueChanged<int> onRemoveSeat;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final seat in seats) ...[
          Container(
            margin: EdgeInsets.only(bottom: 8.r),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: AppColors.forTier(seat.tier).withValues(alpha: 0.35),
              ),
            ),
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.only(left: 12.r, right: 4.r),
              onTap: () => onInspectSeat(seat),
              leading: Container(
                width: 10.r,
                height: 30.r,
                decoration: BoxDecoration(
                  color: AppColors.forTier(seat.tier),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              title: Text(
                '${seat.section} · Row ${seat.row}, Seat ${seat.number}',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Row(
                children: [
                  Flexible(
                    child: Text(
                      '${seat.tier.label} · ${CurrencyFormatter.formatBdt(priceByTier[seat.tier] ?? 0)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5.sp,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  SizedBox(width: 6.r),
                  Icon(Icons.visibility_rounded,
                      size: 12.r, color: AppColors.accent),
                  SizedBox(width: 2.r),
                  Text(
                    'View',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              trailing: IconButton(
                onPressed: () => onRemoveSeat(seat.index),
                tooltip: 'Remove seat',
                icon: Icon(
                  Icons.close_rounded,
                  size: 17.r,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _TierBreakdownCard extends StatelessWidget {
  const _TierBreakdownCard({required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRICE BREAKDOWN',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 10.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          SizedBox(height: 8.r),
          for (final item in state.pricing.lineItems)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 3.r),
              child: Row(
                children: [
                  Container(
                    width: 8.r,
                    height: 8.r,
                    decoration: BoxDecoration(
                      color: AppColors.forTier(item.tier),
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 8.r),
                  Expanded(
                    child: Text(
                      '${item.tier.label} × ${item.quantity}',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatBdt(item.subtotal),
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LiveDemandTestStrip extends StatelessWidget {
  const _LiveDemandTestStrip({required this.onSimulateConflict});

  final VoidCallback onSimulateConflict;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onSimulateConflict,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.conflict,
        side: BorderSide(color: AppColors.conflict.withValues(alpha: 0.4)),
        padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 10.r),
      ),
      icon: Icon(Icons.bolt_rounded, size: 16.r),
      label: const Text('Simulate Seat Taken (Test Recovery)'),
    );
  }
}
