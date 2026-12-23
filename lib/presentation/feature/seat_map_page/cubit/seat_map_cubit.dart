import 'dart:async';
import 'dart:ui';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/stage_sightline.dart';
import 'package:stageseat/domain/services/adjacent_seat_finder.dart';
import 'package:stageseat/domain/services/sightline_calculator.dart';
import 'package:stageseat/domain/use_cases/compute_sightline_use_case.dart';
import 'package:stageseat/domain/use_cases/find_adjacent_seats_use_case.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_state.dart';
import 'package:stageseat/presentation/feature/booking/cubit/seat_render_store.dart';
import 'package:stageseat/presentation/feature/seat_map_page/cubit/seat_map_state.dart';

/// Feature Cubit owning Seat Map page logic & conditions:
/// tier/accessibility spotlight filters, 2.5D sightline inspection & cycling,
/// contiguous Quick Pick search, zone bounds lookup, and conflict focus geometry.
class SeatMapCubit extends Cubit<SeatMapState> {
  SeatMapCubit({
    required BookingCubit bookingCubit,
    ComputeSightlineUseCase computeSightlineUseCase =
        const ComputeSightlineUseCase(SightlineCalculator()),
    FindAdjacentSeatsUseCase findAdjacentSeatsUseCase =
        const FindAdjacentSeatsUseCase(AdjacentSeatFinder()),
    SeatTier? initialTierFilter,
  })  : _bookingCubit = bookingCubit,
        _computeSightlineUseCase = computeSightlineUseCase,
        _findAdjacentSeatsUseCase = findAdjacentSeatsUseCase,
        super(
          _project(
            bookingCubit.state,
            activeTierFilter: initialTierFilter,
            accessibleOnly: false,
            focusedSightline: null,
            showSightlineBeams: true,
            localMessage: null,
          ),
        ) {
    renderStore.setFilters(
      tierFilter: initialTierFilter,
      accessibleOnly: false,
    );
    renderStore.setSightlineState(focusIndex: null, showBeams: true);
    _sub = _bookingCubit.stream.listen(_onBookingChanged);
  }

  final BookingCubit _bookingCubit;
  final ComputeSightlineUseCase _computeSightlineUseCase;
  final FindAdjacentSeatsUseCase _findAdjacentSeatsUseCase;
  StreamSubscription<BookingState>? _sub;

  SeatRenderStore get renderStore => _bookingCubit.renderStore;

  static SeatMapState _project(
    BookingState booking, {
    required SeatTier? activeTierFilter,
    required bool accessibleOnly,
    required StageSightline? focusedSightline,
    required bool showSightlineBeams,
    required String? localMessage,
  }) {
    return SeatMapState(
      isVenueLoaded: booking.isVenueLoaded,
      meta: booking.meta,
      priceByTier: booking.priceByTier,
      availableCount: booking.availableCount,
      totalSeatCount: booking.totalSeatCount,
      recentSalesCount: booking.recentSalesCount,
      selectedSeats: booking.selectedSeats,
      pricing: booking.pricing,
      liveDemandActive: booking.liveDemandActive,
      activeTierFilter: activeTierFilter,
      accessibleOnly: accessibleOnly,
      activeConflict: booking.activeConflict,
      focusedSightline: focusedSightline,
      showSightlineBeams: showSightlineBeams,
      limitReachedCount: booking.limitReachedCount,
      statusMessage: booking.statusMessage ?? localMessage,
    );
  }

  void _onBookingChanged(BookingState booking) {
    if (isClosed) return;

    // Clear sightline preview if the inspected seat was stolen by a conflict.
    var nextSightline = state.focusedSightline;
    if (nextSightline != null &&
        booking.activeConflict?.lostSeat.index == nextSightline.seat.index) {
      nextSightline = null;
      renderStore.setSightlineState(
        focusIndex: null,
        showBeams: state.showSightlineBeams,
      );
    }

    emit(
      _project(
        booking,
        activeTierFilter: state.activeTierFilter,
        accessibleOnly: state.accessibleOnly,
        focusedSightline: nextSightline,
        showSightlineBeams: state.showSightlineBeams,
        localMessage: booking.statusMessage != null ? null : state.statusMessage,
      ),
    );
  }

  SeatTapOutcome toggleSeatByIndex(int seatIndex) {
    final outcome = _bookingCubit.toggleSeatByIndex(seatIndex);
    _syncSightlineAfterSelectionChange(seatIndex: seatIndex, outcome: outcome);
    return outcome;
  }

  void removeSelectedSeat(int seatIndex) {
    _bookingCubit.removeSelectedSeat(seatIndex);
    _syncSightlineAfterSelectionChange(
      seatIndex: seatIndex,
      outcome: SeatTapOutcome.deselected,
    );
  }

  void clearSelection() {
    _bookingCubit.clearSelection();
    closeSightlinePreview();
  }

  /// Selects the best contiguous block of [partySize] seats together using the
  /// active tier spotlight filter (if any).
  List<Seat> pickBestSeatsTogether(int partySize, {SeatTier? tier}) {
    final venue = renderStore.venue;
    if (venue == null) return const [];

    final clampedSize = partySize.clamp(1, state.maxSeats);
    final block = _findAdjacentSeatsUseCase(
      allSeats: renderStore.seats,
      statuses: renderStore.statuses,
      stage: venue.stage,
      partySize: clampedSize,
      tierFilter: tier ?? state.activeTierFilter,
    );

    if (block.isEmpty) {
      emit(
        state.copyWith(
          statusMessage: 'No $clampedSize adjacent seats found in this filter',
        ),
      );
      return const [];
    }

    _bookingCubit.replaceSelection(
      block,
      statusMessage:
          'Found $clampedSize together in ${block.first.section} · Row ${block.first.row}',
    );
    return block;
  }

  void setTierFilter(SeatTier? tier) {
    final next = state.activeTierFilter == tier ? null : tier;
    renderStore.setFilters(
      tierFilter: next,
      accessibleOnly: state.accessibleOnly,
    );
    emit(
      next == null
          ? state.copyWith(clearTierFilter: true)
          : state.copyWith(activeTierFilter: next),
    );
  }

  void toggleAccessibleOnly() {
    final next = !state.accessibleOnly;
    renderStore.setFilters(
      tierFilter: state.activeTierFilter,
      accessibleOnly: next,
    );
    emit(state.copyWith(accessibleOnly: next));
  }

  void toggleSightlineBeams() {
    final next = !state.showSightlineBeams;
    renderStore.setSightlineState(
      focusIndex: state.focusedSightline?.seat.index,
      showBeams: next,
    );
    emit(state.copyWith(showSightlineBeams: next));
  }

  Seat? inspectSightlineForSeat(int seatIndex) {
    final venue = renderStore.venue;
    if (venue == null ||
        seatIndex < 0 ||
        seatIndex >= renderStore.seats.length) {
      return null;
    }
    final seat = renderStore.seats[seatIndex];
    final sightline = _computeSightlineUseCase(seat, venue.stage);
    renderStore.setSightlineState(
      focusIndex: seatIndex,
      showBeams: state.showSightlineBeams,
    );
    emit(state.copyWith(focusedSightline: sightline));
    return seat;
  }

  Seat? cycleSelectedSightline() {
    if (!state.canCycleSightline) return null;
    final currentIdx = state.focusedSightline?.seat.index;
    final pos = state.selectedSeats.indexWhere((s) => s.index == currentIdx);
    final nextSeat =
        state.selectedSeats[(pos + 1) % state.selectedSeats.length];
    return inspectSightlineForSeat(nextSeat.index);
  }

  void closeSightlinePreview() {
    if (state.focusedSightline == null) return;
    renderStore.setSightlineState(
      focusIndex: null,
      showBeams: state.showSightlineBeams,
    );
    emit(state.copyWith(clearSightline: true));
  }

  /// Computes bounding rect in 1200×760 venue space for zone quick-navigation.
  Rect? boundsForZonePrefix(String prefix) {
    final venue = renderStore.venue;
    if (venue == null) return null;
    final matching =
        venue.sections.where((s) => s.id.startsWith(prefix)).toList();
    if (matching.isEmpty) return null;
    var union = matching.first.bounds;
    for (final s in matching.skip(1)) {
      union = union.expandToInclude(s.bounds);
    }
    return union;
  }

  /// Computes bounding rect covering a picked contiguous block for camera focus.
  Rect boundsForSeats(List<Seat> seats) {
    final minX = seats.first.x;
    final maxX = seats.last.x;
    final y = seats.first.y;
    return Rect.fromLTRB(minX - 24, y - 24, maxX + 24, y + 24);
  }

  /// Computes camera focus rect for a conflict (spanning lost & replacement seat).
  Rect? conflictFocusRect(SeatConflictAlert conflict) {
    final repl = conflict.suggestion?.replacementSeat;
    if (repl == null) return null;
    return Rect.fromPoints(
      Offset(conflict.lostSeat.x, conflict.lostSeat.y),
      Offset(repl.x, repl.y),
    ).inflate(30);
  }

  void toggleLiveDemand() => _bookingCubit.toggleLiveDemand();

  bool simulateConflictOnSelection() =>
      _bookingCubit.simulateConflictOnSelection();

  Seat? acceptConflictRecovery() => _bookingCubit.acceptConflictRecovery();

  void dismissConflict() => _bookingCubit.dismissConflict();

  void clearStatusMessage() {
    _bookingCubit.clearStatusMessage();
    if (state.statusMessage != null) {
      emit(state.copyWith(clearStatusMessage: true));
    }
  }

  void _syncSightlineAfterSelectionChange({
    required int seatIndex,
    required SeatTapOutcome outcome,
  }) {
    final current = state.focusedSightline;
    final venue = renderStore.venue;
    if (current == null || venue == null) return;

    if (outcome == SeatTapOutcome.selected &&
        seatIndex >= 0 &&
        seatIndex < renderStore.seats.length) {
      final updated = _computeSightlineUseCase(
        renderStore.seats[seatIndex],
        venue.stage,
      );
      renderStore.setSightlineState(
        focusIndex: seatIndex,
        showBeams: state.showSightlineBeams,
      );
      emit(state.copyWith(focusedSightline: updated));
    } else if (outcome == SeatTapOutcome.deselected &&
        current.seat.index == seatIndex) {
      final remaining = _bookingCubit.state.selectedSeats;
      if (remaining.isNotEmpty) {
        final updated = _computeSightlineUseCase(remaining.last, venue.stage);
        renderStore.setSightlineState(
          focusIndex: remaining.last.index,
          showBeams: state.showSightlineBeams,
        );
        emit(state.copyWith(focusedSightline: updated));
      } else {
        closeSightlinePreview();
      }
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    renderStore.setFilters(tierFilter: null, accessibleOnly: false);
    renderStore.setSightlineState(focusIndex: null, showBeams: true);
    return super.close();
  }
}
