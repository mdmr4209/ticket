import 'package:equatable/equatable.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/venue.dart';

/// Page-specific state and availability conditions for [EventScreen].
class EventState extends Equatable {
  const EventState({
    required this.isVenueLoaded,
    required this.meta,
    required this.priceByTier,
    required this.availableCount,
    required this.totalSeatCount,
    required this.liveDemandActive,
  });

  final bool isVenueLoaded;
  final VenueMeta meta;
  final Map<SeatTier, int> priceByTier;
  final int availableCount;
  final int totalSeatCount;
  final bool liveDemandActive;

  bool get isSoldOut => availableCount <= 0;

  double get availabilityRatio =>
      totalSeatCount <= 0 ? 0.0 : availableCount / totalSeatCount;

  bool get isLowAvailability => !isSoldOut && availabilityRatio <= 0.20;

  bool get canBook => !isSoldOut;

  String get demandBadgeLabel {
    if (isSoldOut) return 'SOLD OUT · All $totalSeatCount seats claimed';
    if (isLowAvailability) {
      return 'SELLING FAST · $availableCount of $totalSeatCount seats left';
    }
    return 'LIVE DEMAND · $availableCount of $totalSeatCount seats open';
  }

  String get ctaLabel => isSoldOut
      ? 'Event Sold Out'
      : 'Select Your Seats (Up to ${meta.maxSeatsPerOrder})';

  EventState copyWith({
    bool? isVenueLoaded,
    VenueMeta? meta,
    Map<SeatTier, int>? priceByTier,
    int? availableCount,
    int? totalSeatCount,
    bool? liveDemandActive,
  }) {
    return EventState(
      isVenueLoaded: isVenueLoaded ?? this.isVenueLoaded,
      meta: meta ?? this.meta,
      priceByTier: priceByTier ?? this.priceByTier,
      availableCount: availableCount ?? this.availableCount,
      totalSeatCount: totalSeatCount ?? this.totalSeatCount,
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
        liveDemandActive,
      ];
}
