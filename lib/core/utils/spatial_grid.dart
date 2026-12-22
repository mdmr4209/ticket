import 'package:stageseat/features/venue/domain/entities/seat.dart';

/// Uniform 2D spatial hash grid enabling O(1) hit-testing across ~2,900 seats.
///
/// Seats sit on a 1200 x 760 coordinate system with 10x12 spacing.
/// Using a cell size of 20 units places at most ~4 seats per cell, so tap
/// hit-testing inspects a tiny constant number of candidates regardless of
/// total venue size.
class SpatialGrid {
  SpatialGrid(this._seats, {this.cellSize = 20.0}) : _cells = <int, List<int>>{} {
    for (var i = 0; i < _seats.length; i++) {
      final seat = _seats[i];
      final key = _cellKey(
        (seat.x / cellSize).floor(),
        (seat.y / cellSize).floor(),
      );
      (_cells[key] ??= <int>[]).add(i);
    }
  }

  final List<Seat> _seats;
  final double cellSize;
  final Map<int, List<int>> _cells;

  /// Returns the index of the closest seat within [maxDistance] venue units of
  /// `(x, y)`, or `null` if no seat falls within the hit radius.
  int? findSeatIndexAt(double x, double y, {double maxDistance = 7.5}) {
    final cx = (x / cellSize).floor();
    final cy = (y / cellSize).floor();
    final cellRadius = (maxDistance / cellSize).ceil();
    final maxDistSq = maxDistance * maxDistance;

    int? bestIndex;
    double bestDistSq = maxDistSq;

    for (var dx = -cellRadius; dx <= cellRadius; dx++) {
      for (var dy = -cellRadius; dy <= cellRadius; dy++) {
        final bucket = _cells[_cellKey(cx + dx, cy + dy)];
        if (bucket == null) continue;
        for (var k = 0; k < bucket.length; k++) {
          final seatIdx = bucket[k];
          final seat = _seats[seatIdx];
          final ddx = seat.x - x;
          final ddy = seat.y - y;
          final distSq = ddx * ddx + ddy * ddy;
          if (distSq <= bestDistSq) {
            bestDistSq = distSq;
            bestIndex = seatIdx;
          }
        }
      }
    }

    return bestIndex;
  }

  static int _cellKey(int cx, int cy) => (cx + 10000) * 65536 + (cy + 10000);
}
