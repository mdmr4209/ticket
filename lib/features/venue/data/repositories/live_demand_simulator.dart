import 'dart:async';
import 'dart:math' as math;

/// Emits a tick every 2–4 seconds simulating another buyer purchasing a random
/// available seat in real time.
class LiveDemandSimulator {
  LiveDemandSimulator({
    math.Random? random,
    this.minIntervalMs = 2000,
    this.maxIntervalMs = 4000,
  }) : _random = random ?? math.Random();

  final math.Random _random;
  final int minIntervalMs;
  final int maxIntervalMs;

  Timer? _timer;
  bool _running = false;
  void Function()? _onTick;

  bool get isRunning => _running;

  void start(void Function() onTick) {
    _onTick = onTick;
    if (_running) return;
    _running = true;
    _scheduleNext();
  }

  void pause() {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  void _scheduleNext() {
    if (!_running) return;
    final span = math.max(1, maxIntervalMs - minIntervalMs + 1);
    final delayMs = minIntervalMs + _random.nextInt(span);
    _timer = Timer(Duration(milliseconds: delayMs), () {
      if (!_running) return;
      _onTick?.call();
      _scheduleNext();
    });
  }

  void dispose() {
    pause();
    _onTick = null;
  }
}
