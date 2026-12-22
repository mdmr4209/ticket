import 'dart:math' as math;
import 'package:equatable/equatable.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

class SeatRecoverySuggestion extends Equatable {
  const SeatRecoverySuggestion({
    required this.lostSeat,
    required this.replacementSeat,
    required this.priceDelta,
    required this.reason,
  });

  final Seat lostSeat;
  final Seat replacementSeat;
  final int priceDelta;
  final String reason;

  @override
  List<Object?> get props => [lostSeat, replacementSeat, priceDelta, reason];
}

/// Finds the highest-empathy replacement seat when a user's selected seat is
/// bought by another buyer.
///
/// Priority order:
/// 1. Immediately adjacent in the same row to any remaining selected seat
///    (keeps a group sitting together).
/// 2. Same section & same tier, closest by Euclidean distance to the lost seat.
/// 3. Same tier anywhere in the venue, closest to the lost seat.
/// 4. Closest available seat overall.
class SeatRecoveryService {
  const SeatRecoveryService();

  SeatRecoverySuggestion? findBestReplacement({
    required Seat lostSeat,
    required List<Seat> allSeats,
    required List<SeatStatus> statuses,
    required Set<int> remainingSelectedIndices,
    required Map<SeatTier, int> priceByTier,
  }) {
    final lostPrice = priceByTier[lostSeat.tier] ?? 0;

    bool isEligible(int idx) =>
        statuses[idx] == SeatStatus.available &&
        !remainingSelectedIndices.contains(idx) &&
        idx != lostSeat.index;

    // 1. Check seats directly adjacent to remaining selected seats (same section & row)
    if (remainingSelectedIndices.isNotEmpty) {
      Seat? bestAdjacent;
      double bestDist = double.infinity;
      int bestPriceGap = 1 << 30;

      final remainingSeats =
          remainingSelectedIndices.map((idx) => allSeats[idx]).toList(growable: false);

      for (var i = 0; i < allSeats.length; i++) {
        if (!isEligible(i)) continue;
        final candidate = allSeats[i];

        var touchesGroup = false;
        for (final mate in remainingSeats) {
          if (candidate.section == mate.section &&
              candidate.row == mate.row &&
              (candidate.number - mate.number).abs() == 1) {
            touchesGroup = true;
            break;
          }
        }
        if (!touchesGroup) continue;

        final priceGap = ((priceByTier[candidate.tier] ?? 0) - lostPrice).abs();
        final dist = _distSq(candidate, lostSeat);
        if (priceGap < bestPriceGap || (priceGap == bestPriceGap && dist < bestDist)) {
          bestPriceGap = priceGap;
          bestDist = dist;
          bestAdjacent = candidate;
        }
      }

      if (bestAdjacent != null) {
        final delta = (priceByTier[bestAdjacent.tier] ?? 0) - lostPrice;
        return SeatRecoverySuggestion(
          lostSeat: lostSeat,
          replacementSeat: bestAdjacent,
          priceDelta: delta,
          reason: 'Keeps your group together',
        );
      }
    }

    // 2. Same section & same tier, closest to lost seat
    Seat? bestSameSectionTier;
    double bestSameSectionDist = double.infinity;

    // 3. Same tier anywhere, closest to lost seat
    Seat? bestSameTier;
    double bestSameTierDist = double.infinity;

    // 4. Any available seat closest to lost seat
    Seat? bestAny;
    double bestAnyDist = double.infinity;

    for (var i = 0; i < allSeats.length; i++) {
      if (!isEligible(i)) continue;
      final candidate = allSeats[i];
      final distSq = _distSq(candidate, lostSeat);

      if (candidate.section == lostSeat.section && candidate.tier == lostSeat.tier) {
        if (distSq < bestSameSectionDist) {
          bestSameSectionDist = distSq;
          bestSameSectionTier = candidate;
        }
      } else if (candidate.tier == lostSeat.tier) {
        if (distSq < bestSameTierDist) {
          bestSameTierDist = distSq;
          bestSameTier = candidate;
        }
      }

      if (distSq < bestAnyDist) {
        bestAnyDist = distSq;
        bestAny = candidate;
      }
    }

    if (bestSameSectionTier != null) {
      final seatGap = (bestSameSectionTier.number - lostSeat.number).abs();
      final sameRow = bestSameSectionTier.row == lostSeat.row;
      final reason = sameRow
          ? (seatGap == 1 ? 'Next seat over · same row' : '$seatGap seats away · same row')
          : 'Nearby in ${bestSameSectionTier.section}';
      return SeatRecoverySuggestion(
        lostSeat: lostSeat,
        replacementSeat: bestSameSectionTier,
        priceDelta: 0,
        reason: reason,
      );
    }

    if (bestSameTier != null) {
      return SeatRecoverySuggestion(
        lostSeat: lostSeat,
        replacementSeat: bestSameTier,
        priceDelta: 0,
        reason: 'Closest ${bestSameTier.tier.label} seat',
      );
    }

    if (bestAny != null) {
      final delta = (priceByTier[bestAny.tier] ?? 0) - lostPrice;
      return SeatRecoverySuggestion(
        lostSeat: lostSeat,
        replacementSeat: bestAny,
        priceDelta: delta,
        reason: 'Closest available seat',
      );
    }

    return null;
  }

  static double _distSq(Seat a, Seat b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    return dx * dx + dy * dy;
  }

  /// Distance in abstract venue units (for UI hints).
  static double distanceBetween(Seat a, Seat b) {
    return math.sqrt(_distSq(a, b));
  }
}
