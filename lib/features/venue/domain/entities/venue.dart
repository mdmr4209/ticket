import 'dart:ui';
import 'package:equatable/equatable.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

class VenueMeta extends Equatable {
  const VenueMeta({
    required this.eventName,
    required this.venueName,
    required this.eventDate,
    required this.currency,
    required this.maxSeatsPerOrder,
  });

  final String eventName;
  final String venueName;
  final DateTime eventDate;
  final String currency;
  final int maxSeatsPerOrder;

  /// Clean display titles (stripping "(fictional)" suffix for polished UI).
  String get displayEventName =>
      eventName.replaceAll(RegExp(r'\s*\(fictional\)\s*', caseSensitive: false), '').trim();

  String get displayVenueName =>
      venueName.replaceAll(RegExp(r'\s*\(fictional\)\s*', caseSensitive: false), '').trim();

  @override
  List<Object?> get props => [eventName, venueName, eventDate, currency, maxSeatsPerOrder];
}

class StageBounds extends Equatable {
  const StageBounds({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;

  double get centerX => x + width / 2;
  double get frontY => y + height;
  Rect get rect => Rect.fromLTWH(x, y, width, height);

  @override
  List<Object?> get props => [x, y, width, height];
}

class SectionLayout extends Equatable {
  const SectionLayout({
    required this.id,
    required this.displayName,
    required this.bounds,
    required this.primaryTier,
    required this.seatCount,
    required this.rowCount,
  });

  final String id;
  final String displayName;
  final Rect bounds;
  final SeatTier primaryTier;
  final int seatCount;
  final int rowCount;

  Offset get center => bounds.center;

  @override
  List<Object?> get props => [id, displayName, bounds, primaryTier, seatCount, rowCount];
}

class Venue extends Equatable {
  const Venue({
    required this.meta,
    required this.priceByTier,
    required this.stage,
    required this.seats,
    required this.sections,
    this.canvasWidth = 1200,
    this.canvasHeight = 760,
  });

  final VenueMeta meta;
  final Map<SeatTier, int> priceByTier;
  final StageBounds stage;
  final List<Seat> seats;
  final List<SectionLayout> sections;
  final double canvasWidth;
  final double canvasHeight;

  int priceFor(SeatTier tier) => priceByTier[tier] ?? 0;

  @override
  List<Object?> get props => [meta, priceByTier, stage, seats, sections, canvasWidth, canvasHeight];
}
