import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/features/booking/presentation/providers/booking_notifier.dart';
import 'package:stageseat/features/booking/presentation/providers/seat_render_store.dart';
import 'package:stageseat/features/venue/data/datasources/local_venue_datasource.dart';
import 'package:stageseat/features/venue/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/features/venue/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/features/venue/domain/entities/seat_status.dart';

void main() {
  late String rawVenueJson;

  setUpAll(() {
    rawVenueJson = File('assets/data/stageseat-venue.json').readAsStringSync();
  });

  BookingNotifier createNotifier() {
    final repo = VenueRepositoryImpl();
    final store = SeatRenderStore();
    final simulator = LiveDemandSimulator(random: math.Random(42));
    final notifier = BookingNotifier(
      repository: repo,
      renderStore: store,
      demandSimulator: simulator,
      random: math.Random(42),
      autoLoad: false,
      autoStartLiveDemand: false,
    );
    notifier.initializeWithVenue(LocalVenueDataSource.parseVenueJson(rawVenueJson));
    return notifier;
  }

  group('BookingNotifier selection & conflict logic', () {
    test('enforces max 6 seats per order and toggles deselection cleanly', () {
      final notifier = createNotifier();
      addTearDown(notifier.dispose);

      final available = notifier.renderStore.seats
          .where((s) => s.status == SeatStatus.available)
          .take(7)
          .toList();

      for (var i = 0; i < 6; i++) {
        expect(notifier.toggleSeatByIndex(available[i].index), SeatTapOutcome.selected);
      }
      expect(notifier.state.selectedCount, 6);
      expect(notifier.state.isAtSeatLimit, isTrue);

      // 7th seat must be rejected
      expect(
        notifier.toggleSeatByIndex(available[6].index),
        SeatTapOutcome.limitReached,
      );
      expect(notifier.state.selectedCount, 6);
      expect(notifier.state.limitReachedCount, 1);

      // Deselect one seat -> count drops to 5
      expect(
        notifier.toggleSeatByIndex(available[0].index),
        SeatTapOutcome.deselected,
      );
      expect(notifier.state.selectedCount, 5);
    });

    test('rejects sold and blocked seats', () {
      final notifier = createNotifier();
      addTearDown(notifier.dispose);

      final soldSeat = notifier.renderStore.seats
          .firstWhere((s) => s.status == SeatStatus.sold);
      final blockedSeat = notifier.renderStore.seats
          .firstWhere((s) => s.status == SeatStatus.blocked);

      expect(notifier.toggleSeatByIndex(soldSeat.index), SeatTapOutcome.unavailable);
      expect(notifier.toggleSeatByIndex(blockedSeat.index), SeatTapOutcome.unavailable);
      expect(notifier.state.selectedCount, 0);
    });

    test('detects conflict when selected seat sells externally and recovers in 1 tap', () {
      final notifier = createNotifier();
      addTearDown(notifier.dispose);

      // Pick 2 seats
      final avail = notifier.renderStore.seats
          .where((s) => s.status == SeatStatus.available)
          .take(2)
          .toList();
      notifier.toggleSeatByIndex(avail[0].index);
      notifier.toggleSeatByIndex(avail[1].index);
      expect(notifier.state.selectedCount, 2);

      final initialAvailableCount = notifier.state.availableCount;

      // Another buyer snatches the second selected seat
      notifier.handleExternalSeatSold(avail[1].index);

      expect(notifier.state.availableCount, initialAvailableCount - 1);
      expect(notifier.renderStore.statuses[avail[1].index], SeatStatus.sold);
      // Remaining seat stays intact
      expect(notifier.state.selectedSeats.map((s) => s.index), [avail[0].index]);
      // Conflict alert + smart recovery suggestion is presented
      expect(notifier.state.activeConflict, isNotNull);
      expect(notifier.state.activeConflict!.lostSeat.index, avail[1].index);
      expect(notifier.state.activeConflict!.suggestion, isNotNull);

      // 1-tap swap restores selection count to 2 and clears alert
      final swapped = notifier.acceptConflictRecovery();
      expect(swapped, isNotNull);
      expect(notifier.state.selectedCount, 2);
      expect(notifier.state.activeConflict, isNull);
    });

    test('confirmBooking marks selected seats sold and generates concert ticket', () {
      final notifier = createNotifier();
      addTearDown(notifier.dispose);

      final seats = notifier.renderStore.seats
          .where((s) => s.status == SeatStatus.available)
          .take(2)
          .toList();
      notifier.toggleSeatByIndex(seats[0].index);
      notifier.toggleSeatByIndex(seats[1].index);
      final expectedTotal = notifier.state.pricing.total;

      final ticket = notifier.confirmBooking(
        attendeeName: 'Nadia Karim',
        attendeeEmail: 'nadia@example.com',
      );

      expect(ticket, isNotNull);
      expect(ticket!.bookingCode, startsWith('SS-'));
      expect(ticket.seats.length, 2);
      expect(ticket.pricing.total, expectedTotal);
      expect(notifier.state.selectedCount, 0);
      expect(notifier.renderStore.statuses[seats[0].index], SeatStatus.sold);
      expect(notifier.renderStore.statuses[seats[1].index], SeatStatus.sold);
    });
  });
}
