import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:stageseat/core/utils/spatial_grid.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

enum SeatPulseKind { liveSold, selected, deselected, conflict }

class SeatVisualPulse {
  SeatVisualPulse({
    required this.seatIndex,
    required this.x,
    required this.y,
    required this.kind,
    required this.createdAtMs,
    this.durationMs = 900,
  });

  final int seatIndex;
  final double x;
  final double y;
  final SeatPulseKind kind;
  final int createdAtMs;
  final int durationMs;
}

/// High-performance mutable backing store for the CustomPainter seat map.
///
/// Decouples 2,880-seat status mutations and short-lived ripple effects from
/// Flutter's widget tree rebuilds:
/// - `statuses` is mutated in O(1) in place (never copies 2,880 entries).
/// - `_availablePool` maintains an O(1) swap-and-pop pool of available seat
///   indices so live demand picks random seats in O(1) time.
/// - `spatialGrid` provides O(1) tap hit-testing.
/// - `repaintNotifier` directly invalidates only the CustomPainter layer.
class SeatRenderStore {
  SeatRenderStore();

  final ChangeNotifier repaintNotifier = _MapRepaintNotifier();
  final ChangeNotifier effectsNotifier = _MapRepaintNotifier();

  Venue? _venue;
  List<Seat> _seats = const [];
  List<SeatStatus> _statuses = const [];
  SpatialGrid? _spatialGrid;

  List<int> _availablePool = <int>[];
  Int32List _seatToPoolPos = Int32List(0);

  final Set<int> _selectedIndices = <int>{};
  final List<SeatVisualPulse> _pulses = <SeatVisualPulse>[];

  SeatTier? _tierFilter;
  bool _accessibleOnly = false;
  int? _conflictLostIndex;
  int? _conflictReplacementIndex;
  int? _sightlineFocusIndex;
  bool _showSightlineBeams = true;
  bool _disposed = false;

  Venue? get venue => _venue;
  bool get isInitialized => _venue != null;
  List<Seat> get seats => _seats;
  List<SeatStatus> get statuses => _statuses;
  SpatialGrid? get spatialGrid => _spatialGrid;
  Set<int> get selectedIndices => _selectedIndices;
  int get availableCount => _availablePool.length;
  List<SeatVisualPulse> get pulses => _pulses;

  SeatTier? get tierFilter => _tierFilter;
  bool get accessibleOnly => _accessibleOnly;
  int? get conflictLostIndex => _conflictLostIndex;
  int? get conflictReplacementIndex => _conflictReplacementIndex;
  int? get sightlineFocusIndex => _sightlineFocusIndex;
  bool get showSightlineBeams => _showSightlineBeams;

  void initialize(Venue venue) {
    _venue = venue;
    _seats = venue.seats;
    _statuses = List<SeatStatus>.generate(
      _seats.length,
      (i) => _seats[i].status,
      growable: false,
    );
    _spatialGrid = SpatialGrid(_seats);

    _availablePool = <int>[];
    _seatToPoolPos = Int32List(_seats.length)..fillRange(0, _seats.length, -1);
    for (var i = 0; i < _seats.length; i++) {
      if (_statuses[i] == SeatStatus.available) {
        _seatToPoolPos[i] = _availablePool.length;
        _availablePool.add(i);
      }
    }

    _selectedIndices.clear();
    _pulses.clear();
    _conflictLostIndex = null;
    _conflictReplacementIndex = null;
    _sightlineFocusIndex = null;
    _notifyMap();
  }

  /// Picks a random currently-available seat index in O(1) time.
  int? pickRandomAvailableIndex(math.Random random) {
    if (_availablePool.isEmpty) return null;
    final pos = random.nextInt(_availablePool.length);
    return _availablePool[pos];
  }

  /// Marks a seat as sold in O(1) and removes it from the available pool.
  bool markSold(int seatIndex, {required bool isConflict}) {
    if (seatIndex < 0 || seatIndex >= _statuses.length) return false;
    if (_statuses[seatIndex] != SeatStatus.available) return false;

    _statuses[seatIndex] = SeatStatus.sold;
    _removeFromAvailablePool(seatIndex);

    final seat = _seats[seatIndex];
    _addPulse(
      SeatVisualPulse(
        seatIndex: seatIndex,
        x: seat.x,
        y: seat.y,
        kind: isConflict ? SeatPulseKind.conflict : SeatPulseKind.liveSold,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
        durationMs: isConflict ? 1400 : 850,
      ),
    );
    _notifyMap();
    return true;
  }

  void setSelectedIndices(
    Iterable<int> indices, {
    int? poppedSeatIndex,
    bool added = true,
  }) {
    _selectedIndices
      ..clear()
      ..addAll(indices);
    if (poppedSeatIndex != null &&
        poppedSeatIndex >= 0 &&
        poppedSeatIndex < _seats.length) {
      final seat = _seats[poppedSeatIndex];
      _addPulse(
        SeatVisualPulse(
          seatIndex: poppedSeatIndex,
          x: seat.x,
          y: seat.y,
          kind: added ? SeatPulseKind.selected : SeatPulseKind.deselected,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          durationMs: 520,
        ),
      );
    }
    _notifyMap();
  }

  void setFilters({SeatTier? tierFilter, bool? accessibleOnly}) {
    _tierFilter = tierFilter;
    if (accessibleOnly != null) _accessibleOnly = accessibleOnly;
    _notifyMap();
  }

  void setConflictHighlight({int? lostIndex, int? replacementIndex}) {
    _conflictLostIndex = lostIndex;
    _conflictReplacementIndex = replacementIndex;
    _notifyMap();
    _notifyEffects();
  }

  void setSightlineState({int? focusIndex, bool? showBeams}) {
    _sightlineFocusIndex = focusIndex;
    if (showBeams != null) _showSightlineBeams = showBeams;
    _notifyMap();
    _notifyEffects();
  }

  bool pruneExpiredPulses(int nowMs) {
    final before = _pulses.length;
    _pulses.removeWhere((p) => nowMs - p.createdAtMs >= p.durationMs);
    return _pulses.isNotEmpty || before != _pulses.length;
  }

  bool get hasActiveEffects =>
      _pulses.isNotEmpty ||
      _conflictLostIndex != null ||
      _conflictReplacementIndex != null;

  void _removeFromAvailablePool(int seatIndex) {
    final pos = _seatToPoolPos[seatIndex];
    if (pos < 0) return;
    final lastSeatIdx = _availablePool.removeLast();
    if (pos < _availablePool.length) {
      _availablePool[pos] = lastSeatIdx;
      _seatToPoolPos[lastSeatIdx] = pos;
    }
    _seatToPoolPos[seatIndex] = -1;
  }

  void _addPulse(SeatVisualPulse pulse) {
    _pulses.add(pulse);
    if (_pulses.length > 24) {
      _pulses.removeAt(0);
    }
    _notifyEffects();
  }

  void _notifyMap() {
    if (_disposed) return;
    (_MapRepaintNotifier.cast(repaintNotifier)).ping();
  }

  void _notifyEffects() {
    if (_disposed) return;
    (_MapRepaintNotifier.cast(effectsNotifier)).ping();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    repaintNotifier.dispose();
    effectsNotifier.dispose();
  }
}

class _MapRepaintNotifier extends ChangeNotifier {
  static _MapRepaintNotifier cast(ChangeNotifier n) => n as _MapRepaintNotifier;
  void ping() => notifyListeners();
}
