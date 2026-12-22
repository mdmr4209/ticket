import 'dart:convert';
import 'dart:isolate';
import 'package:flutter/services.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

class LocalVenueDataSource {
  const LocalVenueDataSource({
    this.assetPath = 'assets/data/stageseat-venue.json',
  });

  final String assetPath;

  Future<Venue> loadVenue() async {
    final rawJson = await rootBundle.loadString(assetPath);
    // Parse 2,880 seats on a background isolate so UI frames stay completely flat.
    return Isolate.run(() => parseVenueJson(rawJson));
  }

  /// Pure synchronous parser (also used directly in unit/widget tests).
  static Venue parseVenueJson(String rawJson) {
    final root = jsonDecode(rawJson) as Map<String, dynamic>;
    final metaJson = root['meta'] as Map<String, dynamic>;
    final pricesJson = root['price_by_tier_bdt'] as Map<String, dynamic>;
    final stageJson = root['stage'] as Map<String, dynamic>;
    final seatsJson = root['seats'] as List<dynamic>;

    final meta = VenueMeta(
      eventName: metaJson['event'] as String,
      venueName: metaJson['venue'] as String,
      eventDate: DateTime.parse(metaJson['date'] as String),
      currency: metaJson['currency'] as String? ?? 'BDT',
      maxSeatsPerOrder: (metaJson['max_seats_per_order'] as num?)?.toInt() ?? 6,
    );

    final priceByTier = <SeatTier, int>{
      for (final entry in pricesJson.entries)
        SeatTier.fromId(entry.key): (entry.value as num).toInt(),
    };

    final stage = StageBounds(
      x: (stageJson['x'] as num).toDouble(),
      y: (stageJson['y'] as num).toDouble(),
      width: (stageJson['width'] as num).toDouble(),
      height: (stageJson['height'] as num).toDouble(),
    );

    final seats = List<Seat>.generate(seatsJson.length, (index) {
      final item = seatsJson[index] as Map<String, dynamic>;
      return Seat(
        index: index,
        id: item['id'] as String,
        section: item['section'] as String,
        row: (item['row'] as num).toInt(),
        number: (item['number'] as num).toInt(),
        x: (item['x'] as num).toDouble(),
        y: (item['y'] as num).toDouble(),
        tier: SeatTier.fromId(item['tier'] as String),
        status: SeatStatus.fromId(item['status'] as String),
        accessible: item['accessible'] == true,
      );
    }, growable: false);

    // Precompute section hulls & metadata once during load.
    final sectionAcc = <String, _SectionAccumulator>{};
    for (final seat in seats) {
      final acc = sectionAcc.putIfAbsent(seat.section, () => _SectionAccumulator(seat.section));
      acc.add(seat);
    }

    final sections = sectionAcc.values
        .map((acc) => acc.build())
        .toList(growable: false);

    return Venue(
      meta: meta,
      priceByTier: Map.unmodifiable(priceByTier),
      stage: stage,
      seats: seats,
      sections: sections,
    );
  }
}

class _SectionAccumulator {
  _SectionAccumulator(this.id);

  final String id;
  double minX = double.infinity;
  double maxX = double.negativeInfinity;
  double minY = double.infinity;
  double maxY = double.negativeInfinity;
  int count = 0;
  int maxRow = 0;
  final Map<SeatTier, int> tierCounts = {};

  void add(Seat seat) {
    if (seat.x < minX) minX = seat.x;
    if (seat.x > maxX) maxX = seat.x;
    if (seat.y < minY) minY = seat.y;
    if (seat.y > maxY) maxY = seat.y;
    if (seat.row > maxRow) maxRow = seat.row;
    count++;
    tierCounts[seat.tier] = (tierCounts[seat.tier] ?? 0) + 1;
  }

  SectionLayout build() {
    var primary = SeatTier.bronze;
    var bestCount = -1;
    for (final entry in tierCounts.entries) {
      if (entry.value > bestCount) {
        bestCount = entry.value;
        primary = entry.key;
      }
    }

    return SectionLayout(
      id: id,
      displayName: _friendlySectionName(id),
      bounds: Rect.fromLTRB(minX - 10, minY - 12, maxX + 10, maxY + 12),
      primaryTier: primary,
      seatCount: count,
      rowCount: maxRow,
    );
  }

  static String _friendlySectionName(String id) {
    return switch (id) {
      'FLOOR-C' => 'Floor Center',
      'FLOOR-L' => 'Floor Left',
      'FLOOR-R' => 'Floor Right',
      'LOWER-C' => 'Lower Center',
      'LOWER-L' => 'Lower Left',
      'LOWER-R' => 'Lower Right',
      'UPPER-C' => 'Upper Center',
      'UPPER-L' => 'Upper Left',
      'UPPER-R' => 'Upper Right',
      _ => id,
    };
  }
}
