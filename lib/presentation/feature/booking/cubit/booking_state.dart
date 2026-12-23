import 'package:equatable/equatable.dart';
import 'package:stageseat/domain/entities/booking_ticket.dart';
import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/services/pricing_calculator.dart';
import 'package:stageseat/domain/services/seat_recovery_service.dart';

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

/// Shared cross-screen booking session state (live venue inventory, selected
/// seats, live pricing, active conflict alert, and last confirmed ticket).
///
/// Page-specific logic & UI state live in each feature's own Cubit:
/// - `EventCubit` (event availability conditions & booking entry)
/// - `SeatMapCubit` (tier/accessibility filters, sightline preview, Quick Pick)
/// - `CheckoutCubit` (form validation, inline conflict guard, submission flow)
/// - `TicketCubit` (pass saving, copy state, feedback)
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
    this.activeConflict,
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
  final SeatConflictAlert? activeConflict;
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
    SeatConflictAlert? activeConflict,
    bool clearConflict = false,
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
      activeConflict:
          clearConflict ? null : (activeConflict ?? this.activeConflict),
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
        activeConflict,
        limitReachedCount,
        statusMessage,
        lastTicket,
        liveDemandActive,
      ];
}
