import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:stageseat/core/utils/responsive_utils.dart';
import 'package:stageseat/di/injection_container.dart';
import 'package:stageseat/presentation/config/themes/app_theme.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/performance_overlay_cubit.dart';
import 'package:stageseat/presentation/navigation/app_router.dart';
import 'package:stageseat/presentation/navigation/route_path.dart';

class StageSeatApp extends StatefulWidget {
  const StageSeatApp({
    super.key,
    this.bookingCubit,
    this.performanceOverlayCubit,
    this.initialRoute = RoutePath.event,
  });

  final BookingCubit? bookingCubit;
  final PerformanceOverlayCubit? performanceOverlayCubit;
  final String initialRoute;

  @override
  State<StageSeatApp> createState() => _StageSeatAppState();
}

class _StageSeatAppState extends State<StageSeatApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    if (widget.bookingCubit == null || widget.performanceOverlayCubit == null) {
      InjectionContainer.init();
    }
    _router = AppRouter.create(initialLocation: widget.initialRoute);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = widget.bookingCubit != null
        ? BlocProvider<BookingCubit>.value(value: widget.bookingCubit!)
        : BlocProvider<BookingCubit>(
            create: (_) => sl<BookingCubit>(),
          );

    final perfProvider = widget.performanceOverlayCubit != null
        ? BlocProvider<PerformanceOverlayCubit>.value(
            value: widget.performanceOverlayCubit!,
          )
        : BlocProvider<PerformanceOverlayCubit>(
            create: (_) => sl<PerformanceOverlayCubit>(),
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
            builder: (context, _) {
              return BlocBuilder<PerformanceOverlayCubit, bool>(
                builder: (context, showPerformanceOverlay) {
                  return MaterialApp.router(
                    title: 'StageSeat',
                    debugShowCheckedModeBanner: false,
                    showPerformanceOverlay: showPerformanceOverlay,
                    theme: AppTheme.light,
                    routerConfig: _router,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
