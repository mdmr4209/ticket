import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';
import 'package:stageseat/presentation/feature/ticket_page/widgets/concert_ticket_card.dart';
import 'package:stageseat/domain/entities/booking_ticket.dart';
import 'package:stageseat/presentation/navigation/app_router.dart';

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
            onPressed: () => AppRouter.backToEvent(context),
            icon: Icon(Icons.close_rounded, size: 22.r),
            tooltip: 'Done',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 460.r),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.r, 8.r, 20.r, 28.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 44.r,
                        height: 44.r,
                        decoration: BoxDecoration(
                          color: AppColors.selected.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.selected.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: AppColors.selected,
                          size: 26.r,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.r),
                  Text(
                    'You’re going to the show!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 4.r),
                  Text(
                    '${ticket.seats.length} ${ticket.seats.length == 1 ? 'seat' : 'seats'} locked in · Sent to ${ticket.attendeeEmail}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 22.r),
                  ConcertTicketCard(ticket: ticket),
                  SizedBox(height: 22.r),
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
                    icon: Icon(Icons.download_done_rounded, size: 19.r),
                    label: const Text('Save Pass to Device'),
                  ),
                  SizedBox(height: 10.r),
                  OutlinedButton.icon(
                    onPressed: () => AppRouter.pop(context),
                    icon: Icon(Icons.event_seat_rounded, size: 18.r),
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
