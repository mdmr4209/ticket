import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_cubit.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_state.dart';
import 'package:stageseat/features/booking/presentation/screens/ticket_screen.dart';
import 'package:stageseat/features/booking/presentation/widgets/conflict_recovery_banner.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _nameController = TextEditingController(text: 'Arafat Rahman');
  final _emailController = TextEditingController(text: 'arafat@example.com');
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _confirmBooking() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    HapticFeedback.mediumImpact();
    final ticket = context.read<BookingCubit>().confirmBooking(
          attendeeName: _nameController.text,
          attendeeEmail: _emailController.text,
        );
    if (ticket == null) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, __, ___) => TicketScreen(ticket: ticket),
        transitionsBuilder: (_, animation, __, child) {
          final curved =
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();

    return BlocBuilder<BookingCubit, BookingState>(
      buildWhen: (prev, curr) =>
          prev.selectedSeats != curr.selectedSeats ||
          prev.pricing != curr.pricing ||
          prev.activeConflict != curr.activeConflict ||
          prev.meta != curr.meta,
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Review & Confirm'),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 720.r),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.r, 8.r, 20.r, 28.r),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.activeConflict != null) ...[
                        ConflictRecoveryBanner(
                          conflict: state.activeConflict!,
                          remainingCount: state.selectedCount,
                          onAcceptReplacement: () {
                            HapticFeedback.mediumImpact();
                            cubit.acceptConflictRecovery();
                          },
                          onDismiss: cubit.dismissConflict,
                        ),
                        SizedBox(height: 16.r),
                      ],

                      Container(
                        padding: EdgeInsets.all(16.r),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48.r,
                              height: 48.r,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.stageGold,
                                    AppColors.stageAmber,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(13.r),
                              ),
                              child: Icon(
                                Icons.music_note_rounded,
                                color: const Color(0xFF1A1204),
                                size: 26.r,
                              ),
                            ),
                            SizedBox(width: 14.r),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    state.meta.displayEventName,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  SizedBox(height: 3.r),
                                  Text(
                                    '${state.meta.displayVenueName} · Fri, 12 Feb 2027 · 7:00 PM',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12.5.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16.r),

                      Container(
                        padding: EdgeInsets.all(16.r),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Selected Seats (${state.selectedCount})',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: const Text('Change'),
                                ),
                              ],
                            ),
                            if (!state.hasSelection)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 14.r),
                                child: const Text(
                                  'No seats currently selected. Return to the seat map to pick seats.',
                                  style:
                                      TextStyle(color: AppColors.textSecondary),
                                ),
                              )
                            else ...[
                              SizedBox(height: 6.r),
                              for (final seat in state.selectedSeats)
                                Padding(
                                  padding: EdgeInsets.symmetric(vertical: 6.r),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 10.r,
                                        height: 10.r,
                                        decoration: BoxDecoration(
                                          color: AppColors.forTier(seat.tier),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      SizedBox(width: 10.r),
                                      Expanded(
                                        child: Text(
                                          '${seat.section} · ${seat.rowSeatLabel}',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 14.sp,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8.r,
                                          vertical: 2.r,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.forTier(seat.tier)
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(6.r),
                                        ),
                                        child: Text(
                                          seat.tier.label,
                                          style: TextStyle(
                                            color: AppColors.forTier(seat.tier),
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 10.r),
                                      Text(
                                        CurrencyFormatter.formatBdt(
                                          state.priceByTier[seat.tier] ?? 0,
                                        ),
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5.sp,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 12.r),
                                child: const Divider(
                                  height: 1,
                                  color: AppColors.borderSubtle,
                                ),
                              ),
                              for (final item in state.pricing.lineItems)
                                Padding(
                                  padding: EdgeInsets.symmetric(vertical: 3.r),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${item.quantity} × ${item.tier.label} (${CurrencyFormatter.formatBdt(item.unitPrice)})',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 13.sp,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 8.r),
                                      Text(
                                        CurrencyFormatter.formatBdt(
                                          item.subtotal,
                                        ),
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13.sp,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              SizedBox(height: 10.r),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Order Total',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8.r),
                                  Text(
                                    CurrencyFormatter.formatBdt(
                                      state.pricing.total,
                                    ),
                                    style: TextStyle(
                                      color: AppColors.stageGold,
                                      fontSize: 22.sp,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 16.r),

                      Container(
                        padding: EdgeInsets.all(16.r),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ticket Holder',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              SizedBox(height: 4.r),
                              Text(
                                'No payment required for this preview — your digital pass is generated instantly.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12.sp,
                                ),
                              ),
                              SizedBox(height: 14.r),
                              TextFormField(
                                controller: _nameController,
                                decoration: InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(
                                    Icons.person_outline_rounded,
                                    size: 19.r,
                                  ),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Enter your name'
                                        : null,
                              ),
                              SizedBox(height: 12.r),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: 'Email Address',
                                  prefixIcon: Icon(
                                    Icons.mail_outline_rounded,
                                    size: 19.r,
                                  ),
                                ),
                                validator: (v) =>
                                    (v == null || !v.contains('@'))
                                        ? 'Enter a valid email'
                                        : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 22.r),

                      SizedBox(
                        height: 52.r,
                        child: ElevatedButton.icon(
                          key: const ValueKey('confirm_booking_button'),
                          onPressed: state.hasSelection ? _confirmBooking : null,
                          icon: Icon(Icons.verified_rounded, size: 20.r),
                          label: Text(
                            state.hasSelection
                                ? 'Confirm Booking · ${CurrencyFormatter.formatBdt(state.pricing.total)}'
                                : 'Select Seats to Continue',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
