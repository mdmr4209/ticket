import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_status.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/services/adjacent_seat_finder.dart';

class FindAdjacentSeatsUseCase {
  const FindAdjacentSeatsUseCase(this._finder);

  final AdjacentSeatFinder _finder;

  List<Seat> call({
    required List<Seat> allSeats,
    required List<SeatStatus> statuses,
    required StageBounds stage,
    required int partySize,
    SeatTier? tierFilter,
  }) {
    return _finder.findBestContiguous(
      allSeats: allSeats,
      statuses: statuses,
      stage: stage,
      partySize: partySize,
      tierFilter: tierFilter,
    );
  }
}
