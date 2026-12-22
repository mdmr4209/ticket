import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/core/utils/spatial_grid.dart';
import 'package:stageseat/features/venue/data/datasources/local_venue_datasource.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/services/adjacent_seat_finder.dart';
import 'package:stageseat/features/venue/domain/services/sightline_calculator.dart';

void main() {
  late String rawVenueJson;

  setUpAll(() {
    rawVenueJson = File('assets/data/stageseat-venue.json').readAsStringSync();
  });

  test('parses all 2,880 seats and performs exact O(1) SpatialGrid hit-testing', () {
    final venue = LocalVenueDataSource.parseVenueJson(rawVenueJson);
    expect(venue.seats.length, 2880);
    expect(venue.sections.length, 9);
    expect(venue.meta.maxSeatsPerOrder, 6);

    final grid = SpatialGrid(venue.seats);

    // Every single seat in the venue resolves back to itself on exact tap
    for (final seat in venue.seats) {
      final hit = grid.findSeatIndexAt(seat.x, seat.y);
      expect(hit, seat.index, reason: 'Failed hit-test for ${seat.id}');
    }

    // Empty stage center returns null
    expect(grid.findSeatIndexAt(600, 50), isNull);
  });

  test('SightlineCalculator produces accurate arena geometry for Floor vs Upper', () {
    final venue = LocalVenueDataSource.parseVenueJson(rawVenueJson);
    const calc = SightlineCalculator();

    final frontCenter = venue.seats.firstWhere((s) => s.id == 'FLOOR-C-1-9');
    final sideLower = venue.seats.firstWhere((s) => s.id == 'LOWER-L-5-1');
    final backUpper = venue.seats.firstWhere((s) => s.id == 'UPPER-C-18-18');

    final frontSight = calc.compute(frontCenter, venue.stage);
    final sideSight = calc.compute(sideLower, venue.stage);
    final upperSight = calc.compute(backUpper, venue.stage);

    expect(frontSight.deckLevel, 0);
    expect(frontSight.distanceMeters, lessThan(15));
    expect(frontSight.angleDegrees.abs(), lessThan(1));

    expect(sideSight.deckLevel, 1);
    expect(sideSight.angleDegrees, lessThan(-25));

    expect(upperSight.deckLevel, 2);
    expect(upperSight.distanceMeters, greaterThan(60));
    expect(upperSight.elevationDegrees, greaterThan(25));
  });

  test('AdjacentSeatFinder locates contiguous available block of 4 platinum seats', () {
    final venue = LocalVenueDataSource.parseVenueJson(rawVenueJson);
    const finder = AdjacentSeatFinder();
    final statuses = venue.seats.map((s) => s.status).toList();

    final block = finder.findBestContiguous(
      allSeats: venue.seats,
      statuses: statuses,
      stage: venue.stage,
      partySize: 4,
      tierFilter: SeatTier.platinum,
    );

    expect(block.length, 4);
    for (var i = 0; i < block.length; i++) {
      expect(block[i].tier, SeatTier.platinum);
      expect(statuses[block[i].index], SeatStatus.available);
      if (i > 0) {
        expect(block[i].section, block[i - 1].section);
        expect(block[i].row, block[i - 1].row);
        expect(block[i].number, block[i - 1].number + 1);
      }
    }
  });
}
