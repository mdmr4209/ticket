import 'package:equatable/equatable.dart';
import 'package:stageseat/features/venue/domain/entities/booking_ticket.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/stage_sightline.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';
import 'package:stageseat/features/venue/domain/services/pricing_calculator.dart';
import 'package:stageseat/features/venue/domain/services/seat_recovery_service.dart';

class SeatConflictAlert extends Equatable {
  const SeatConflictAlert({
    required this.eventId,
    required this.lostSeat,
    required this.suggestion,
  });

  /// Monotonic counter so BlocListener & AnimatedSwitcher always treat every
  /// conflict as distinct, even on rapid consecutive ticks or fast tests.
  final int eventId;
  final Seat lostSeat;
  final SeatRecoverySuggestion? suggestion;

  @override
  List<Object?> get props => [eventId, lostSeat, suggestion];
}

class BookingState extends Equatable {
  const BookingState({
    required this.isVenueLoaded,
    required this.meta,
    required this.priceByTier,
    required this.availableCount,
    required this.totalSeatCount,
    required this.recentSalesCount,
    required this.selectedSeats,
    required this.pricing,
    this.activeTierFilter,
    this.accessibleOnly = false,
    this.activeConflict,
    this.focusedSightline,
    this.showSightlineBeams = true,
    this.limitReachedCount = 0,
    this.statusMessage,
    this.lastTicket,
    this.liveDemandActive = true,
  });

  final bool isVenueLoaded;
  final VenueMeta meta;
  final Map<SeatTier, int> priceByTier;
  final int availableCount;
  final int totalSeatCount;
  final int recentSalesCount;
  final List<Seat> selectedSeats;
  final PricingSummary pricing;
  final SeatTier? activeTierFilter;
  final bool accessibleOnly;
  final SeatConflictAlert? activeConflict;
  final StageSightline? focusedSightline;
  final bool showSightlineBeams;
  final int limitReachedCount;
  final String? statusMessage;
  final BookingTicket? lastTicket;
  final bool liveDemandActive;

  int get maxSeats => meta.maxSeatsPerOrder;
  int get selectedCount => selectedSeats.length;
  bool get hasSelection => selectedSeats.isNotEmpty;
  bool get isAtSeatLimit => selectedSeats.length >= maxSeats;

  BookingState copyWith({
    bool? isVenueLoaded,
    VenueMeta? meta,
    Map<SeatTier, int>? priceByTier,
    int? availableCount,
    int? totalSeatCount,
    int? recentSalesCount,
    List<Seat>? selectedSeats,
    PricingSummary? pricing,
    SeatTier? activeTierFilter,
    bool clearTierFilter = false,
    bool? accessibleOnly,
    SeatConflictAlert? activeConflict,
    bool clearConflict = false,
    StageSightline? focusedSightline,
    bool clearSightline = false,
    bool? showSightlineBeams,
    int? limitReachedCount,
    String? statusMessage,
    bool clearStatusMessage = false,
    BookingTicket? lastTicket,
    bool? liveDemandActive,
  }) {
    return BookingState(
      isVenueLoaded: isVenueLoaded ?? this.isVenueLoaded,
      meta: meta ?? this.meta,
      priceByTier: priceByTier ?? this.priceByTier,
      availableCount: availableCount ?? this.availableCount,
      totalSeatCount: totalSeatCount ?? this.totalSeatCount,
      recentSalesCount: recentSalesCount ?? this.recentSalesCount,
      selectedSeats: selectedSeats ?? this.selectedSeats,
      pricing: pricing ?? this.pricing,
      activeTierFilter:
          clearTierFilter ? null : (activeTierFilter ?? this.activeTierFilter),
      accessibleOnly: accessibleOnly ?? this.accessibleOnly,
      activeConflict:
          clearConflict ? null : (activeConflict ?? this.activeConflict),
      focusedSightline: clearSightline
          ? null
          : (focusedSightline ?? this.focusedSightline),
      showSightlineBeams: showSightlineBeams ?? this.showSightlineBeams,
      limitReachedCount: limitReachedCount ?? this.limitReachedCount,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
      lastTicket: lastTicket ?? this.lastTicket,
      liveDemandActive: liveDemandActive ?? this.liveDemandActive,
    );
  }

  @override
  List<Object?> get props => [
        isVenueLoaded,
        meta,
        priceByTier,
        availableCount,
        totalSeatCount,
        recentSalesCount,
        selectedSeats,
        pricing,
        activeTierFilter,
        accessibleOnly,
        activeConflict,
        focusedSightline,
        showSightlineBeams,
        limitReachedCount,
        statusMessage,
        lastTicket,
        liveDemandActive,
      ];
}
