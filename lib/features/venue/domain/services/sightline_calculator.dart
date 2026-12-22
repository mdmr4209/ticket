import 'dart:math' as math;
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/stage_sightline.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

/// Pure geometry service turning a seat's `(x, y)` coordinate into an accurate
/// arena sightline, distance, elevation, and acoustic estimate.
class SightlineCalculator {
  const SightlineCalculator();

  StageSightline compute(Seat seat, StageBounds stage) {
    final dx = seat.x - stage.centerX;
    final dy = math.max(10.0, seat.y - stage.frontY);

    // Venue spans y ~ 90 (stage front) to 724 (back upper) -> ~634 units ~= 68m.
    // Map venue units to realistic concert arena meters (front row ~7m, back ~74m).
    final rawDist = math.sqrt(dx * dx + dy * dy);
    final distanceMeters = (rawDist * 0.112 + 3.0).clamp(6.0, 82.0);

    // Horizontal viewing angle from stage center axis
    final angleRadians = math.atan2(dx, dy);
    final angleDegrees = (angleRadians * 180.0 / math.pi).clamp(-68.0, 68.0);

    // Deck level and elevation angle based on section
    final sectionUpper = seat.section.toUpperCase();
    final int deckLevel;
    final double elevationDegrees;
    if (sectionUpper.startsWith('FLOOR')) {
      deckLevel = 0;
      elevationDegrees = (seat.row - 1) * 0.4;
    } else if (sectionUpper.startsWith('LOWER')) {
      deckLevel = 1;
      elevationDegrees = 10.0 + (seat.row - 1) * 0.6;
    } else {
      deckLevel = 2;
      elevationDegrees = 22.0 + (seat.row - 1) * 0.55;
    }

    // Acoustic sweet spot peaks around 18–36m near center axis (soundboard zone)
    final anglePenalty = (angleDegrees.abs() / 68.0) * 28.0;
    final distIdeal = (distanceMeters - 24.0).abs();
    final distPenalty = (distIdeal / 55.0) * 22.0;
    final elevationPenalty = deckLevel == 2 ? 7.0 : 0.0;
    final acousticScore =
        (98.0 - anglePenalty - distPenalty - elevationPenalty).round().clamp(54, 99);

    final (viewLabel, viewSummary) = _describeView(
      deckLevel: deckLevel,
      distanceMeters: distanceMeters,
      absAngle: angleDegrees.abs(),
    );

    return StageSightline(
      seat: seat,
      distanceMeters: double.parse(distanceMeters.toStringAsFixed(1)),
      angleDegrees: double.parse(angleDegrees.toStringAsFixed(1)),
      elevationDegrees: double.parse(elevationDegrees.toStringAsFixed(1)),
      acousticScore: acousticScore,
      viewLabel: viewLabel,
      viewSummary: viewSummary,
      deckLevel: deckLevel,
    );
  }

  (String, String) _describeView({
    required int deckLevel,
    required double distanceMeters,
    required double absAngle,
  }) {
    if (deckLevel == 0 && distanceMeters <= 16 && absAngle <= 18) {
      return (
        'Front-Row Immersion',
        'Up close to center stage with direct line of sight to performers.',
      );
    }
    if (deckLevel == 0 && absAngle <= 30) {
      return (
        'Floor Energy Zone',
        'Eye-level floor perspective right in front of the main rig.',
      );
    }
    if (deckLevel == 1 && absAngle <= 16) {
      return (
        'Acoustic Sweet Spot',
        'Elevated center bowl with balanced stereo mix and full lightshow view.',
      );
    }
    if (deckLevel == 1) {
      return (
        'Angled Bowl View',
        'Close elevated side angle with unobstructed sightlines over the floor.',
      );
    }
    if (absAngle <= 18) {
      return (
        'Center Panorama',
        'High-vantage full-stage framing capturing the entire arena production.',
      );
    }
    return (
      'Wide Upper Panorama',
      'Sweeping elevated side perspective across the stage and crowd.',
    );
  }
}
