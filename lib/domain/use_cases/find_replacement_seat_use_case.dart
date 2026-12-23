import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_status.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/services/seat_recovery_service.dart';

class FindReplacementSeatUseCase {
  const FindReplacementSeatUseCase(this._service);

  final SeatRecoveryService _service;

  SeatRecoverySuggestion? call({
    required Seat lostSeat,
    required List<Seat> allSeats,
    required List<SeatStatus> statuses,
    required Set<int> remainingSelectedIndices,
    required Map<SeatTier, int> priceByTier,
  }) {
    return _service.findBestReplacement(
      lostSeat: lostSeat,
      allSeats: allSeats,
      statuses: statuses,
      remainingSelectedIndices: remainingSelectedIndices,
      priceByTier: priceByTier,
    );
  }
}
