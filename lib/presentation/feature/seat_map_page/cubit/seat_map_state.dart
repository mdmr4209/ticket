import 'package:equatable/equatable.dart';
import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/stage_sightline.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/services/pricing_calculator.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_state.dart';

/// Feature state for [SeatMapScreen] combining interactive map filters,
/// sightline preview state, and projected live booking session state.
class SeatMapState extends Equatable {
  const SeatMapState({
    required this.isVenueLoaded,
    required this.meta,
    required this.priceByTier,
    required this.availableCount,
    required this.totalSeatCount,
    required this.recentSalesCount,
    required this.selectedSeats,
    required this.pricing,
    required this.liveDemandActive,
    this.activeTierFilter,
    this.accessibleOnly = false,
    this.activeConflict,
    this.focusedSightline,
    this.showSightlineBeams = true,
    this.limitReachedCount = 0,
    this.statusMessage,
  });

  final bool isVenueLoaded;
  final VenueMeta meta;
  final Map<SeatTier, int> priceByTier;
  final int availableCount;
  final int totalSeatCount;
  final int recentSalesCount;
  final List<Seat> selectedSeats;
  final PricingSummary pricing;
  final bool liveDemandActive;
  final SeatTier? activeTierFilter;
  final bool accessibleOnly;
  final SeatConflictAlert? activeConflict;
  final StageSightline? focusedSightline;
  final bool showSightlineBeams;
  final int limitReachedCount;
  final String? statusMessage;

  int get maxSeats => meta.maxSeatsPerOrder;
  int get selectedCount => selectedSeats.length;
  bool get hasSelection => selectedSeats.isNotEmpty;
  bool get isAtSeatLimit => selectedSeats.length >= maxSeats;
  bool get hasActiveConflict => activeConflict != null;
  bool get isFiltered => activeTierFilter != null || accessibleOnly;
  bool get canCycleSightline => selectedSeats.length > 1;
  bool get canProceedToCheckout => hasSelection;
  Seat? get lastSelectedSeat =>
      selectedSeats.isEmpty ? null : selectedSeats.last;

  SeatMapState copyWith({
    bool? isVenueLoaded,
    VenueMeta? meta,
    Map<SeatTier, int>? priceByTier,
    int? availableCount,
    int? totalSeatCount,
    int? recentSalesCount,
    List<Seat>? selectedSeats,
    PricingSummary? pricing,
    bool? liveDemandActive,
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
  }) {
    return SeatMapState(
      isVenueLoaded: isVenueLoaded ?? this.isVenueLoaded,
      meta: meta ?? this.meta,
      priceByTier: priceByTier ?? this.priceByTier,
      availableCount: availableCount ?? this.availableCount,
      totalSeatCount: totalSeatCount ?? this.totalSeatCount,
      recentSalesCount: recentSalesCount ?? this.recentSalesCount,
      selectedSeats: selectedSeats ?? this.selectedSeats,
      pricing: pricing ?? this.pricing,
      liveDemandActive: liveDemandActive ?? this.liveDemandActive,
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
        liveDemandActive,
        activeTierFilter,
        accessibleOnly,
        activeConflict,
        focusedSightline,
        showSightlineBeams,
        limitReachedCount,
        statusMessage,
      ];
}
