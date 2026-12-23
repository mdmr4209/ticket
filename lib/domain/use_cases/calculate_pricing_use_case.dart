import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/services/pricing_calculator.dart';

class CalculatePricingUseCase {
  const CalculatePricingUseCase(this._calculator);

  final PricingCalculator _calculator;

  PricingSummary call({
    required List<Seat> selectedSeats,
    required Map<SeatTier, int> priceByTier,
  }) {
    return _calculator.calculate(
      selectedSeats: selectedSeats,
      priceByTier: priceByTier,
    );
  }
}
