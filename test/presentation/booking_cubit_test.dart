import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:stageseat/data/data_sources/local/local_venue_datasource.dart';
import 'package:stageseat/data/repositories/live_demand_simulator.dart';
import 'package:stageseat/data/repositories/venue_repository_impl.dart';
import 'package:stageseat/di/injection_container.dart';
import 'package:stageseat/domain/entities/seat_status.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/use_cases/load_venue_use_case.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/seat_render_store.dart';

class _InMemoryVenueRepository extends VenueRepositoryImpl {
  _InMemoryVenueRepository(this._venue);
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

  (BookingCubit, StreamController<int?>) createCubit() {
    final controller = StreamController<int?>.broadcast();
    final cubit = BookingCubit(
      loadVenueUseCase: LoadVenueUseCase(_InMemoryVenueRepository(venue)),
      renderStore: SeatRenderStore(),
      demandSource: StreamLiveDemandSource(controller.stream),
      random: math.Random(42),
      autoLoad: false,
      autoStartLiveDemand: true,
    );
    cubit.initializeWithVenue(venue);
    return (cubit, controller);
  }

  group('BookingCubit (Cubit + Stream)', () {
    test('enforces max 6 seats per order and toggles deselection cleanly', () async {
      final (cubit, controller) = createCubit();
      addTearDown(() async {
        await cubit.close();
        await controller.close();
      });

      final available = cubit.renderStore.seats
          .where((s) => s.status == SeatStatus.available)
          .take(7)
          .toList();

      for (var i = 0; i < 6; i++) {
        expect(cubit.toggleSeatByIndex(available[i].index), SeatTapOutcome.selected);
      }
      expect(cubit.state.selectedCount, 6);
      expect(cubit.state.isAtSeatLimit, isTrue);

      // 7th seat must be rejected
      expect(
        cubit.toggleSeatByIndex(available[6].index),
        SeatTapOutcome.limitReached,
      );
      expect(cubit.state.selectedCount, 6);
      expect(cubit.state.limitReachedCount, 1);

      // Deselect one seat -> count drops to 5
      expect(
        cubit.toggleSeatByIndex(available[0].index),
        SeatTapOutcome.deselected,
      );
      expect(cubit.state.selectedCount, 5);
    });

    test('rejects sold and blocked seats', () async {
      final (cubit, controller) = createCubit();
      addTearDown(() async {
        await cubit.close();
        await controller.close();
      });

      final soldSeat = cubit.renderStore.seats
          .firstWhere((s) => s.status == SeatStatus.sold);
      final blockedSeat = cubit.renderStore.seats
          .firstWhere((s) => s.status == SeatStatus.blocked);

      expect(cubit.toggleSeatByIndex(soldSeat.index), SeatTapOutcome.unavailable);
      expect(cubit.toggleSeatByIndex(blockedSeat.index), SeatTapOutcome.unavailable);
      expect(cubit.state.selectedCount, 0);
    });

    test('live Stream stealing a selected seat emits atomic conflict with monotonic eventId and recovers in 1 tap', () async {
      final (cubit, controller) = createCubit();
      addTearDown(() async {
        await cubit.close();
        await controller.close();
      });

      final avail = cubit.renderStore.seats
          .where((s) => s.status == SeatStatus.available)
          .take(3)
          .toList();
      cubit.toggleSeatByIndex(avail[0].index);
      cubit.toggleSeatByIndex(avail[1].index);
      expect(cubit.state.selectedCount, 2);

      final initialAvailableCount = cubit.state.availableCount;

      // Push live sale through the injected Stream (deterministic)
      controller.add(avail[1].index);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.availableCount, initialAvailableCount - 1);
      expect(cubit.renderStore.statuses[avail[1].index], SeatStatus.sold);
      expect(cubit.state.selectedSeats.map((s) => s.index), [avail[0].index]);
      expect(cubit.state.activeConflict, isNotNull);
      expect(cubit.state.activeConflict!.eventId, 1);
      expect(cubit.state.activeConflict!.lostSeat.index, avail[1].index);
      expect(cubit.state.activeConflict!.suggestion, isNotNull);

      // 1-tap swap restores selection count to 2 and clears alert
      final swapped = cubit.acceptConflictRecovery();
      expect(swapped, isNotNull);
      expect(cubit.state.selectedCount, 2);
      expect(cubit.state.activeConflict, isNull);

      // A second conflict increments monotonic eventId cleanly
      controller.add(avail[0].index);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.activeConflict?.eventId, 2);
    });

    test('live Stream random tick (null) marks one available seat sold in O(1)', () async {
      final (cubit, controller) = createCubit();
      addTearDown(() async {
        await cubit.close();
        await controller.close();
      });

      final before = cubit.state.availableCount;
      controller.add(null);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.availableCount, before - 1);
      expect(cubit.state.recentSalesCount, 1);
    });

    test('confirmBooking locks seats sold, ignores subsequent stream mutations, and generates ticket', () async {
      final (cubit, controller) = createCubit();
      addTearDown(() async {
        await cubit.close();
        await controller.close();
      });

      final seats = cubit.renderStore.seats
          .where((s) => s.status == SeatStatus.available)
          .take(2)
          .toList();
      cubit.toggleSeatByIndex(seats[0].index);
      cubit.toggleSeatByIndex(seats[1].index);
      final expectedTotal = cubit.state.pricing.total;

      final ticket = cubit.confirmBooking(
        attendeeName: 'Nadia Karim',
        attendeeEmail: 'nadia@example.com',
      );

      expect(ticket, isNotNull);
      expect(ticket!.bookingCode, startsWith('SS-'));
      expect(ticket.seats.length, 2);
      expect(ticket.pricing.total, expectedTotal);
      expect(cubit.state.selectedCount, 0);
      expect(cubit.renderStore.statuses[seats[0].index], SeatStatus.sold);
      expect(cubit.renderStore.statuses[seats[1].index], SeatStatus.sold);

      // Late stream event targeting an already-confirmed seat is safely ignored
      final availableAfterConfirm = cubit.state.availableCount;
      controller.add(seats[0].index);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.availableCount, availableAfterConfirm);
      expect(cubit.state.activeConflict, isNull);
    });

    test('InjectionContainer resolves BookingCubit and UseCases via get_it', () async {
      final controller = StreamController<int?>.broadcast();
      await InjectionContainer.reset();
      InjectionContainer.init(
        venueRepository: _InMemoryVenueRepository(venue),
        demandSource: StreamLiveDemandSource(controller.stream),
      );

      final cubit = sl<BookingCubit>();
      addTearDown(() async {
        await cubit.close();
        await controller.close();
        await InjectionContainer.reset();
      });

      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isVenueLoaded, isTrue);
      expect(cubit.state.totalSeatCount, 2880);
    });
  });
}
