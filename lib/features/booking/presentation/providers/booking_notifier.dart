import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stageseat/features/booking/presentation/providers/booking_state.dart';
import 'package:stageseat/features/booking/presentation/providers/seat_render_store.dart';
import 'package:stageseat/features/venue/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/features/venue/domain/entities/booking_ticket.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';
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

class BookingNotifier extends StateNotifier<BookingState> {
  BookingNotifier({
    required VenueRepository repository,
    required SeatRenderStore renderStore,
    required LiveDemandSimulator demandSimulator,
    PricingCalculator pricingCalculator = const PricingCalculator(),
    SeatRecoveryService recoveryService = const SeatRecoveryService(),
    SightlineCalculator sightlineCalculator = const SightlineCalculator(),
    AdjacentSeatFinder adjacentSeatFinder = const AdjacentSeatFinder(),
    math.Random? random,
    bool autoLoad = true,
    bool autoStartLiveDemand = true,
  })  : _repository = repository,
        _renderStore = renderStore,
        _demandSimulator = demandSimulator,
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
    if (autoLoad) {
      loadVenue();
    }
  }

  final VenueRepository _repository;
  final SeatRenderStore _renderStore;
  final LiveDemandSimulator _demandSimulator;
  final PricingCalculator _pricingCalculator;
  final SeatRecoveryService _recoveryService;
  final SightlineCalculator _sightlineCalculator;
  final AdjacentSeatFinder _adjacentSeatFinder;
  final math.Random _random;
  final bool _autoStartLiveDemand;

  SeatRenderStore get renderStore => _renderStore;

  Future<void> loadVenue() async {
    final venue = await _repository.loadVenue();
    if (!mounted) return;
    initializeWithVenue(venue);
  }

  /// Synchronously seeds the notifier with a parsed [Venue] (useful for tests
  /// and preloaded snapshots).
  void initializeWithVenue(Venue venue) {
    _renderStore.initialize(venue);
    state = state.copyWith(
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
    );

    if (_autoStartLiveDemand) {
      _demandSimulator.start(_onLiveDemandTick);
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
      state = state.copyWith(
        statusMessage: currentStatus == SeatStatus.sold
            ? '${seat.shortLabel} is already sold'
            : '${seat.shortLabel} is reserved by venue',
      );
      return SeatTapOutcome.unavailable;
    }

    if (currentSelected.length >= state.maxSeats) {
      state = state.copyWith(
        limitReachedCount: state.limitReachedCount + 1,
        statusMessage: 'Maximum ${state.maxSeats} seats per order',
      );
      return SeatTapOutcome.limitReached;
    }

    currentSelected.add(seat);
    _commitSelection(currentSelected, poppedSeatIndex: seatIndex, added: true);

    // If user manually picks the suggested recovery seat, resolve the conflict cleanly.
    if (state.activeConflict?.suggestion?.replacementSeat.index == seatIndex) {
      dismissConflict();
    }

    return SeatTapOutcome.selected;
  }

  void removeSelectedSeat(int seatIndex) {
    final updated =
        state.selectedSeats.where((s) => s.index != seatIndex).toList(growable: false);
    if (updated.length == state.selectedSeats.length) return;
    _commitSelection(updated, poppedSeatIndex: seatIndex, added: false);
  }

  void clearSelection() {
    if (state.selectedSeats.isEmpty) return;
    _commitSelection(const []);
    dismissConflict();
  }

  /// Selects the best contiguous block of [partySize] seats together.
  /// Returns the selected seats so the viewport can fly smoothly to them.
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
      state = state.copyWith(
        statusMessage: 'No $clampedSize adjacent seats found in this filter',
      );
      return const [];
    }

    dismissConflict();
    _commitSelection(block, poppedSeatIndex: block.first.index, added: true);
    state = state.copyWith(
      statusMessage: 'Found $clampedSize together in ${block.first.section} · Row ${block.first.row}',
    );
    return block;
  }

  void setTierFilter(SeatTier? tier) {
    final next = state.activeTierFilter == tier ? null : tier;
    _renderStore.setFilters(tierFilter: next);
    state = next == null
        ? state.copyWith(clearTierFilter: true)
        : state.copyWith(activeTierFilter: next);
  }

  void toggleAccessibleOnly() {
    final next = !state.accessibleOnly;
    _renderStore.setFilters(tierFilter: state.activeTierFilter, accessibleOnly: next);
    state = state.copyWith(accessibleOnly: next);
  }

  void toggleSightlineBeams() {
    final next = !state.showSightlineBeams;
    _renderStore.setSightlineState(
      focusIndex: state.focusedSightline?.seat.index,
      showBeams: next,
    );
    state = state.copyWith(showSightlineBeams: next);
  }

  /// Opens or updates the Live Stage Sightline Preview for [seatIndex].
  void inspectSightlineForSeat(int seatIndex) {
    final venue = _renderStore.venue;
    if (venue == null || seatIndex < 0 || seatIndex >= _renderStore.seats.length) {
      return;
    }
    final seat = _renderStore.seats[seatIndex];
    final sightline = _sightlineCalculator.compute(seat, venue.stage);
    _renderStore.setSightlineState(
      focusIndex: seatIndex,
      showBeams: state.showSightlineBeams,
    );
    state = state.copyWith(focusedSightline: sightline);
  }

  void closeSightlinePreview() {
    _renderStore.setSightlineState(
      focusIndex: null,
      showBeams: state.showSightlineBeams,
    );
    state = state.copyWith(clearSightline: true);
  }

  void toggleLiveDemand() {
    if (state.liveDemandActive) {
      _demandSimulator.pause();
      state = state.copyWith(liveDemandActive: false);
    } else {
      _demandSimulator.start(_onLiveDemandTick);
      state = state.copyWith(liveDemandActive: true);
    }
  }

  /// Processes a single live-demand purchase of [seatIndex].
  /// Exposed publicly so unit tests and the live-demand conflict test trigger
  /// can exercise exact conflict scenarios deterministically.
  void handleExternalSeatSold(int seatIndex) {
    if (!state.isVenueLoaded ||
        seatIndex < 0 ||
        seatIndex >= _renderStore.seats.length) {
      return;
    }
    if (_renderStore.statuses[seatIndex] != SeatStatus.available) return;

    final wasSelected = state.selectedSeats.any((s) => s.index == seatIndex);
    _renderStore.markSold(seatIndex, isConflict: wasSelected);

    if (!wasSelected) {
      // Check if an active recovery suggestion was itself just sold — recompute silently!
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
          lostSeat: updatedConflict.lostSeat,
          suggestion: recomputed,
          occurredAt: updatedConflict.occurredAt,
        );
        _renderStore.setConflictHighlight(
          lostIndex: updatedConflict.lostSeat.index,
          replacementIndex: recomputed?.replacementSeat.index,
        );
      }

      state = state.copyWith(
        availableCount: _renderStore.availableCount,
        recentSalesCount: state.recentSalesCount + 1,
        activeConflict: updatedConflict,
      );
      return;
    }

    // Conflict: another buyer snatched one of the user's selected seats!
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

    state = state.copyWith(
      availableCount: _renderStore.availableCount,
      recentSalesCount: state.recentSalesCount + 1,
      selectedSeats: remaining,
      pricing: pricing,
      activeConflict: SeatConflictAlert(
        lostSeat: lostSeat,
        suggestion: suggestion,
        occurredAt: DateTime.now(),
      ),
      clearSightline: state.focusedSightline?.seat.index == seatIndex,
    );
  }

  /// Helper for demoing/verifying conflict recovery on demand: sells the most
  /// recently selected seat via the exact same conflict pipeline.
  bool simulateConflictOnSelection() {
    if (state.selectedSeats.isEmpty) return false;
    final target = state.selectedSeats.last;
    handleExternalSeatSold(target.index);
    return true;
  }

  /// Accepts the smart replacement seat in 1 tap. Returns the newly added seat
  /// (so the viewport can pan smoothly to it), or `null` if none available.
  Seat? acceptConflictRecovery() {
    final conflict = state.activeConflict;
    if (conflict == null) return null;

    var replacement = conflict.suggestion?.replacementSeat;
    // Double-check replacement wasn't sold milliseconds ago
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

    dismissConflict();
    if (replacement == null) {
      state = state.copyWith(statusMessage: 'No replacement seats remain available');
      return null;
    }

    if (state.selectedSeats.length >= state.maxSeats) return null;
    final updated = [...state.selectedSeats, replacement];
    _commitSelection(updated, poppedSeatIndex: replacement.index, added: true);
    state = state.copyWith(
      statusMessage: 'Swapped to ${replacement.shortLabel}',
    );
    return replacement;
  }

  void dismissConflict() {
    if (state.activeConflict == null && _renderStore.conflictLostIndex == null) {
      return;
    }
    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);
    state = state.copyWith(clearConflict: true);
  }

  void clearStatusMessage() {
    if (state.statusMessage != null) {
      state = state.copyWith(clearStatusMessage: true);
    }
  }

  /// Confirms the user's booking, marks all selected seats permanently sold,
  /// clears selection, and generates a concert pass [BookingTicket].
  BookingTicket? confirmBooking({
    required String attendeeName,
    required String attendeeEmail,
  }) {
    if (state.selectedSeats.isEmpty) return null;

    // Verify all selected seats are still available right before commit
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

    final code = _generateBookingCode(confirmedSeats);
    final ticket = BookingTicket(
      bookingCode: code,
      confirmedAt: DateTime.now(),
      attendeeName: attendeeName.trim().isEmpty ? 'Concert Guest' : attendeeName.trim(),
      attendeeEmail: attendeeEmail.trim().isEmpty ? 'guest@stageseat.app' : attendeeEmail.trim(),
      eventName: state.meta.displayEventName,
      venueName: state.meta.displayVenueName,
      eventDate: state.meta.eventDate,
      seats: List.unmodifiable(confirmedSeats),
      pricing: pricing,
    );

    _renderStore.setSelectedIndices(const []);
    _renderStore.setConflictHighlight(lostIndex: null, replacementIndex: null);
    _renderStore.setSightlineState(focusIndex: null, showBeams: state.showSightlineBeams);

    state = state.copyWith(
      availableCount: _renderStore.availableCount,
      selectedSeats: const [],
      pricing: PricingSummary.empty,
      clearConflict: true,
      clearSightline: true,
      clearStatusMessage: true,
      lastTicket: ticket,
    );

    return ticket;
  }

  void _onLiveDemandTick() {
    if (!mounted || !state.isVenueLoaded) return;
    final pickedIndex = _renderStore.pickRandomAvailableIndex(_random);
    if (pickedIndex == null) {
      _demandSimulator.pause();
      state = state.copyWith(liveDemandActive: false);
      return;
    }
    handleExternalSeatSold(pickedIndex);
  }

  void _commitSelection(
    List<Seat> nextSeats, {
    int? poppedSeatIndex,
    bool added = true,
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

    // Keep sightline synced if the user already has the preview open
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

    state = state.copyWith(
      selectedSeats: List.unmodifiable(nextSeats),
      pricing: pricing,
      focusedSightline: clearSightline ? null : nextSightline,
      clearSightline: clearSightline,
      clearStatusMessage: true,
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
  void dispose() {
    _demandSimulator.dispose();
    super.dispose();
  }
}
