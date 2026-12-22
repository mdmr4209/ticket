import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_cubit.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_state.dart';
import 'package:stageseat/features/booking/presentation/cubit/performance_overlay_cubit.dart';
import 'package:stageseat/features/booking/presentation/screens/checkout_screen.dart';
import 'package:stageseat/features/booking/presentation/widgets/conflict_recovery_banner.dart';
import 'package:stageseat/features/booking/presentation/widgets/order_summary_panel.dart';
import 'package:stageseat/features/booking/presentation/widgets/seat_map_viewport.dart';
import 'package:stageseat/features/booking/presentation/widgets/stage_sightline_sheet.dart';
import 'package:stageseat/features/booking/presentation/widgets/tier_legend_bar.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/stage_sightline.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

/// Interactive Seat Map screen using granular `BlocSelector` scoping so live
/// demand ticks (every 2–4s) repaint ONLY the seat CustomPainter and the tiny
/// "open" counter pill — zero rebuilds of the map viewport or order panel.
class SeatMapScreen extends StatefulWidget {
  const SeatMapScreen({super.key});

  @override
  State<SeatMapScreen> createState() => _SeatMapScreenState();
}

class _SeatMapScreenState extends State<SeatMapScreen> {
  static const double _phoneCollapsedSheetHeight = 108.0;

  final SeatMapCameraController _cameraController = SeatMapCameraController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  double _phoneMinSheetSize = 0.18;

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _collapsePhoneSheet() {
    if (!_sheetController.isAttached) return;
    _sheetController.animateTo(
      _phoneMinSheetSize,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _onSeatTap(int seatIndex) {
    final outcome = context.read<BookingCubit>().toggleSeatByIndex(seatIndex);
    if (outcome == SeatTapOutcome.limitReached) {
      HapticFeedback.heavyImpact();
    }
  }

  void _onSeatLongPress(int seatIndex) {
    final cubit = context.read<BookingCubit>();
    cubit.inspectSightlineForSeat(seatIndex);
    final seats = cubit.renderStore.seats;
    if (seatIndex >= 0 && seatIndex < seats.length) {
      final seat = seats[seatIndex];
      _cameraController.focusOnPoint(Offset(seat.x, seat.y), targetScale: 2.6);
    }
  }

  void _inspectSeat(Seat seat) {
    _collapsePhoneSheet();
    context.read<BookingCubit>().inspectSightlineForSeat(seat.index);
    _cameraController.focusOnPoint(Offset(seat.x, seat.y), targetScale: 3.0);
  }

  void _cycleSelectedSightline() {
    final state = context.read<BookingCubit>().state;
    if (state.selectedSeats.length <= 1) return;
    final currentIdx = state.focusedSightline?.seat.index;
    final pos = state.selectedSeats.indexWhere((s) => s.index == currentIdx);
    final nextSeat =
        state.selectedSeats[(pos + 1) % state.selectedSeats.length];
    _inspectSeat(nextSeat);
  }

  void _findSeatsTogether(int count) {
    final picked =
        context.read<BookingCubit>().pickBestSeatsTogether(count);
    if (picked.isNotEmpty) {
      HapticFeedback.mediumImpact();
      _collapsePhoneSheet();
      final minX = picked.first.x;
      final maxX = picked.last.x;
      final y = picked.first.y;
      _cameraController.focusOnRect(
        Rect.fromLTRB(minX - 24, y - 24, maxX + 24, y + 24),
      );
    }
  }

  void _locateConflict(SeatConflictAlert conflict) {
    final lost = conflict.lostSeat;
    final repl = conflict.suggestion?.replacementSeat;
    if (repl != null) {
      final rect = Rect.fromPoints(
        Offset(lost.x, lost.y),
        Offset(repl.x, repl.y),
      ).inflate(30);
      _cameraController.focusOnRect(rect);
    } else {
      _cameraController.focusOnPoint(Offset(lost.x, lost.y), targetScale: 3.4);
    }
  }

  void _acceptConflictRecovery() {
    HapticFeedback.mediumImpact();
    final swapped = context.read<BookingCubit>().acceptConflictRecovery();
    if (swapped != null) {
      _cameraController.focusOnPoint(
        Offset(swapped.x, swapped.y),
        targetScale: 3.2,
      );
    }
  }

  void _jumpToZone(String prefix) {
    final venue = context.read<BookingCubit>().renderStore.venue;
    if (venue == null) return;
    final matching =
        venue.sections.where((s) => s.id.startsWith(prefix)).toList();
    if (matching.isEmpty) return;
    var union = matching.first.bounds;
    for (final s in matching.skip(1)) {
      union = union.expandToInclude(s.bounds);
    }
    _cameraController.focusOnRect(union);
  }

  void _openCheckout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CheckoutScreen()),
    );
  }

  void _openLiveDemandSheet() {
    final bookingCubit = context.read<BookingCubit>();
    final perfCubit = context.read<PerformanceOverlayCubit>();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return MultiBlocProvider(
          providers: [
            BlocProvider.value(value: bookingCubit),
            BlocProvider.value(value: perfCubit),
          ],
          child: BlocBuilder<BookingCubit, BookingState>(
            builder: (context, state) {
              return BlocBuilder<PerformanceOverlayCubit, bool>(
                builder: (context, showPerf) {
                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.border,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Icon(
                                Icons.sensors_rounded,
                                color: AppColors.selected,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Live Arena Activity',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${state.recentSalesCount} live',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Other buyers purchase a random available seat every 2–4 seconds via a live Stream. Use the trigger below to immediately preview seat-conflict recovery.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: state.hasSelection
                                ? () {
                                    Navigator.of(sheetContext).pop();
                                    HapticFeedback.heavyImpact();
                                    bookingCubit.simulateConflictOnSelection();
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.conflict,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.bolt_rounded, size: 18),
                            label: Text(
                              state.hasSelection
                                  ? 'Simulate Conflict on Selected Seat'
                                  : 'Select a Seat First to Test Conflict',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: bookingCubit.toggleLiveDemand,
                                  icon: Icon(
                                    state.liveDemandActive
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 17,
                                  ),
                                  label: Text(
                                    state.liveDemandActive
                                        ? 'Pause Live Feed'
                                        : 'Resume Feed',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: perfCubit.toggle,
                                  icon: Icon(
                                    Icons.speed_rounded,
                                    size: 17,
                                    color: showPerf
                                        ? AppColors.accent
                                        : AppColors.textPrimary,
                                  ),
                                  label: Text(
                                    showPerf ? 'Hide FPS Overlay' : 'FPS Overlay',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    final renderStore = cubit.renderStore;

    return BlocListener<BookingCubit, BookingState>(
      listenWhen: (prev, curr) =>
          prev.activeConflict?.eventId != curr.activeConflict?.eventId &&
          curr.activeConflict != null,
      listener: (_, __) => HapticFeedback.heavyImpact(),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Compact Top Bar (title never rebuilds; only tiny Live pill updates on ticks)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Back to event',
                    ),
                    Expanded(
                      child: BlocSelector<BookingCubit, BookingState, VenueMeta>(
                        selector: (s) => s.meta,
                        builder: (_, meta) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meta.displayEventName,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${meta.displayVenueName} · Pinch to zoom · Hold for stage view',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    BlocSelector<BookingCubit, BookingState,
                        ({int open, bool active})>(
                      selector: (s) => (
                        open: s.availableCount,
                        active: s.liveDemandActive,
                      ),
                      builder: (_, live) => InkWell(
                        key: const ValueKey('live_demand_pill'),
                        onTap: _openLiveDemandSheet,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: live.active
                                  ? AppColors.selected.withValues(alpha: 0.45)
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: live.active
                                      ? AppColors.selected
                                      : AppColors.textMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${live.open} open',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.tune_rounded,
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Interactive Tier & Filter Strip (never rebuilds on live demand ticks)
              BlocSelector<
                  BookingCubit,
                  BookingState,
                  ({
                    Map<SeatTier, int> prices,
                    SeatTier? activeTier,
                    bool accessibleOnly,
                    bool showBeams,
                  })>(
                selector: (s) => (
                  prices: s.priceByTier,
                  activeTier: s.activeTierFilter,
                  accessibleOnly: s.accessibleOnly,
                  showBeams: s.showSightlineBeams,
                ),
                builder: (_, f) => TierLegendBar(
                  priceByTier: f.prices,
                  activeTier: f.activeTier,
                  accessibleOnly: f.accessibleOnly,
                  showSightlineBeams: f.showBeams,
                  onTierSelected: cubit.setTierFilter,
                  onToggleAccessible: cubit.toggleAccessibleOnly,
                  onToggleSightlines: cubit.toggleSightlineBeams,
                ),
              ),
              const SizedBox(height: 6),

              // Responsive Body: Side-by-side on Tablets (>= 840px), full-map + draggable sheet on Phones
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isTablet = constraints.maxWidth >= 840;
                    final safeBottom = MediaQuery.paddingOf(context).bottom;
                    final phoneBottomInset = isTablet
                        ? 0.0
                        : (_phoneCollapsedSheetHeight + safeBottom);
                    if (!isTablet && constraints.maxHeight > 0) {
                      _phoneMinSheetSize =
                          (phoneBottomInset / constraints.maxHeight)
                              .clamp(0.16, 0.34);
                    }

                    final mapStageArea = Stack(
                      children: [
                        // SeatMapViewport NEVER rebuilds on 2–4s live demand ticks!
                        Positioned.fill(
                          child: Container(
                            color: AppColors.background,
                            child: SeatMapViewport(
                              key: const ValueKey('seat_map_viewport'),
                              store: renderStore,
                              cameraController: _cameraController,
                              bottomControlsInset: phoneBottomInset,
                              onSeatTap: _onSeatTap,
                              onSeatLongPress: _onSeatLongPress,
                            ),
                          ),
                        ),

                        // Zone quick-jump pills + Stage View trigger
                        Positioned(
                          left: 12,
                          bottom: 14 + phoneBottomInset,
                          child: BlocSelector<BookingCubit, BookingState, Seat?>(
                            selector: (s) => s.selectedSeats.isEmpty
                                ? null
                                : s.selectedSeats.last,
                            builder: (_, lastSelected) => _ZoneQuickNav(
                              onFloor: () => _jumpToZone('FLOOR'),
                              onLower: () => _jumpToZone('LOWER'),
                              onUpper: () => _jumpToZone('UPPER'),
                              onPreviewSelected: lastSelected != null
                                  ? () => _inspectSeat(lastSelected)
                                  : null,
                            ),
                          ),
                        ),

                        // Subtle status message toast pill
                        Positioned(
                          top: 10,
                          left: 16,
                          right: 16,
                          child: BlocSelector<BookingCubit, BookingState,
                              ({String? msg, bool hasConflict})>(
                            selector: (s) => (
                              msg: s.statusMessage,
                              hasConflict: s.activeConflict != null,
                            ),
                            builder: (_, toast) {
                              if (toast.msg == null || toast.hasConflict) {
                                return const SizedBox.shrink();
                              }
                              return Center(
                                child: GestureDetector(
                                  onTap: cubit.clearStatusMessage,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceElevated
                                          .withValues(alpha: 0.94),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      toast.msg!,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        // Non-blocking Conflict Recovery Banner
                        Positioned(
                          top: 10,
                          left: 12,
                          right: 12,
                          child: BlocSelector<BookingCubit, BookingState,
                              ({SeatConflictAlert? conflict, int remaining})>(
                            selector: (s) => (
                              conflict: s.activeConflict,
                              remaining: s.selectedCount,
                            ),
                            builder: (_, data) => AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, anim) => FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, -0.18),
                                    end: Offset.zero,
                                  ).animate(anim),
                                  child: child,
                                ),
                              ),
                              child: data.conflict == null
                                  ? const SizedBox.shrink()
                                  : Center(
                                      key: ValueKey(data.conflict!.eventId),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 520,
                                        ),
                                        child: ConflictRecoveryBanner(
                                          conflict: data.conflict!,
                                          remainingCount: data.remaining,
                                          onAcceptReplacement:
                                              _acceptConflictRecovery,
                                          onLocateOnMap: () =>
                                              _locateConflict(data.conflict!),
                                          onDismiss: cubit.dismissConflict,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),

                        // Signature Moment: Live Stage Sightline Preview Card
                        Positioned(
                          left: 12,
                          right: 62,
                          bottom: 62 + phoneBottomInset,
                          child: BlocSelector<
                              BookingCubit,
                              BookingState,
                              ({
                                StageSightline? sightline,
                                List<Seat> selected,
                                Map<SeatTier, int> prices,
                              })>(
                            selector: (s) => (
                              sightline: s.focusedSightline,
                              selected: s.selectedSeats,
                              prices: s.priceByTier,
                            ),
                            builder: (_, data) => AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              transitionBuilder: (child, anim) => FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.14),
                                    end: Offset.zero,
                                  ).animate(anim),
                                  child: child,
                                ),
                              ),
                              child: data.sightline == null
                                  ? const SizedBox.shrink()
                                  : Align(
                                      key: const ValueKey('sightline_card'),
                                      alignment: Alignment.bottomLeft,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 410,
                                        ),
                                        child: StageSightlineCard(
                                          sightline: data.sightline!,
                                          priceBdt: data.prices[
                                                  data.sightline!.seat.tier] ??
                                              0,
                                          seatStatus: renderStore
                                                  .statuses.isNotEmpty
                                              ? renderStore.statuses[
                                                  data.sightline!.seat.index]
                                              : SeatStatus.available,
                                          isSelected: data.selected.any(
                                            (s) =>
                                                s.index ==
                                                data.sightline!.seat.index,
                                          ),
                                          selectedCount: data.selected.length,
                                          onToggleSelect: () => _onSeatTap(
                                            data.sightline!.seat.index,
                                          ),
                                          onCycleSeat: _cycleSelectedSightline,
                                          onClose: cubit.closeSightlinePreview,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    );

                    if (isTablet) {
                      return Row(
                        key: const ValueKey('tablet_side_by_side_layout'),
                        children: [
                          Expanded(child: mapStageArea),
                          SizedBox(
                            width: constraints.maxWidth >= 1100 ? 370 : 330,
                            child: BlocBuilder<BookingCubit, BookingState>(
                              buildWhen: (prev, curr) =>
                                  prev.selectedSeats != curr.selectedSeats ||
                                  prev.pricing != curr.pricing ||
                                  prev.priceByTier != curr.priceByTier,
                              builder: (_, state) => OrderSummaryPanel(
                                state: state,
                                isSidePanel: true,
                                onRemoveSeat: cubit.removeSelectedSeat,
                                onInspectSeat: _inspectSeat,
                                onClearAll: cubit.clearSelection,
                                onFindTogether: _findSeatsTogether,
                                onProceedToCheckout: _openCheckout,
                                onSimulateConflict: state.hasSelection
                                    ? () {
                                        HapticFeedback.heavyImpact();
                                        cubit.simulateConflictOnSelection();
                                      }
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return Stack(
                      key: const ValueKey('phone_stacked_layout'),
                      children: [
                        Positioned.fill(child: mapStageArea),
                        BlocBuilder<BookingCubit, BookingState>(
                          buildWhen: (prev, curr) =>
                              prev.selectedSeats != curr.selectedSeats ||
                              prev.pricing != curr.pricing ||
                              prev.priceByTier != curr.priceByTier,
                          builder: (_, state) => PhoneOrderBottomSheet(
                            state: state,
                            controller: _sheetController,
                            availableHeight: constraints.maxHeight,
                            collapsedHeight: _phoneCollapsedSheetHeight,
                            onRemoveSeat: cubit.removeSelectedSeat,
                            onInspectSeat: _inspectSeat,
                            onClearAll: cubit.clearSelection,
                            onFindTogether: _findSeatsTogether,
                            onProceedToCheckout: _openCheckout,
                            onSimulateConflict: state.hasSelection
                                ? () {
                                    _collapsePhoneSheet();
                                    HapticFeedback.heavyImpact();
                                    cubit.simulateConflictOnSelection();
                                  }
                                : null,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoneQuickNav extends StatelessWidget {
  const _ZoneQuickNav({
    required this.onFloor,
    required this.onLower,
    required this.onUpper,
    this.onPreviewSelected,
  });

  final VoidCallback onFloor;
  final VoidCallback onLower;
  final VoidCallback onUpper;
  final VoidCallback? onPreviewSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ZoneBtn(label: 'Floor', onTap: onFloor),
              _ZoneBtn(label: 'Lower', onTap: onLower),
              _ZoneBtn(label: 'Upper', onTap: onUpper),
            ],
          ),
        ),
        if (onPreviewSelected != null) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: onPreviewSelected,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.6),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.visibility_rounded,
                    size: 14,
                    color: AppColors.accent,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Stage View',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ZoneBtn extends StatelessWidget {
  const _ZoneBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
