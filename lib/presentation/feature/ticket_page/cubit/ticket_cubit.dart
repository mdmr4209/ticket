import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stageseat/domain/entities/booking_ticket.dart';
import 'package:stageseat/presentation/feature/ticket_page/cubit/ticket_state.dart';

/// Feature Cubit owning Ticket screen logic & conditions (offline pass saving,
/// duplicate-save guard, and booking code copy state).
class TicketCubit extends Cubit<TicketState> {
  TicketCubit({required BookingTicket ticket})
      : super(TicketState(ticket: ticket));

  void savePassToDevice() {
    if (state.isPassSaved) {
      emit(
        state.copyWith(
          feedbackMessage: 'Pass ${state.ticket.bookingCode} is already saved',
          feedbackEventId: state.feedbackEventId + 1,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isPassSaved: true,
        feedbackMessage:
            'Pass ${state.ticket.bookingCode} saved for offline entry',
        feedbackEventId: state.feedbackEventId + 1,
      ),
    );
  }

  void markBookingCodeCopied() {
    emit(
      state.copyWith(
        isCodeCopied: true,
        feedbackMessage: 'Booking code ${state.ticket.bookingCode} copied',
        feedbackEventId: state.feedbackEventId + 1,
      ),
    );
  }
}
