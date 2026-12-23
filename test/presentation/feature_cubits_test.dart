import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/data/data_sources/local/local_venue_datasource.dart';
import 'package:stageseat/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/domain/entities/seat_status.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/use_cases/load_venue_use_case.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/seat_render_store.dart';
import 'package:stageseat/presentation/feature/checkout_page/cubit/checkout_cubit.dart';
import 'package:stageseat/presentation/feature/checkout_page/cubit/checkout_state.dart';
import 'package:stageseat/presentation/feature/event_page/cubit/event_cubit.dart';
import 'package:stageseat/presentation/feature/seat_map_page/cubit/seat_map_cubit.dart';
import 'package:stageseat/presentation/feature/ticket_page/cubit/ticket_cubit.dart';

class _SyncVenueRepo extends VenueRepositoryImpl {
  _SyncVenueRepo(this._venue);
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

  (BookingCubit, StreamController<int?>) createSession() {
    final controller = StreamController<int?>.broadcast();
    final bookingCubit = BookingCubit(
      loadVenueUseCase: LoadVenueUseCase(_SyncVenueRepo(venue)),
      renderStore: SeatRenderStore(),
      demandSource: StreamLiveDemandSource(controller.stream),
      random: math.Random(11),
      autoLoad: false,
      autoStartLiveDemand: true,
    )..initializeWithVenue(venue);
    return (bookingCubit, controller);
  }

  group('Feature-wise Cubits', () {
    test('EventCubit projects live demand and enforces booking entry conditions',
        () async {
      final (bookingCubit, controller) = createSession();
      final eventCubit = EventCubit(bookingCubit: bookingCubit);
      addTearDown(() async {
        await eventCubit.close();
        await bookingCubit.close();
        await controller.close();
      });

      final initialOpen = eventCubit.state.availableCount;
      expect(eventCubit.state.canBook, isTrue);
      expect(eventCubit.state.isSoldOut, isFalse);
      expect(eventCubit.canEnterSeatMap(tier: SeatTier.platinum), isTrue);
      expect(eventCubit.state.demandBadgeLabel, contains('$initialOpen'));

      // Live seat sale updates EventCubit reactively
      controller.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(eventCubit.state.availableCount, initialOpen - 1);
    });

    test(
        'SeatMapCubit owns filters, Quick Pick, sightline cycling, and zone geometry',
        () async {
      final (bookingCubit, controller) = createSession();
      final seatMapCubit = SeatMapCubit(
        bookingCubit: bookingCubit,
        initialTierFilter: SeatTier.platinum,
      );
      addTearDown(() async {
        await seatMapCubit.close();
        await bookingCubit.close();
        await controller.close();
      });

      expect(seatMapCubit.state.activeTierFilter, SeatTier.platinum);
      expect(seatMapCubit.state.isFiltered, isTrue);

      // Quick pick respects active Platinum spotlight
      final picked = seatMapCubit.pickBestSeatsTogether(2);
      await Future<void>.delayed(Duration.zero);
      expect(picked.length, 2);
      expect(picked.every((s) => s.tier == SeatTier.platinum), isTrue);
      expect(seatMapCubit.state.selectedCount, 2);
      expect(seatMapCubit.state.canCycleSightline, isTrue);

      // Sightline inspection & cycling
      seatMapCubit.inspectSightlineForSeat(picked.first.index);
      expect(
        seatMapCubit.state.focusedSightline?.seat.index,
        picked.first.index,
      );
      seatMapCubit.cycleSelectedSightline();
      expect(
        seatMapCubit.state.focusedSightline?.seat.index,
        picked.last.index,
      );

      // Zone quick-nav geometry
      final floorBounds = seatMapCubit.boundsForZonePrefix('FLOOR');
      expect(floorBounds, isNotNull);
      expect(floorBounds!.width, greaterThan(0));

      // Toggle filter off & accessible filter on
      seatMapCubit.setTierFilter(SeatTier.platinum);
      expect(seatMapCubit.state.activeTierFilter, isNull);
      seatMapCubit.toggleAccessibleOnly();
      expect(seatMapCubit.state.accessibleOnly, isTrue);
      expect(seatMapCubit.state.isFiltered, isTrue);
    });

    test(
        'CheckoutCubit validates fields, guards empty selection, and confirms booking',
        () async {
      final (bookingCubit, controller) = createSession();
      final checkoutCubit = CheckoutCubit(bookingCubit: bookingCubit);
      addTearDown(() async {
        await checkoutCubit.close();
        await bookingCubit.close();
        await controller.close();
      });

      // Empty selection blocks confirmation
      expect(checkoutCubit.state.canSubmit, isFalse);
      expect(checkoutCubit.confirmBooking(), isFalse);
      expect(checkoutCubit.state.status, CheckoutStatus.failed);
      expect(checkoutCubit.state.submissionError, isNotNull);

      // Pick a seat -> CheckoutCubit updates reactively
      final seat = bookingCubit.renderStore.seats
          .firstWhere((s) => s.status == SeatStatus.available);
      bookingCubit.toggleSeatByIndex(seat.index);
      await Future<void>.delayed(Duration.zero);
      expect(checkoutCubit.state.hasSelection, isTrue);
      expect(checkoutCubit.state.canSubmit, isTrue);

      // Invalid name/email caught by CheckoutCubit validation
      checkoutCubit.onNameChanged(' ');
      checkoutCubit.onEmailChanged('not-an-email');
      expect(checkoutCubit.confirmBooking(), isFalse);
      expect(checkoutCubit.state.nameError, isNotNull);
      expect(checkoutCubit.state.emailError, isNotNull);

      // Valid inputs confirm cleanly and emit CheckoutStatus.confirmed
      checkoutCubit.onNameChanged('Rayhan Ahmed');
      checkoutCubit.onEmailChanged('rayhan@example.com');
      expect(checkoutCubit.confirmBooking(), isTrue);
      expect(checkoutCubit.state.status, CheckoutStatus.confirmed);
      expect(checkoutCubit.state.confirmedTicket, isNotNull);
      expect(checkoutCubit.state.confirmedTicket!.attendeeName, 'Rayhan Ahmed');
    });

    test('TicketCubit manages pass save guard, copy state, and seat subtitle',
        () async {
      final (bookingCubit, controller) = createSession();
      addTearDown(() async {
        await bookingCubit.close();
        await controller.close();
      });

      final seat = bookingCubit.renderStore.seats
          .firstWhere((s) => s.status == SeatStatus.available);
      bookingCubit.toggleSeatByIndex(seat.index);
      final ticket = bookingCubit.confirmBooking(
        attendeeName: 'Test Guest',
        attendeeEmail: 'guest@example.com',
      )!;

      final ticketCubit = TicketCubit(ticket: ticket);
      addTearDown(ticketCubit.close);

      expect(ticketCubit.state.seatCount, 1);
      expect(ticketCubit.state.seatCountSubtitle, startsWith('1 seat locked'));
      expect(ticketCubit.state.isPassSaved, isFalse);

      ticketCubit.savePassToDevice();
      expect(ticketCubit.state.isPassSaved, isTrue);
      expect(ticketCubit.state.feedbackEventId, 1);
      expect(ticketCubit.state.saveButtonLabel, 'Pass Saved to Device');

      // Duplicate save tap does not break state and emits "already saved" notice
      ticketCubit.savePassToDevice();
      expect(ticketCubit.state.feedbackEventId, 2);
      expect(ticketCubit.state.feedbackMessage, contains('already saved'));

      ticketCubit.markBookingCodeCopied();
      expect(ticketCubit.state.isCodeCopied, isTrue);
      expect(ticketCubit.state.feedbackEventId, 3);
    });
  });
}
