import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_state.dart';
import 'package:stageseat/presentation/feature/event_page/cubit/event_state.dart';

/// Feature Cubit owning Event page state, live availability conditions, and
/// tier-spotlight entry rules.
class EventCubit extends Cubit<EventState> {
  EventCubit({required BookingCubit bookingCubit})
      : _bookingCubit = bookingCubit,
        super(_fromBooking(bookingCubit.state)) {
    _sub = _bookingCubit.stream.listen(_onBookingChanged);
  }

  final BookingCubit _bookingCubit;
  StreamSubscription<BookingState>? _sub;

  static EventState _fromBooking(BookingState booking) {
    return EventState(
      isVenueLoaded: booking.isVenueLoaded,
      meta: booking.meta,
      priceByTier: booking.priceByTier,
      availableCount: booking.availableCount,
      totalSeatCount: booking.totalSeatCount,
      liveDemandActive: booking.liveDemandActive,
    );
  }

  void _onBookingChanged(BookingState booking) {
    if (isClosed) return;
    emit(_fromBooking(booking));
  }

  /// Checks whether booking entry is permitted and returns the tier to spotlight.
  bool canEnterSeatMap({SeatTier? tier}) {
    if (!state.canBook) return false;
    return tier == null || state.priceByTier.containsKey(tier);
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
