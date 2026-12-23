import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_state.dart';
import 'package:stageseat/presentation/feature/checkout_page/cubit/checkout_state.dart';

/// Feature Cubit owning Checkout validation rules, inline live conflict
/// handling, and ticket confirmation state transitions.
class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit({required BookingCubit bookingCubit})
      : _bookingCubit = bookingCubit,
        super(
          CheckoutState(
            meta: bookingCubit.state.meta,
            selectedSeats: bookingCubit.state.selectedSeats,
            pricing: bookingCubit.state.pricing,
            priceByTier: bookingCubit.state.priceByTier,
            activeConflict: bookingCubit.state.activeConflict,
          ),
        ) {
    _sub = _bookingCubit.stream.listen(_onBookingChanged);
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final BookingCubit _bookingCubit;
  StreamSubscription<BookingState>? _sub;

  void _onBookingChanged(BookingState booking) {
    if (isClosed) return;
    // Once confirmed, hold the confirmed ticket state cleanly while navigating.
    if (state.status == CheckoutStatus.confirmed) return;
    emit(
      state.copyWith(
        meta: booking.meta,
        selectedSeats: booking.selectedSeats,
        pricing: booking.pricing,
        priceByTier: booking.priceByTier,
        activeConflict: booking.activeConflict,
        clearConflict: booking.activeConflict == null,
      ),
    );
  }

  void onNameChanged(String value) {
    emit(
      state.copyWith(
        attendeeName: value,
        nameError: _validateName(value),
        clearNameError: _validateName(value) == null,
        clearSubmissionError: true,
      ),
    );
  }

  void onEmailChanged(String value) {
    emit(
      state.copyWith(
        attendeeEmail: value,
        emailError: _validateEmail(value),
        clearEmailError: _validateEmail(value) == null,
        clearSubmissionError: true,
      ),
    );
  }

  void acceptConflictRecovery() => _bookingCubit.acceptConflictRecovery();

  void dismissConflict() => _bookingCubit.dismissConflict();

  /// Validates attendee inputs and seat availability, then locks seats and
  /// transitions to [CheckoutStatus.confirmed] with the generated ticket.
  bool confirmBooking() {
    final nameErr = _validateName(state.attendeeName);
    final emailErr = _validateEmail(state.attendeeEmail);

    if (nameErr != null || emailErr != null) {
      emit(
        state.copyWith(
          nameError: nameErr,
          clearNameError: nameErr == null,
          emailError: emailErr,
          clearEmailError: emailErr == null,
          status: CheckoutStatus.idle,
        ),
      );
      return false;
    }

    if (!state.hasSelection) {
      emit(
        state.copyWith(
          status: CheckoutStatus.failed,
          submissionError: 'Select at least one seat before confirming.',
        ),
      );
      return false;
    }

    emit(
      state.copyWith(
        status: CheckoutStatus.submitting,
        clearSubmissionError: true,
      ),
    );

    final ticket = _bookingCubit.confirmBooking(
      attendeeName: state.attendeeName,
      attendeeEmail: state.attendeeEmail,
    );

    if (ticket == null) {
      emit(
        state.copyWith(
          status: CheckoutStatus.failed,
          submissionError:
              'Selected seats are no longer available. Please pick new seats.',
        ),
      );
      return false;
    }

    emit(
      state.copyWith(
        status: CheckoutStatus.confirmed,
        confirmedTicket: ticket,
        clearSubmissionError: true,
      ),
    );
    return true;
  }

  String? _validateName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Enter your name';
    if (trimmed.length < 2) return 'Enter at least 2 characters';
    return null;
  }

  String? _validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || !_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email';
    }
    return null;
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
