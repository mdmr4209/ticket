import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/services/seat_recovery_service.dart';

void main() {
  const service = SeatRecoveryService();
  const prices = {
    SeatTier.platinum: 8000,
    SeatTier.gold: 5000,
    SeatTier.silver: 3000,
    SeatTier.bronze: 1500,
  };

  Seat seat(
    int idx, {
    String section = 'FLOOR-C',
    int row = 1,
    int number = 1,
    double x = 520,
    double y = 130,
    SeatTier tier = SeatTier.platinum,
    SeatStatus status = SeatStatus.available,
  }) =>
      Seat(
        index: idx,
        id: '$section-$row-$number',
        section: section,
        row: row,
        number: number,
        x: x,
        y: y,
        tier: tier,
        status: status,
      );

  group('SeatRecoveryService', () {
    test('prioritizes seat adjacent to remaining selected group in same row', () {
      final seats = [
        seat(0, number: 1, x: 520, status: SeatStatus.available), // next to seat 1 (remaining)
        seat(1, number: 2, x: 530, status: SeatStatus.available), // remaining selected
        seat(2, number: 3, x: 540, status: SeatStatus.sold), // lost seat
        seat(3, row: 2, number: 3, x: 540, y: 142, status: SeatStatus.available), // physically closer to lost, but not adjacent to group
      ];
      final statuses = seats.map((s) => s.status).toList();

      final suggestion = service.findBestReplacement(
        lostSeat: seats[2],
        allSeats: seats,
        statuses: statuses,
        remainingSelectedIndices: {1},
        priceByTier: prices,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.replacementSeat.index, 0);
      expect(suggestion.priceDelta, 0);
      expect(suggestion.reason, 'Keeps your group together');
    });

    test('falls back to closest seat in same section & tier when no group mate remains', () {
      final seats = [
        seat(0, number: 1, x: 520, status: SeatStatus.sold), // lost
        seat(1, number: 2, x: 530, status: SeatStatus.sold),
        seat(2, number: 3, x: 540, status: SeatStatus.available),
        seat(3, number: 8, x: 590, status: SeatStatus.available),
      ];
      final statuses = seats.map((s) => s.status).toList();

      final suggestion = service.findBestReplacement(
        lostSeat: seats[0],
        allSeats: seats,
        statuses: statuses,
        remainingSelectedIndices: const {},
        priceByTier: prices,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.replacementSeat.index, 2);
      expect(suggestion.priceDelta, 0);
    });

    test('falls back to closest available different-tier seat with exact price delta', () {
      final seats = [
        seat(0, tier: SeatTier.platinum, x: 520, status: SeatStatus.sold), // lost
        seat(1, section: 'FLOOR-L', tier: SeatTier.gold, x: 480, status: SeatStatus.available),
      ];
      final statuses = seats.map((s) => s.status).toList();

      final suggestion = service.findBestReplacement(
        lostSeat: seats[0],
        allSeats: seats,
        statuses: statuses,
        remainingSelectedIndices: const {},
        priceByTier: prices,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.replacementSeat.index, 1);
      expect(suggestion.priceDelta, -3000);
    });

    test('returns null when venue is completely sold out', () {
      final seats = [
        seat(0, status: SeatStatus.sold),
        seat(1, status: SeatStatus.blocked),
      ];
      final statuses = seats.map((s) => s.status).toList();

      final suggestion = service.findBestReplacement(
        lostSeat: seats[0],
        allSeats: seats,
        statuses: statuses,
        remainingSelectedIndices: const {},
        priceByTier: prices,
      );

      expect(suggestion, isNull);
    });
  });
}
