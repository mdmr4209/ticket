import 'package:equatable/equatable.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';

/// Geometric sightline & acoustic estimate computed from a seat's `(x, y)`
/// position relative to the venue stage.
class StageSightline extends Equatable {
  const StageSightline({
    required this.seat,
    required this.distanceMeters,
    required this.angleDegrees,
    required this.elevationDegrees,
    required this.acousticScore,
    required this.viewLabel,
    required this.viewSummary,
    required this.deckLevel,
  });

  final Seat seat;

  /// Approximate real-world distance from seat to front edge of stage.
  final double distanceMeters;

  /// Horizontal viewing angle in degrees: 0 is dead-center, negative is stage-left,
  /// positive is stage-right.
  final double angleDegrees;

  /// Vertical elevation angle looking down toward stage (0° floor, 14° lower, 28° upper).
  final double elevationDegrees;

  /// 0–100 acoustic & sightline balance rating.
  final int acousticScore;

  /// Short headline e.g. "Front-Row Immersion", "Acoustic Sweet Spot".
  final String viewLabel;

  /// Human-friendly context about this seat's vantage point.
  final String viewSummary;

  /// 0 = Floor, 1 = Lower Bowl, 2 = Upper Deck.
  final int deckLevel;

  String get angleDescription {
    final absDeg = angleDegrees.abs().round();
    if (absDeg <= 8) return 'Dead center';
    return angleDegrees < 0 ? '$absDeg° left' : '$absDeg° right';
  }

  @override
  List<Object?> get props => [
        seat,
        distanceMeters,
        angleDegrees,
        elevationDegrees,
        acousticScore,
        viewLabel,
        viewSummary,
        deckLevel,
      ];
}
