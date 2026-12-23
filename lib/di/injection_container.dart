import 'package:get_it/get_it.dart';
import 'package:stageseat/data/data_sources/local/local_venue_datasource.dart';
import 'package:stageseat/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/domain/repositories/live_demand_source.dart';
import 'package:stageseat/domain/repositories/venue_repository.dart';
import 'package:stageseat/domain/services/adjacent_seat_finder.dart';
import 'package:stageseat/domain/services/pricing_calculator.dart';
import 'package:stageseat/domain/services/seat_recovery_service.dart';
import 'package:stageseat/domain/services/sightline_calculator.dart';
import 'package:stageseat/domain/use_cases/calculate_pricing_use_case.dart';
import 'package:stageseat/domain/use_cases/compute_sightline_use_case.dart';
import 'package:stageseat/domain/use_cases/find_adjacent_seats_use_case.dart';
import 'package:stageseat/domain/use_cases/find_replacement_seat_use_case.dart';
import 'package:stageseat/domain/use_cases/load_venue_use_case.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/performance_overlay_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/seat_render_store.dart';

/// Application-wide `get_it` service locator.
final GetIt sl = GetIt.instance;

/// Centralized Clean Architecture dependency injection container registering
/// data sources, repositories, domain services, use cases, and presentation cubits.
class InjectionContainer {
  const InjectionContainer._();

  static void init({
    VenueRepository? venueRepository,
    LiveDemandSource? demandSource,
  }) {
    if (sl.isRegistered<BookingCubit>()) return;

    // 1. Data sources
    sl.registerLazySingleton<LocalVenueDataSource>(
      () => const LocalVenueDataSource(),
    );

    // 2. Repositories
    sl.registerLazySingleton<VenueRepository>(
      () => venueRepository ?? VenueRepositoryImpl(dataSource: sl()),
    );
    sl.registerFactory<LiveDemandSource>(
      () => demandSource ?? LiveDemandSimulator(),
    );

    // 3. Domain services
    sl.registerLazySingleton<PricingCalculator>(
      () => const PricingCalculator(),
    );
    sl.registerLazySingleton<SeatRecoveryService>(
      () => const SeatRecoveryService(),
    );
    sl.registerLazySingleton<SightlineCalculator>(
      () => const SightlineCalculator(),
    );
    sl.registerLazySingleton<AdjacentSeatFinder>(
      () => const AdjacentSeatFinder(),
    );

    // 4. Domain use cases
    sl.registerLazySingleton<LoadVenueUseCase>(
      () => LoadVenueUseCase(sl()),
    );
    sl.registerLazySingleton<CalculatePricingUseCase>(
      () => CalculatePricingUseCase(sl()),
    );
    sl.registerLazySingleton<FindReplacementSeatUseCase>(
      () => FindReplacementSeatUseCase(sl()),
    );
    sl.registerLazySingleton<ComputeSightlineUseCase>(
      () => ComputeSightlineUseCase(sl()),
    );
    sl.registerLazySingleton<FindAdjacentSeatsUseCase>(
      () => FindAdjacentSeatsUseCase(sl()),
    );

    // 5. Presentation layer (Cubits & Canvas store)
    sl.registerFactory<SeatRenderStore>(() => SeatRenderStore());
    sl.registerFactory<BookingCubit>(
      () => BookingCubit(
        loadVenueUseCase: sl(),
        calculatePricingUseCase: sl(),
        findReplacementSeatUseCase: sl(),
        computeSightlineUseCase: sl(),
        findAdjacentSeatsUseCase: sl(),
        renderStore: sl(),
        demandSource: sl(),
      ),
    );
    sl.registerFactory<PerformanceOverlayCubit>(
      () => PerformanceOverlayCubit(),
    );
  }

  static Future<void> reset() => sl.reset();
}
