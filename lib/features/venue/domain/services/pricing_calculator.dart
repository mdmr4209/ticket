import 'package:equatable/equatable.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

class TierLineItem extends Equatable {
  const TierLineItem({
    required this.tier,
    required this.unitPrice,
    required this.quantity,
  });

  final SeatTier tier;
  final int unitPrice;
  final int quantity;

  int get subtotal => unitPrice * quantity;

  @override
  List<Object?> get props => [tier, unitPrice, quantity];
}

class PricingSummary extends Equatable {
  const PricingSummary({
    required this.lineItems,
    required this.totalSeats,
    required this.subtotal,
    required this.total,
  });

  static const empty = PricingSummary(
    lineItems: [],
    totalSeats: 0,
    subtotal: 0,
    total: 0,
  );

  final List<TierLineItem> lineItems;
  final int totalSeats;
  final int subtotal;
  final int total;

  bool get isEmpty => totalSeats == 0;

  @override
  List<Object?> get props => [lineItems, totalSeats, subtotal, total];
}

/// Pure pricing engine computing per-tier subtotals and running total in BDT.
class PricingCalculator {
  const PricingCalculator();

  PricingSummary calculate({
    required List<Seat> selectedSeats,
    required Map<SeatTier, int> priceByTier,
  }) {
    if (selectedSeats.isEmpty) {
      return PricingSummary.empty;
    }

    final counts = <SeatTier, int>{};
    for (final seat in selectedSeats) {
      counts[seat.tier] = (counts[seat.tier] ?? 0) + 1;
    }

    final lineItems = <TierLineItem>[];
    var subtotal = 0;

    // Emit in canonical tier order: Platinum -> Gold -> Silver -> Bronze
    for (final tier in SeatTier.values) {
      final qty = counts[tier];
      if (qty == null || qty == 0) continue;
      final unitPrice = priceByTier[tier] ?? 0;
      final item = TierLineItem(
        tier: tier,
        unitPrice: unitPrice,
        quantity: qty,
      );
      lineItems.add(item);
      subtotal += item.subtotal;
    }

    return PricingSummary(
      lineItems: List.unmodifiable(lineItems),
      totalSeats: selectedSeats.length,
      subtotal: subtotal,
      total: subtotal,
    );
  }
}
