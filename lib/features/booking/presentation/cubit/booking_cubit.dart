import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_state.dart';
import 'package:stageseat/features/booking/presentation/cubit/seat_render_store.dart';
import 'package:stageseat/features/venue/domain/entities/booking_ticket.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';
import 'package:stageseat/features/venue/domain/repositories/live_demand_source.dart';
import 'package:stageseat/features/venue/domain/repositories/venue_repository.dart';
import 'package:stageseat/features/venue/domain/services/adjacent_seat_finder.dart';
import 'package:stageseat/features/venue/domain/services/pricing_calculator.dart';
import 'package:stageseat/features/venue/domain/services/seat_recovery_service.dart';
import 'package:stageseat/features/venue/domain/services/sightline_calculator.dart';

enum SeatTapOutcome {
  selected,
  deselected,
  limitReached,
  unavailable,
  notReady,
}

/// Core Cubit orchestrating venue loading, seat selection, live-demand Stream
/// updates, empathetic conflict recovery, sightline preview, and booking confirmation.
class BookingCubit extends Cubit<BookingState> {
  BookingCubit({
    required VenueRepository repository,
    required SeatRenderStore renderStore,
    required LiveDemandSource demandSource,
    PricingCalculator pricingCalculator = const PricingCalculator(),
    SeatRecoveryService recoveryService = const SeatRecoveryService(),
    SightlineCalculator sightlineCalculator = const SightlineCalculator(),
    AdjacentSeatFinder adjacentSeatFinder = const AdjacentSeatFinder(),
    math.Random? random,
    bool autoLoad = true,
    bool autoStartLiveDemand = true,
  })  : _repository = repository,
        _renderStore = renderStore,
        _demandSource = demandSource,
        _pricingCalculator = pricingCalculator,
        _recoveryService = recoveryService,
        _sightlineCalculator = sightlineCalculator,
        _adjacentSeatFinder = adjacentSeatFinder,
        _random = random ?? math.Random(),
        _autoStartLiveDemand = autoStartLiveDemand,
        super(
          BookingState(
            isVenueLoaded: false,
            meta: repository.initialMeta,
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

  final VenueRepository _repository;
  final SeatRenderStore _renderStore;
  final LiveDemandSource _demandSource;
  final PricingCalculator _pricingCalculator;
  final SeatRecoveryService _recoveryService;
  final SightlineCalculator _sightlineCalculator;
  final AdjacentSeatFinder _adjacentSeatFinder;
  final math.Random _random;
  final bool _autoStartLiveDemand;

  StreamSubscription<int?>? _demandSub;
  int _conflictSeq = 0;

  SeatRenderStore get renderStore => _renderStore;

  Future<void> loadVenue() async {
    final venue = await _repository.loadVenue();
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
        clearSightline: true,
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

  /// Selects the best contiguous block of [partySize] seats together.
  List<Seat> pickBestSeatsTogether(int partySize, {SeatTier? tier}) {
    final venue = _renderStore.venue;
    if (venue == null) return const [];
    final clampedSize = partySize.clamp(1, state.maxSeats);
    final block = _adjacentSeatFinder.findBestContiguous(
      allSeats: _renderStore.seats,
      statuses: _renderStore.statuses,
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

    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);
    _commitSelection(
      block,
      poppedSeatIndex: block.first.index,
      added: true,
      clearConflict: true,
      statusMessage:
          'Found $clampedSize together in ${block.first.section} · Row ${block.first.row}',
    );
    return block;
  }

  void setTierFilter(SeatTier? tier) {
    final next = state.activeTierFilter == tier ? null : tier;
    _renderStore.setFilters(tierFilter: next);
    emit(
      next == null
          ? state.copyWith(clearTierFilter: true)
          : state.copyWith(activeTierFilter: next),
    );
  }

  void toggleAccessibleOnly() {
    final next = !state.accessibleOnly;
    _renderStore.setFilters(
      tierFilter: state.activeTierFilter,
      accessibleOnly: next,
    );
    emit(state.copyWith(accessibleOnly: next));
  }

  void toggleSightlineBeams() {
    final next = !state.showSightlineBeams;
    _renderStore.setSightlineState(
      focusIndex: state.focusedSightline?.seat.index,
      showBeams: next,
    );
    emit(state.copyWith(showSightlineBeams: next));
  }

  void inspectSightlineForSeat(int seatIndex) {
    final venue = _renderStore.venue;
    if (venue == null ||
        seatIndex < 0 ||
        seatIndex >= _renderStore.seats.length) {
      return;
    }
    final seat = _renderStore.seats[seatIndex];
    final sightline = _sightlineCalculator.compute(seat, venue.stage);
    _renderStore.setSightlineState(
      focusIndex: seatIndex,
      showBeams: state.showSightlineBeams,
    );
    emit(state.copyWith(focusedSightline: sightline));
  }

  void closeSightlinePreview() {
    _renderStore.setSightlineState(
      focusIndex: null,
      showBeams: state.showSightlineBeams,
    );
    emit(state.copyWith(clearSightline: true));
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
    // Guard: ignore mutations for seats already sold/confirmed/blocked.
    if (_renderStore.statuses[seatIndex] != SeatStatus.available) return;

    final wasSelected = state.selectedSeats.any((s) => s.index == seatIndex);
    _renderStore.markSold(seatIndex, isConflict: wasSelected);

    if (!wasSelected) {
      var updatedConflict = state.activeConflict;
      if (updatedConflict?.suggestion?.replacementSeat.index == seatIndex) {
        final recomputed = _recoveryService.findBestReplacement(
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

    final suggestion = _recoveryService.findBestReplacement(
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

    final pricing = _pricingCalculator.calculate(
      selectedSeats: remaining,
      priceByTier: state.priceByTier,
    );

    // Single atomic emit: remove stolen seat + publish conflict notice together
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
        clearSightline: state.focusedSightline?.seat.index == seatIndex,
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
      final fresh = _recoveryService.findBestReplacement(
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

    final pricing = _pricingCalculator.calculate(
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
    _renderStore.setSightlineState(
      focusIndex: null,
      showBeams: state.showSightlineBeams,
    );

    emit(
      state.copyWith(
        availableCount: _renderStore.availableCount,
        selectedSeats: const [],
        pricing: PricingSummary.empty,
        clearConflict: true,
        clearSightline: true,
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

    final pricing = _pricingCalculator.calculate(
      selectedSeats: nextSeats,
      priceByTier: state.priceByTier,
    );

    var nextSightline = state.focusedSightline;
    var clearSightline = false;
    if (nextSightline != null) {
      if (added && poppedSeatIndex != null && _renderStore.venue != null) {
        nextSightline = _sightlineCalculator.compute(
          _renderStore.seats[poppedSeatIndex],
          _renderStore.venue!.stage,
        );
        _renderStore.setSightlineState(
          focusIndex: poppedSeatIndex,
          showBeams: state.showSightlineBeams,
        );
      } else if (!added && nextSightline.seat.index == poppedSeatIndex) {
        if (nextSeats.isNotEmpty && _renderStore.venue != null) {
          nextSightline = _sightlineCalculator.compute(
            nextSeats.last,
            _renderStore.venue!.stage,
          );
          _renderStore.setSightlineState(
            focusIndex: nextSeats.last.index,
            showBeams: state.showSightlineBeams,
          );
        } else {
          clearSightline = true;
          _renderStore.setSightlineState(
            focusIndex: null,
            showBeams: state.showSightlineBeams,
          );
        }
      }
    }

    emit(
      state.copyWith(
        selectedSeats: List.unmodifiable(nextSeats),
        pricing: pricing,
        focusedSightline: clearSightline ? null : nextSightline,
        clearSightline: clearSightline,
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
