import 'package:equatable/equatable.dart';
import 'package:stageseat/features/venue/domain/entities/seat.dart';
import 'package:stageseat/features/venue/domain/services/pricing_calculator.dart';

class BookingTicket extends Equatable {
  const BookingTicket({
    required this.bookingCode,
    required this.confirmedAt,
    required this.attendeeName,
    required this.attendeeEmail,
    required this.eventName,
    required this.venueName,
    required this.eventDate,
    required this.seats,
    required this.pricing,
  });

  final String bookingCode;
  final DateTime confirmedAt;
  final String attendeeName;
  final String attendeeEmail;
  final String eventName;
  final String venueName;
  final DateTime eventDate;
  final List<Seat> seats;
  final PricingSummary pricing;

  @override
  List<Object?> get props => [
        bookingCode,
        confirmedAt,
        attendeeName,
        attendeeEmail,
        eventName,
        venueName,
        eventDate,
        seats,
        pricing,
      ];
}
