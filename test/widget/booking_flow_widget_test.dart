import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/app/app.dart';
import 'package:stageseat/features/booking/presentation/providers/booking_notifier.dart';
import 'package:stageseat/features/booking/presentation/providers/seat_render_store.dart';
import 'package:stageseat/features/booking/presentation/providers/venue_providers.dart';
import 'package:stageseat/features/booking/presentation/screens/seat_map_screen.dart';
import 'package:stageseat/features/venue/data/datasources/local_venue_datasource.dart';
import 'package:stageseat/features/venue/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/features/venue/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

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

  ProviderScope buildTestApp({required Widget child}) {
    final store = SeatRenderStore();
    final repo = _SyncVenueRepository(venue);
    final simulator = LiveDemandSimulator(random: math.Random(7));
    return ProviderScope(
      overrides: [
        venueRepositoryProvider.overrideWithValue(repo),
        seatRenderStoreProvider.overrideWithValue(store),
        liveDemandSimulatorProvider.overrideWithValue(simulator),
        bookingProvider.overrideWith((ref) {
          final notifier = BookingNotifier(
            repository: repo,
            renderStore: store,
            demandSimulator: simulator,
            random: math.Random(7),
            autoLoad: false,
            autoStartLiveDemand: false,
          );
          notifier.initializeWithVenue(venue);
          return notifier;
        }),
      ],
      child: child,
    );
  }

  testWidgets('full flow: Event -> Seat Map -> Quick Pick -> Conflict Recovery -> Checkout -> Ticket',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestApp(child: const StageSeatApp()));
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

    // Bottom sheet starts tucked compactly under the map; expand it to reveal Quick Pick
    await tester.tap(find.byKey(const ValueKey('order_sheet_drag_handle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Pick 2 adjacent seats via Quick Pick (which also collapses the sheet back under the map)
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

  testWidgets('renders side-by-side layout on tablet width and stacked layout on phone width',
      (tester) async {
    // Tablet layout (1024 x 768)
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      buildTestApp(
        child: const MaterialApp(home: SeatMapScreen()),
      ),
    );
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
