import 'package:equatable/equatable.dart';
import 'package:stageseat/domain/entities/booking_ticket.dart';

/// Feature state owning Ticket pass save/copy conditions and user feedback.
class TicketState extends Equatable {
  const TicketState({
    required this.ticket,
    this.isPassSaved = false,
    this.isCodeCopied = false,
    this.feedbackMessage,
    this.feedbackEventId = 0,
  });

  final BookingTicket ticket;
  final bool isPassSaved;
  final bool isCodeCopied;
  final String? feedbackMessage;
  final int feedbackEventId;

  int get seatCount => ticket.seats.length;

  String get seatCountSubtitle =>
      '$seatCount ${seatCount == 1 ? 'seat' : 'seats'} locked in · Sent to ${ticket.attendeeEmail}';

  String get saveButtonLabel =>
      isPassSaved ? 'Pass Saved to Device' : 'Save Pass to Device';

  TicketState copyWith({
    BookingTicket? ticket,
    bool? isPassSaved,
    bool? isCodeCopied,
    String? feedbackMessage,
    int? feedbackEventId,
  }) {
    return TicketState(
      ticket: ticket ?? this.ticket,
      isPassSaved: isPassSaved ?? this.isPassSaved,
      isCodeCopied: isCodeCopied ?? this.isCodeCopied,
      feedbackMessage: feedbackMessage ?? this.feedbackMessage,
      feedbackEventId: feedbackEventId ?? this.feedbackEventId,
    );
  }

  @override
  List<Object?> get props => [
        ticket,
        isPassSaved,
        isCodeCopied,
        feedbackMessage,
        feedbackEventId,
      ];
}
