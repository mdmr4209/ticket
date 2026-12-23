import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stageseat/domain/entities/booking_ticket.dart';
import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_status.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/repositories/live_demand_source.dart';
import 'package:stageseat/domain/services/pricing_calculator.dart';
import 'package:stageseat/domain/services/seat_recovery_service.dart';
import 'package:stageseat/domain/use_cases/calculate_pricing_use_case.dart';
import 'package:stageseat/domain/use_cases/find_replacement_seat_use_case.dart';
import 'package:stageseat/domain/use_cases/load_venue_use_case.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_state.dart';
import 'package:stageseat/presentation/feature/booking/cubit/seat_render_store.dart';

enum SeatTapOutcome {
  selected,
  deselected,
  limitReached,
  unavailable,
  notReady,
}

/// Shared booking session Cubit orchestrating venue loading, live-demand Stream
/// seat mutations, selected seat inventory, pricing, atomic conflict recovery,
/// and booking confirmation across all feature pages.
class BookingCubit extends Cubit<BookingState> {
  BookingCubit({
    required LoadVenueUseCase loadVenueUseCase,
    required SeatRenderStore renderStore,
    required LiveDemandSource demandSource,
    CalculatePricingUseCase calculatePricingUseCase =
        const CalculatePricingUseCase(PricingCalculator()),
    FindReplacementSeatUseCase findReplacementSeatUseCase =
        const FindReplacementSeatUseCase(SeatRecoveryService()),
    math.Random? random,
    bool autoLoad = true,
    bool autoStartLiveDemand = true,
  })  : _loadVenueUseCase = loadVenueUseCase,
        _renderStore = renderStore,
        _demandSource = demandSource,
        _calculatePricingUseCase = calculatePricingUseCase,
        _findReplacementSeatUseCase = findReplacementSeatUseCase,
        _random = random ?? math.Random(),
        _autoStartLiveDemand = autoStartLiveDemand,
        super(
          BookingState(
            isVenueLoaded: false,
            meta: loadVenueUseCase.initialMeta,
            priceByTier: const {
              SeatTier.platinum: 8000,
              SeatTier.gold: 5000,
              SeatTier.silver: 3000,
              SeatTier.bronze: 1500,
            },
            availableCount: 1508,
            totalSeatCount: 2880,
            recentSalesCount: 0,
            selectedSeats: const [],
            pricing: PricingSummary.empty,
            liveDemandActive: autoStartLiveDemand,
          ),
        ) {
    _demandSub = _demandSource.stream.listen(_onLiveDemandEvent);
    if (autoLoad) {
      loadVenue();
    }
  }

  final LoadVenueUseCase _loadVenueUseCase;
  final SeatRenderStore _renderStore;
  final LiveDemandSource _demandSource;
  final CalculatePricingUseCase _calculatePricingUseCase;
  final FindReplacementSeatUseCase _findReplacementSeatUseCase;
  final math.Random _random;
  final bool _autoStartLiveDemand;

  StreamSubscription<int?>? _demandSub;
  int _conflictSeq = 0;

  SeatRenderStore get renderStore => _renderStore;

  Future<void> loadVenue() async {
    final venue = await _loadVenueUseCase();
    if (isClosed) return;
    initializeWithVenue(venue);
  }

  /// Synchronously seeds the Cubit with a parsed [Venue] (also used in tests).
  void initializeWithVenue(Venue venue) {
    _renderStore.initialize(venue);
    emit(
      state.copyWith(
        isVenueLoaded: true,
        meta: venue.meta,
        priceByTier: venue.priceByTier,
        availableCount: _renderStore.availableCount,
        totalSeatCount: venue.seats.length,
        selectedSeats: const [],
        pricing: PricingSummary.empty,
        clearConflict: true,
        clearStatusMessage: true,
      ),
    );

    if (_autoStartLiveDemand) {
      _demandSource.start();
    }
  }

  /// Toggles selection of a seat by its flat array [seatIndex].
  SeatTapOutcome toggleSeatByIndex(int seatIndex) {
    if (!state.isVenueLoaded ||
        seatIndex < 0 ||
        seatIndex >= _renderStore.seats.length) {
      return SeatTapOutcome.notReady;
    }

    final seat = _renderStore.seats[seatIndex];
    final currentStatus = _renderStore.statuses[seatIndex];
    final currentSelected = List<Seat>.from(state.selectedSeats);
    final existingPos = currentSelected.indexWhere((s) => s.index == seatIndex);

    if (existingPos >= 0) {
      currentSelected.removeAt(existingPos);
      _commitSelection(currentSelected, poppedSeatIndex: seatIndex, added: false);
      return SeatTapOutcome.deselected;
    }

    if (currentStatus != SeatStatus.available) {
      emit(
        state.copyWith(
          statusMessage: currentStatus == SeatStatus.sold
              ? '${seat.shortLabel} is already sold'
              : '${seat.shortLabel} is reserved by venue',
        ),
      );
      return SeatTapOutcome.unavailable;
    }

    if (currentSelected.length >= state.maxSeats) {
      emit(
        state.copyWith(
          limitReachedCount: state.limitReachedCount + 1,
          statusMessage: 'Maximum ${state.maxSeats} seats per order',
        ),
      );
      return SeatTapOutcome.limitReached;
    }

    currentSelected.add(seat);
    final resolvedSuggestedConflict =
        state.activeConflict?.suggestion?.replacementSeat.index == seatIndex;
    if (resolvedSuggestedConflict) {
      _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);
    }
    _commitSelection(
      currentSelected,
      poppedSeatIndex: seatIndex,
      added: true,
      clearConflict: resolvedSuggestedConflict,
    );
    return SeatTapOutcome.selected;
  }

  /// Replaces the entire selection atomically (used by SeatMap Quick Pick).
  void replaceSelection(List<Seat> seats, {String? statusMessage}) {
    final bounded = seats.take(state.maxSeats).toList(growable: false);
    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);
    _commitSelection(
      bounded,
      poppedSeatIndex: bounded.isEmpty ? null : bounded.first.index,
      added: bounded.isNotEmpty,
      clearConflict: true,
      statusMessage: statusMessage,
    );
  }

  void removeSelectedSeat(int seatIndex) {
    final updated = state.selectedSeats
        .where((s) => s.index != seatIndex)
        .toList(growable: false);
    if (updated.length == state.selectedSeats.length) return;
    _commitSelection(updated, poppedSeatIndex: seatIndex, added: false);
  }

  void clearSelection() {
    if (state.selectedSeats.isEmpty) return;
    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);
    _commitSelection(const [], clearConflict: true);
  }

  void toggleLiveDemand() {
    if (state.liveDemandActive) {
      _demandSource.pause();
      emit(state.copyWith(liveDemandActive: false));
    } else {
      _demandSource.start();
      emit(state.copyWith(liveDemandActive: true));
    }
  }

  /// Processes a single external purchase of [seatIndex] atomically so the map
  /// and conflict banner never disagree for a frame.
  void handleExternalSeatSold(int seatIndex) {
    if (isClosed ||
        !state.isVenueLoaded ||
        seatIndex < 0 ||
        seatIndex >= _renderStore.seats.length) {
      return;
    }
    if (_renderStore.statuses[seatIndex] != SeatStatus.available) return;

    final wasSelected = state.selectedSeats.any((s) => s.index == seatIndex);
    _renderStore.markSold(seatIndex, isConflict: wasSelected);

    if (!wasSelected) {
      var updatedConflict = state.activeConflict;
      if (updatedConflict?.suggestion?.replacementSeat.index == seatIndex) {
        final recomputed = _findReplacementSeatUseCase(
          lostSeat: updatedConflict!.lostSeat,
          allSeats: _renderStore.seats,
          statuses: _renderStore.statuses,
          remainingSelectedIndices: _renderStore.selectedIndices,
          priceByTier: state.priceByTier,
        );
        updatedConflict = SeatConflictAlert(
          eventId: updatedConflict.eventId,
          lostSeat: updatedConflict.lostSeat,
          suggestion: recomputed,
        );
        _renderStore.setConflictHighlight(
          lostIndex: updatedConflict.lostSeat.index,
          replacementIndex: recomputed?.replacementSeat.index,
        );
      }

      emit(
        state.copyWith(
          availableCount: _renderStore.availableCount,
          recentSalesCount: state.recentSalesCount + 1,
          activeConflict: updatedConflict,
        ),
      );
      return;
    }

    // Conflict: another buyer purchased one of the user's selected seats!
    final lostSeat = _renderStore.seats[seatIndex];
    final remaining = state.selectedSeats
        .where((s) => s.index != seatIndex)
        .toList(growable: false);
    final remainingIndices = remaining.map((s) => s.index).toSet();

    final suggestion = _findReplacementSeatUseCase(
      lostSeat: lostSeat,
      allSeats: _renderStore.seats,
      statuses: _renderStore.statuses,
      remainingSelectedIndices: remainingIndices,
      priceByTier: state.priceByTier,
    );

    _renderStore.setSelectedIndices(remainingIndices);
    _renderStore.setConflictHighlight(
      lostIndex: lostSeat.index,
      replacementIndex: suggestion?.replacementSeat.index,
    );

    final pricing = _calculatePricingUseCase(
      selectedSeats: remaining,
      priceByTier: state.priceByTier,
    );

    emit(
      state.copyWith(
        availableCount: _renderStore.availableCount,
        recentSalesCount: state.recentSalesCount + 1,
        selectedSeats: remaining,
        pricing: pricing,
        activeConflict: SeatConflictAlert(
          eventId: ++_conflictSeq,
          lostSeat: lostSeat,
          suggestion: suggestion,
        ),
      ),
    );
  }

  /// Demo/verification helper: runs the exact conflict pipeline on the latest
  /// selected seat.
  bool simulateConflictOnSelection() {
    if (state.selectedSeats.isEmpty) return false;
    handleExternalSeatSold(state.selectedSeats.last.index);
    return true;
  }

  /// Accepts the smart replacement seat in 1 tap (re-validating availability).
  Seat? acceptConflictRecovery() {
    final conflict = state.activeConflict;
    if (conflict == null) return null;

    var replacement = conflict.suggestion?.replacementSeat;
    if (replacement == null ||
        _renderStore.statuses[replacement.index] != SeatStatus.available) {
      final fresh = _findReplacementSeatUseCase(
        lostSeat: conflict.lostSeat,
        allSeats: _renderStore.seats,
        statuses: _renderStore.statuses,
        remainingSelectedIndices: _renderStore.selectedIndices,
        priceByTier: state.priceByTier,
      );
      replacement = fresh?.replacementSeat;
    }

    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);

    if (replacement == null) {
      emit(
        state.copyWith(
          clearConflict: true,
          statusMessage: 'No replacement seats remain available',
        ),
      );
      return null;
    }

    if (state.selectedSeats.length >= state.maxSeats) {
      emit(state.copyWith(clearConflict: true));
      return null;
    }

    final updated = [...state.selectedSeats, replacement];
    _commitSelection(
      updated,
      poppedSeatIndex: replacement.index,
      added: true,
      clearConflict: true,
      statusMessage: 'Swapped to ${replacement.shortLabel}',
    );
    return replacement;
  }

  void dismissConflict() {
    if (state.activeConflict == null && _renderStore.conflictLostIndex == null) {
      return;
    }
    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);
    emit(state.copyWith(clearConflict: true));
  }

  void clearStatusMessage() {
    if (state.statusMessage != null) {
      emit(state.copyWith(clearStatusMessage: true));
    }
  }

  /// Locks confirmed seats as sold and returns the generated [BookingTicket].
  BookingTicket? confirmBooking({
    required String attendeeName,
    required String attendeeEmail,
  }) {
    if (state.selectedSeats.isEmpty) return null;

    final confirmedSeats = <Seat>[];
    for (final seat in state.selectedSeats) {
      if (_renderStore.statuses[seat.index] == SeatStatus.available) {
        confirmedSeats.add(seat);
      }
    }
    if (confirmedSeats.isEmpty) return null;

    for (final seat in confirmedSeats) {
      _renderStore.markSold(seat.index, isConflict: false);
    }

    final pricing = _calculatePricingUseCase(
      selectedSeats: confirmedSeats,
      priceByTier: state.priceByTier,
    );

    final ticket = BookingTicket(
      bookingCode: _generateBookingCode(confirmedSeats),
      confirmedAt: DateTime.now(),
      attendeeName:
          attendeeName.trim().isEmpty ? 'Concert Guest' : attendeeName.trim(),
      attendeeEmail: attendeeEmail.trim().isEmpty
          ? 'guest@stageseat.app'
          : attendeeEmail.trim(),
      eventName: state.meta.displayEventName,
      venueName: state.meta.displayVenueName,
      eventDate: state.meta.eventDate,
      seats: List.unmodifiable(confirmedSeats),
      pricing: pricing,
    );

    _renderStore.setSelectedIndices(const []);
    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);

    emit(
      state.copyWith(
        availableCount: _renderStore.availableCount,
        selectedSeats: const [],
        pricing: PricingSummary.empty,
        clearConflict: true,
        clearStatusMessage: true,
        lastTicket: ticket,
      ),
    );

    return ticket;
  }

  void _onLiveDemandEvent(int? explicitSeatIndex) {
    if (isClosed || !state.isVenueLoaded || !state.liveDemandActive) return;
    final targetIndex =
        explicitSeatIndex ?? _renderStore.pickRandomAvailableIndex(_random);
    if (targetIndex == null) {
      _demandSource.pause();
      emit(state.copyWith(liveDemandActive: false));
      return;
    }
    handleExternalSeatSold(targetIndex);
  }

  void _commitSelection(
    List<Seat> nextSeats, {
    int? poppedSeatIndex,
    bool added = true,
    bool clearConflict = false,
    String? statusMessage,
  }) {
    final indices = nextSeats.map((s) => s.index).toSet();
    _renderStore.setSelectedIndices(
      indices,
      poppedSeatIndex: poppedSeatIndex,
      added: added,
    );

    final pricing = _calculatePricingUseCase(
      selectedSeats: nextSeats,
      priceByTier: state.priceByTier,
    );

    emit(
      state.copyWith(
        selectedSeats: List.unmodifiable(nextSeats),
        pricing: pricing,
        clearConflict: clearConflict,
        statusMessage: statusMessage,
        clearStatusMessage: statusMessage == null,
      ),
    );
  }

  String _generateBookingCode(List<Seat> seats) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    var seed = DateTime.now().millisecondsSinceEpoch;
    for (final seat in seats) {
      seed = (seed * 31 + seat.index + 7) & 0x7FFFFFFF;
    }
    final buf = StringBuffer('SS-');
    for (var i = 0; i < 6; i++) {
      buf.write(alphabet[(seed + i * 17) % alphabet.length]);
      seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
    }
    return buf.toString();
  }

  @override
  Future<void> close() async {
    await _demandSub?.cancel();
    await _demandSource.dispose();
    _renderStore.dispose();
    return super.close();
  }
}
