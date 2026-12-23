import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/di/injection_container.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/checkout_page/cubit/checkout_cubit.dart';
import 'package:stageseat/presentation/feature/checkout_page/cubit/checkout_state.dart';
import 'package:stageseat/presentation/feature/seat_map_page/widgets/conflict_recovery_banner.dart';
import 'package:stageseat/presentation/navigation/app_router.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CheckoutCubit>(
      create: (context) =>
          sl<CheckoutCubit>(param1: context.read<BookingCubit>()),
      child: const _CheckoutView(),
    );
  }
}

class _CheckoutView extends StatefulWidget {
  const _CheckoutView();

  @override
  State<_CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<_CheckoutView> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    final initial = context.read<CheckoutCubit>().state;
    _nameController = TextEditingController(text: initial.attendeeName);
    _emailController = TextEditingController(text: initial.attendeeEmail);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    HapticFeedback.mediumImpact();
    context.read<CheckoutCubit>().confirmBooking();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CheckoutCubit>();

    return BlocConsumer<CheckoutCubit, CheckoutState>(
      listenWhen: (prev, curr) =>
          prev.status != curr.status &&
          curr.status == CheckoutStatus.confirmed &&
          curr.confirmedTicket != null,
      listener: (context, state) {
        AppRouter.replaceWithTicket(context, state.confirmedTicket!);
      },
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
                      if (state.hasConflict) ...[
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
                      if (state.submissionError != null) ...[
                        Container(
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color: AppColors.conflict.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: AppColors.conflict.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.conflict,
                                size: 18.r,
                              ),
                              SizedBox(width: 8.r),
                              Expanded(
                                child: Text(
                                  state.submissionError!,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 14.r),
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
                                color: AppColors.stageGold,
                                borderRadius: BorderRadius.circular(13.r),
                              ),
                              child: Icon(
                                Icons.music_note_rounded,
                                color: Colors.white,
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
                                  onPressed: () => AppRouter.pop(context),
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
                            TextField(
                              controller: _nameController,
                              onChanged: cubit.onNameChanged,
                              decoration: InputDecoration(
                                labelText: 'Full Name',
                                errorText: state.nameError,
                                prefixIcon: Icon(
                                  Icons.person_outline_rounded,
                                  size: 19.r,
                                ),
                              ),
                            ),
                            SizedBox(height: 12.r),
                            TextField(
                              controller: _emailController,
                              onChanged: cubit.onEmailChanged,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: 'Email Address',
                                errorText: state.emailError,
                                prefixIcon: Icon(
                                  Icons.mail_outline_rounded,
                                  size: 19.r,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 22.r),
                      SizedBox(
                        height: 52.r,
                        child: ElevatedButton.icon(
                          key: const ValueKey('confirm_booking_button'),
                          onPressed: state.canSubmit ? _submit : null,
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
