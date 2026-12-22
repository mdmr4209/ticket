/// Domain contract for the live-demand event stream simulating other buyers.
///
/// Emits either a specific seat index (`int`) — useful for deterministic tests —
/// or `null` to signal the consumer to pick one random currently-available seat.
abstract interface class LiveDemandSource {
  Stream<int?> get stream;
  bool get isRunning;

  void start();
  void pause();
  Future<void> dispose();
}
