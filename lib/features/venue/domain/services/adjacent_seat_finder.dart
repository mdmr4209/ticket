import 'dart:math' as math;
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

/// Locates the best contiguous block of [partySize] available seats together
/// in a single row, ranked by proximity to stage center.
class AdjacentSeatFinder {
  const AdjacentSeatFinder();

  List<Seat> findBestContiguous({
    required List<Seat> allSeats,
    required List<SeatStatus> statuses,
    required StageBounds stage,
    required int partySize,
    SeatTier? tierFilter,
  }) {
    if (partySize <= 0) return const [];

    // Group available seats by (section, row)
    final byRow = <String, List<Seat>>{};
    for (var i = 0; i < allSeats.length; i++) {
      if (statuses[i] != SeatStatus.available) continue;
      final seat = allSeats[i];
      if (tierFilter != null && seat.tier != tierFilter) continue;
      final key = '${seat.section}#${seat.row}';
      (byRow[key] ??= <Seat>[]).add(seat);
    }

    List<Seat>? bestBlock;
    double bestScore = double.infinity;

    for (final rowSeats in byRow.values) {
      if (rowSeats.length < partySize) continue;
      rowSeats.sort((a, b) => a.number.compareTo(b.number));

      var runStart = 0;
      for (var i = 0; i < rowSeats.length; i++) {
        if (i > 0 && rowSeats[i].number != rowSeats[i - 1].number + 1) {
          runStart = i;
        }
        final runLength = i - runStart + 1;
        if (runLength >= partySize) {
          final startIdx = i - partySize + 1;
          final window = rowSeats.sublist(startIdx, i + 1);
          final midX = (window.first.x + window.last.x) / 2;
          final midY = window.first.y;
          // Prefer closer to stage and closer to center axis (slight center bonus)
          final dx = (midX - stage.centerX) * 1.25;
          final dy = midY - stage.frontY;
          final score = math.sqrt(dx * dx + dy * dy);
          if (score < bestScore) {
            bestScore = score;
            bestBlock = window;
          }
        }
      }
    }

    return bestBlock ?? const [];
  }
}
