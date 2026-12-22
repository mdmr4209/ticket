import 'dart:async';
import 'dart:math' as math;
import 'package:stageseat/features/venue/domain/repositories/live_demand_source.dart';

/// Production Stream-backed demand simulator emitting a tick every 2–4 seconds.
class LiveDemandSimulator implements LiveDemandSource {
  LiveDemandSimulator({
    math.Random? random,
    this.minIntervalMs = 2000,
    this.maxIntervalMs = 4000,
  }) : _random = random ?? math.Random();

  final math.Random _random;
  final int minIntervalMs;
  final int maxIntervalMs;

  final StreamController<int?> _controller = StreamController<int?>.broadcast();
  Timer? _timer;
  bool _running = false;
  bool _disposed = false;

  @override
  Stream<int?> get stream => _controller.stream;

  @override
  bool get isRunning => _running;

  @override
  void start() {
    if (_disposed || _running) return;
    _running = true;
    _scheduleNext();
  }

  @override
  void pause() {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  void _scheduleNext() {
    if (!_running || _disposed) return;
    final span = math.max(1, maxIntervalMs - minIntervalMs + 1);
    final delayMs = minIntervalMs + _random.nextInt(span);
    _timer = Timer(Duration(milliseconds: delayMs), () {
      if (!_running || _disposed || _controller.isClosed) return;
      _controller.add(null);
      _scheduleNext();
    });
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    pause();
    await _controller.close();
  }
}

/// Deterministic Stream adapter for unit and widget tests using a caller-owned
/// [StreamController<int?>].
class StreamLiveDemandSource implements LiveDemandSource {
  StreamLiveDemandSource(this._stream);

  final Stream<int?> _stream;
  bool _running = true;

  @override
  Stream<int?> get stream => _stream;

  @override
  bool get isRunning => _running;

  @override
  void start() => _running = true;

  @override
  void pause() => _running = false;

  @override
  Future<void> dispose() async {
    _running = false;
  }
}
