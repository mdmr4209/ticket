import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/services/pricing_calculator.dart';

void main() {
  const calculator = PricingCalculator();
  const prices = {
    SeatTier.platinum: 8000,
    SeatTier.gold: 5000,
    SeatTier.silver: 3000,
    SeatTier.bronze: 1500,
  };

  Seat makeSeat(int index, SeatTier tier) => Seat(
        index: index,
        id: 'SEC-1-$index',
        section: 'FLOOR-C',
        row: 1,
        number: index + 1,
        x: 520 + index * 10,
        y: 130,
        tier: tier,
        status: SeatStatus.available,
      );

  group('PricingCalculator', () {
    test('returns empty summary when no seats are selected', () {
      final result = calculator.calculate(
        selectedSeats: const [],
        priceByTier: prices,
      );
      expect(result, PricingSummary.empty);
      expect(result.isEmpty, isTrue);
      expect(result.total, 0);
    });

    test('computes single-tier subtotal and running total accurately', () {
      final seats = [
        makeSeat(0, SeatTier.platinum),
        makeSeat(1, SeatTier.platinum),
      ];
      final result = calculator.calculate(
        selectedSeats: seats,
        priceByTier: prices,
      );

      expect(result.totalSeats, 2);
      expect(result.total, 16000);
      expect(result.lineItems.length, 1);
      expect(result.lineItems.first.tier, SeatTier.platinum);
      expect(result.lineItems.first.quantity, 2);
      expect(result.lineItems.first.subtotal, 16000);
    });

    test('groups mixed tiers in canonical order and sums total accurately', () {
      final seats = [
        makeSeat(0, SeatTier.bronze),
        makeSeat(1, SeatTier.platinum),
        makeSeat(2, SeatTier.gold),
        makeSeat(3, SeatTier.bronze),
        makeSeat(4, SeatTier.silver),
        makeSeat(5, SeatTier.gold),
      ];

      final result = calculator.calculate(
        selectedSeats: seats,
        priceByTier: prices,
      );

      expect(result.totalSeats, 6);
      expect(result.total, 8000 + 2 * 5000 + 3000 + 2 * 1500);
      expect(
        result.lineItems.map((i) => i.tier).toList(),
        [SeatTier.platinum, SeatTier.gold, SeatTier.silver, SeatTier.bronze],
      );
      expect(result.lineItems[1].quantity, 2);
      expect(result.lineItems[1].subtotal, 10000);
      expect(result.lineItems[3].quantity, 2);
      expect(result.lineItems[3].subtotal, 3000);
    });
  });

  group('CurrencyFormatter', () {
    test('formats BDT amounts and signed deltas cleanly', () {
      expect(CurrencyFormatter.formatBdt(0), '৳0');
      expect(CurrencyFormatter.formatBdt(1500), '৳1,500');
      expect(CurrencyFormatter.formatBdt(24000), '৳24,000');
      expect(CurrencyFormatter.formatDelta(0), 'Same price');
      expect(CurrencyFormatter.formatDelta(2000), '+৳2,000 diff');
      expect(CurrencyFormatter.formatDelta(-3000), '-৳3,000 diff');
    });
  });
}
