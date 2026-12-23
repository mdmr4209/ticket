import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/data/data_sources/local/local_venue_datasource.dart';
import 'package:stageseat/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/use_cases/load_venue_use_case.dart';
import 'package:stageseat/presentation/feature/app/app.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/performance_overlay_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/seat_render_store.dart';
import 'package:stageseat/presentation/navigation/route_path.dart';

class _SyncVenueRepository extends VenueRepositoryImpl {
  _SyncVenueRepository(this._venue);
  final Venue _venue;

  @override
  Future<Venue> loadVenue() async => _venue;
}

void main() {
  late Venue venue;

  setUpAll(() {
    final raw = File('assets/data/stageseat-venue.json').readAsStringSync();
    venue = LocalVenueDataSource.parseVenueJson(raw);
  });

  (Widget, BookingCubit, PerformanceOverlayCubit, StreamController<int?>)
      buildTestApp({String initialRoute = RoutePath.event}) {
    final controller = StreamController<int?>.broadcast();
    final cubit = BookingCubit(
      loadVenueUseCase: LoadVenueUseCase(_SyncVenueRepository(venue)),
      renderStore: SeatRenderStore(),
      demandSource: StreamLiveDemandSource(controller.stream),
      random: math.Random(7),
      autoLoad: false,
      autoStartLiveDemand: false,
    )..initializeWithVenue(venue);

    final perfCubit = PerformanceOverlayCubit(initial: false);
    final app = StageSeatApp(
      bookingCubit: cubit,
      performanceOverlayCubit: perfCubit,
      initialRoute: initialRoute,
    );
    return (app, cubit, perfCubit, controller);
  }

  testWidgets(
      'full flow: Event -> Seat Map -> Slide Sheet -> Quick Pick -> Conflict Recovery -> Checkout -> Ticket',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (app, cubit, perfCubit, controller) = buildTestApp();
    addTearDown(() async {
      await cubit.close();
      await perfCubit.close();
      await controller.close();
    });

    await tester.pumpWidget(app);
    await tester.pump();

    // Requirement 3: No full-screen loading indicator; Event screen appears immediately.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Echoes of Dhaka Live'), findsOneWidget);

    // Enter Seat Map
    await tester.tap(find.byKey(const ValueKey('select_seats_cta')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const ValueKey('seat_map_viewport')), findsOneWidget);
    expect(find.byKey(const ValueKey('phone_stacked_layout')), findsOneWidget);

    // Bottom sheet starts tucked under the map; expand it to reveal Quick Pick
    await tester.tap(find.byKey(const ValueKey('order_sheet_drag_handle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Pick 2 adjacent seats via Quick Pick (auto-collapses sheet back under map)
    await tester.tap(find.text('Best 2 together'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('2 / 6'), findsOneWidget);
    expect(find.text('Checkout (2)'), findsOneWidget);

    // Trigger seat conflict via live-demand sheet
    await tester.tap(find.byKey(const ValueKey('live_demand_pill')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Simulate Conflict on Selected Seat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Conflict recovery banner appears with 1-tap swap
    expect(find.textContaining('was just taken'), findsOneWidget);
    await tester.tap(find.textContaining('Swap to'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('2 / 6'), findsOneWidget);

    // Open Signature Moment Stage Sightline Preview
    await tester.tap(find.text('Stage View'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('STAGE VIEW'), findsOneWidget);

    // Proceed to Checkout and Confirm Booking
    await tester.tap(find.byKey(const ValueKey('checkout_cta_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Review & Confirm'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('confirm_booking_button')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('confirm_booking_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Generated Concert Ticket screen
    expect(find.text('Booking Confirmed'), findsOneWidget);
    expect(find.byKey(const ValueKey('ticket_booking_code')), findsOneWidget);
  });

  testWidgets('renders side-by-side layout on tablet width and full-map + sheet on phone width',
      (tester) async {
    final (app, cubit, perfCubit, controller) =
        buildTestApp(initialRoute: RoutePath.seatMap);
    addTearDown(() async {
      await cubit.close();
      await perfCubit.close();
      await controller.close();
    });

    // Tablet layout (1024 x 768)
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(app);
    await tester.pump();

    expect(find.byKey(const ValueKey('tablet_side_by_side_layout')), findsOneWidget);
    expect(find.byKey(const ValueKey('phone_stacked_layout')), findsNothing);

    // Switch to Phone layout (390 x 844)
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();

    expect(find.byKey(const ValueKey('phone_stacked_layout')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet_side_by_side_layout')), findsNothing);
  });
}
