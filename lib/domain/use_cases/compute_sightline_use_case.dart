import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/stage_sightline.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/services/sightline_calculator.dart';

class ComputeSightlineUseCase {
  const ComputeSightlineUseCase(this._calculator);

  final SightlineCalculator _calculator;

  StageSightline call(Seat seat, StageBounds stage) =>
      _calculator.compute(seat, stage);
}
