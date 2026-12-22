import 'package:flutter/material.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/features/booking/presentation/widgets/concert_ticket_card.dart';
import 'package:stageseat/features/venue/domain/entities/booking_ticket.dart';

class TicketScreen extends StatelessWidget {
  const TicketScreen({
    super.key,
    required this.ticket,
  });

  final BookingTicket ticket;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Booking Confirmed'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Done',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.selected.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.selected.withValues(alpha: 0.55),
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: AppColors.selected,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'You’re going to the show!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ticket.seats.length} ${ticket.seats.length == 1 ? 'seat' : 'seats'} locked in · Sent to ${ticket.attendeeEmail}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 22),
                  ConcertTicketCard(ticket: ticket),
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Pass ${ticket.bookingCode} saved for offline entry',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.download_done_rounded, size: 19),
                    label: const Text('Save Pass to Device'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.event_seat_rounded, size: 18),
                    label: const Text('Book More Seats'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
