import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stageseat/features/booking/presentation/providers/booking_notifier.dart';
import 'package:stageseat/features/booking/presentation/providers/booking_state.dart';
import 'package:stageseat/features/booking/presentation/providers/seat_render_store.dart';
import 'package:stageseat/features/venue/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/features/venue/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/features/venue/domain/repositories/venue_repository.dart';

/// Allows enabling Flutter's built-in Performance Overlay at runtime or via
/// `--dart-define=PERF_OVERLAY=true` for profile-mode recording.
final performanceOverlayProvider = StateProvider<bool>(
  (ref) => const bool.fromEnvironment('PERF_OVERLAY', defaultValue: false),
);

final venueRepositoryProvider = Provider<VenueRepository>(
  (ref) => VenueRepositoryImpl(),
);

final seatRenderStoreProvider = Provider<SeatRenderStore>((ref) {
  final store = SeatRenderStore();
  ref.onDispose(store.dispose);
  return store;
});

final liveDemandSimulatorProvider = Provider<LiveDemandSimulator>((ref) {
  final simulator = LiveDemandSimulator();
  ref.onDispose(simulator.dispose);
  return simulator;
});

final bookingProvider = StateNotifierProvider<BookingNotifier, BookingState>((ref) {
  return BookingNotifier(
    repository: ref.watch(venueRepositoryProvider),
    renderStore: ref.watch(seatRenderStoreProvider),
    demandSimulator: ref.watch(liveDemandSimulatorProvider),
  );
});
