import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/features/venue/domain/entities/booking_ticket.dart';

/// Tactile perforated concert pass card with deterministic vector QR matrix.
class ConcertTicketCard extends StatelessWidget {
  const ConcertTicketCard({
    super.key,
    required this.ticket,
  });

  final BookingTicket ticket;

  @override
  Widget build(BuildContext context) {
    final primaryTier = ticket.seats.first.tier;
    final accent = AppColors.forTier(primaryTier);
    final notchOffset = 132.r;

    return ClipPath(
      clipper: _TicketNotchClipper(
        borderRadius: 22.r,
        notchRadius: 11.r,
        notchOffsetFromBottom: notchOffset,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20.r, 20.r, 20.r, 18.r),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withValues(alpha: 0.28),
                    AppColors.surfaceElevated,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 9.r,
                            vertical: 4.r,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8.r),
                            border:
                                Border.all(color: accent.withValues(alpha: 0.6)),
                          ),
                          child: Text(
                            '${primaryTier.label.toUpperCase()} ACCESS',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accent,
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.r),
                      Text(
                        'STAGESEAT',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.r),
                  Text(
                    ticket.eventName,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 4.r),
                  Text(
                    '${ticket.venueName} · Fri, 12 Feb 2027 · 7:00 PM',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5.sp,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.fromLTRB(20.r, 18.r, 20.r, 16.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _TicketMetaField(
                          label: 'PASS HOLDER',
                          value: ticket.attendeeName,
                        ),
                      ),
                      Expanded(
                        child: _TicketMetaField(
                          label: 'TOTAL PAID',
                          value:
                              CurrencyFormatter.formatBdt(ticket.pricing.total),
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.r),
                  Text(
                    'SEATS',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                  SizedBox(height: 8.r),
                  Wrap(
                    spacing: 8.r,
                    runSpacing: 8.r,
                    children: [
                      for (final seat in ticket.seats)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.r,
                            vertical: 6.r,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: AppColors.forTier(seat.tier)
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            '${seat.section} · R${seat.row} S${seat.number}',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 18.r),
              child: CustomPaint(
                size: const Size(double.infinity, 1),
                painter: _DashedDividerPainter(),
              ),
            ),

            Padding(
              padding: EdgeInsets.fromLTRB(20.r, 18.r, 20.r, 20.r),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: CustomPaint(
                      size: Size(84.r, 84.r),
                      painter: _DeterministicQrPainter(seed: ticket.bookingCode),
                    ),
                  ),
                  SizedBox(width: 16.r),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BOOKING REFERENCE',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                        SizedBox(height: 4.r),
                        Text(
                          ticket.bookingCode,
                          key: const ValueKey('ticket_booking_code'),
                          style: TextStyle(
                            color: AppColors.stageGold,
                            fontSize: 21.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        SizedBox(height: 6.r),
                        Text(
                          'Scan at Bashundhara Arena Gate A–D from 5:30 PM onwards.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5.sp,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketMetaField extends StatelessWidget {
  const _TicketMetaField({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 10.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        SizedBox(height: 3.r),
        Text(
          value,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _TicketNotchClipper extends CustomClipper<Path> {
  const _TicketNotchClipper({
    required this.borderRadius,
    required this.notchRadius,
    required this.notchOffsetFromBottom,
  });

  final double borderRadius;
  final double notchRadius;
  final double notchOffsetFromBottom;

  @override
  Path getClip(Size size) {
    final notchY = size.height - notchOffsetFromBottom;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(borderRadius),
        ),
      );
    final leftNotch = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, notchY), radius: notchRadius));
    final rightNotch = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width, notchY),
          radius: notchRadius,
        ),
      );
    return Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, path, leftNotch),
      rightNotch,
    );
  }

  @override
  bool shouldReclip(covariant _TicketNotchClipper oldClipper) =>
      oldClipper.borderRadius != borderRadius ||
      oldClipper.notchRadius != notchRadius ||
      oldClipper.notchOffsetFromBottom != notchOffsetFromBottom;
}

class _DashedDividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.2;
    const dash = 6.0;
    const gap = 5.0;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DeterministicQrPainter extends CustomPainter {
  _DeterministicQrPainter({required this.seed});

  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final paint = Paint()..color = const Color(0xFF0A0E17);

    void drawFinder(int ox, int oy) {
      for (var r = 0; r < 7; r++) {
        for (var c = 0; c < 7; c++) {
          final isOuter = r == 0 || r == 6 || c == 0 || c == 6;
          final isInner = r >= 2 && r <= 4 && c >= 2 && c <= 4;
          if (isOuter || isInner) {
            canvas.drawRect(
              Rect.fromLTWH(
                (ox + c) * cell,
                (oy + r) * cell,
                cell + 0.3,
                cell + 0.3,
              ),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    var hash = 2166136261;
    for (final codeUnit in seed.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 16777619) & 0x7FFFFFFF;
    }

    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        final inTopLeft = r < 8 && c < 8;
        final inTopRight = r < 8 && c >= grid - 8;
        final inBotLeft = r >= grid - 8 && c < 8;
        if (inTopLeft || inTopRight || inBotLeft) continue;

        hash = (hash * 1103515245 + 12345 + r * 31 + c * 17) & 0x7FFFFFFF;
        if ((hash >> 16) % 2 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.25, cell + 0.25),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
