import 'package:equatable/equatable.dart';
import 'package:stageseat/domain/entities/booking_ticket.dart';
import 'package:stageseat/domain/entities/seat.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/domain/services/pricing_calculator.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_state.dart';

enum CheckoutStatus { idle, submitting, confirmed, failed }

/// Feature state owning Checkout form inputs, validation errors, live conflict
/// guard, and booking confirmation status.
class CheckoutState extends Equatable {
  const CheckoutState({
    required this.meta,
    required this.selectedSeats,
    required this.pricing,
    required this.priceByTier,
    this.activeConflict,
    this.attendeeName = 'Arafat Rahman',
    this.attendeeEmail = 'arafat@example.com',
    this.nameError,
    this.emailError,
    this.status = CheckoutStatus.idle,
    this.confirmedTicket,
    this.submissionError,
  });

  final VenueMeta meta;
  final List<Seat> selectedSeats;
  final PricingSummary pricing;
  final Map<SeatTier, int> priceByTier;
  final SeatConflictAlert? activeConflict;
  final String attendeeName;
  final String attendeeEmail;
  final String? nameError;
  final String? emailError;
  final CheckoutStatus status;
  final BookingTicket? confirmedTicket;
  final String? submissionError;

  int get selectedCount => selectedSeats.length;
  bool get hasSelection => selectedSeats.isNotEmpty;
  bool get hasConflict => activeConflict != null;
  bool get isSubmitting => status == CheckoutStatus.submitting;
  bool get canSubmit => hasSelection && !isSubmitting;

  CheckoutState copyWith({
    VenueMeta? meta,
    List<Seat>? selectedSeats,
    PricingSummary? pricing,
    Map<SeatTier, int>? priceByTier,
    SeatConflictAlert? activeConflict,
    bool clearConflict = false,
    String? attendeeName,
    String? attendeeEmail,
    String? nameError,
    bool clearNameError = false,
    String? emailError,
    bool clearEmailError = false,
    CheckoutStatus? status,
    BookingTicket? confirmedTicket,
    String? submissionError,
    bool clearSubmissionError = false,
  }) {
    return CheckoutState(
      meta: meta ?? this.meta,
      selectedSeats: selectedSeats ?? this.selectedSeats,
      pricing: pricing ?? this.pricing,
      priceByTier: priceByTier ?? this.priceByTier,
      activeConflict:
          clearConflict ? null : (activeConflict ?? this.activeConflict),
      attendeeName: attendeeName ?? this.attendeeName,
      attendeeEmail: attendeeEmail ?? this.attendeeEmail,
      nameError: clearNameError ? null : (nameError ?? this.nameError),
      emailError: clearEmailError ? null : (emailError ?? this.emailError),
      status: status ?? this.status,
      confirmedTicket: confirmedTicket ?? this.confirmedTicket,
      submissionError: clearSubmissionError
          ? null
          : (submissionError ?? this.submissionError),
    );
  }

  @override
  List<Object?> get props => [
        meta,
        selectedSeats,
        pricing,
        priceByTier,
        activeConflict,
        attendeeName,
        attendeeEmail,
        nameError,
        emailError,
        status,
        confirmedTicket,
        submissionError,
      ];
}
