import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/app/theme/app_theme.dart';
import 'package:stageseat/core/utils/responsive_utils.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_cubit.dart';
import 'package:stageseat/features/booking/presentation/cubit/performance_overlay_cubit.dart';
import 'package:stageseat/features/booking/presentation/cubit/seat_render_store.dart';
import 'package:stageseat/features/booking/presentation/screens/event_screen.dart';
import 'package:stageseat/features/venue/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/features/venue/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/features/venue/domain/repositories/live_demand_source.dart';
import 'package:stageseat/features/venue/domain/repositories/venue_repository.dart';

class StageSeatApp extends StatelessWidget {
  const StageSeatApp({
    super.key,
    this.venueRepository,
    this.demandSource,
    this.bookingCubit,
    this.performanceOverlayCubit,
    this.home,
  });

  final VenueRepository? venueRepository;
  final LiveDemandSource? demandSource;
  final BookingCubit? bookingCubit;
  final PerformanceOverlayCubit? performanceOverlayCubit;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    final bookingProvider = bookingCubit != null
        ? BlocProvider<BookingCubit>.value(value: bookingCubit!)
        : BlocProvider<BookingCubit>(
            create: (_) => BookingCubit(
              repository: venueRepository ?? VenueRepositoryImpl(),
              renderStore: SeatRenderStore(),
              demandSource: demandSource ?? LiveDemandSimulator(),
            ),
          );

    final perfProvider = performanceOverlayCubit != null
        ? BlocProvider<PerformanceOverlayCubit>.value(
            value: performanceOverlayCubit!,
          )
        : BlocProvider<PerformanceOverlayCubit>(
            create: (_) => PerformanceOverlayCubit(),
          );

    return MultiBlocProvider(
      providers: [
        bookingProvider,
        perfProvider,
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ScreenUtilInit(
            designSize: Responsive.designSizeFor(constraints),
            minTextAdapt: true,
            splitScreenMode: true,
            rebuildFactor: RebuildFactors.size,
            fontSizeResolver: Responsive.fontSizeResolver,
            builder: (context, child) {
              return BlocBuilder<PerformanceOverlayCubit, bool>(
                builder: (context, showPerformanceOverlay) {
                  return MaterialApp(
                    title: 'StageSeat',
                    debugShowCheckedModeBanner: false,
                    showPerformanceOverlay: showPerformanceOverlay,
                    theme: AppTheme.light,
                    home: child,
                  );
                },
              );
            },
            child: home ?? const EventScreen(),
          );
        },
      ),
    );
  }
}
