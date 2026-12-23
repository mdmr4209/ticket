import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/core/utils/responsive_utils.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_cubit.dart';
import 'package:stageseat/features/booking/presentation/cubit/booking_state.dart';
import 'package:stageseat/features/booking/presentation/cubit/performance_overlay_cubit.dart';
import 'package:stageseat/features/booking/presentation/screens/seat_map_screen.dart';
import 'package:stageseat/features/booking/presentation/widgets/event_hero_stage.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';
import 'package:stageseat/features/venue/domain/entities/venue.dart';

class EventScreen extends StatelessWidget {
  const EventScreen({super.key});

  void _openSeatMap(BuildContext context, {SeatTier? initialTier}) {
    if (initialTier != null) {
      final cubit = context.read<BookingCubit>();
      if (cubit.state.activeTierFilter != initialTier) {
        cubit.setTierFilter(initialTier);
      }
    }
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, __, ___) => const SeatMapScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final curved =
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = Responsive.isTabletWidth(constraints.maxWidth);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    EventHeroStage(height: isTablet ? 280.h : 246.h),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 18.r,
                          vertical: 10.r,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 11.r,
                                vertical: 6.r,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface.withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.graphic_eq_rounded,
                                    size: 15.r,
                                    color: AppColors.stageGold,
                                  ),
                                  SizedBox(width: 6.r),
                                  Text(
                                    'STAGESEAT',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            BlocBuilder<PerformanceOverlayCubit, bool>(
                              builder: (context, showPerf) {
                                return Tooltip(
                                  message: showPerf
                                      ? 'Hide Performance Overlay'
                                      : 'Show Performance Overlay',
                                  child: InkWell(
                                    onTap: () => context
                                        .read<PerformanceOverlayCubit>()
                                        .toggle(),
                                    borderRadius: BorderRadius.circular(20.r),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.r,
                                        vertical: 6.r,
                                      ),
                                      decoration: BoxDecoration(
                                        color: showPerf
                                            ? AppColors.accent
                                                .withValues(alpha: 0.2)
                                            : AppColors.surface
                                                .withValues(alpha: 0.72),
                                        borderRadius:
                                            BorderRadius.circular(20.r),
                                        border: Border.all(
                                          color: showPerf
                                              ? AppColors.accent
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.speed_rounded,
                                            size: 14.r,
                                            color: showPerf
                                                ? AppColors.accent
                                                : AppColors.textSecondary,
                                          ),
                                          SizedBox(width: 4.r),
                                          Text(
                                            'FPS',
                                            style: TextStyle(
                                              color: showPerf
                                                  ? AppColors.accent
                                                  : AppColors.textSecondary,
                                              fontSize: 11.sp,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20.r,
                      right: 20.r,
                      bottom: 14.r,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 960.r),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              BlocSelector<BookingCubit, BookingState,
                                  ({int available, int total})>(
                                selector: (s) => (
                                  available: s.availableCount,
                                  total: s.totalSeatCount,
                                ),
                                builder: (_, counts) => _LiveDemandPill(
                                  availableCount: counts.available,
                                  totalSeats: counts.total,
                                ),
                              ),
                              SizedBox(height: 10.r),
                              BlocSelector<BookingCubit, BookingState, String>(
                                selector: (s) => s.meta.displayEventName,
                                builder: (context, eventName) => Text(
                                  eventName,
                                  style:
                                      Theme.of(context).textTheme.displaySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 960.r),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(20.r, 6.r, 20.r, 36.r),
                      child: BlocSelector<BookingCubit, BookingState,
                          ({VenueMeta meta, Map<SeatTier, int> prices})>(
                        selector: (s) =>
                            (meta: s.meta, prices: s.priceByTier),
                        builder: (context, data) {
                          if (isTablet) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: _EventOverviewColumn(
                                    venueName: data.meta.displayVenueName,
                                    maxSeats: data.meta.maxSeatsPerOrder,
                                    onBookPressed: () => _openSeatMap(context),
                                  ),
                                ),
                                SizedBox(width: 24.r),
                                Expanded(
                                  flex: 10,
                                  child: _TierPricingSection(
                                    priceByTier: data.prices,
                                    onSelectTier: (tier) => _openSeatMap(
                                      context,
                                      initialTier: tier,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _EventOverviewColumn(
                                venueName: data.meta.displayVenueName,
                                maxSeats: data.meta.maxSeatsPerOrder,
                                onBookPressed: () => _openSeatMap(context),
                              ),
                              SizedBox(height: 24.r),
                              _TierPricingSection(
                                priceByTier: data.prices,
                                onSelectTier: (tier) => _openSeatMap(
                                  context,
                                  initialTier: tier,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveDemandPill extends StatelessWidget {
  const _LiveDemandPill({
    required this.availableCount,
    required this.totalSeats,
  });

  final int availableCount;
  final int totalSeats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.r, vertical: 5.r),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.selected.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7.r,
            height: 7.r,
            decoration: const BoxDecoration(
              color: AppColors.selected,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 7.r),
          Flexible(
            child: Text(
              'LIVE DEMAND · $availableCount of $totalSeats seats open',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventOverviewColumn extends StatelessWidget {
  const _EventOverviewColumn({
    required this.venueName,
    required this.maxSeats,
    required this.onBookPressed,
  });

  final String venueName;
  final int maxSeats;
  final VoidCallback onBookPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'An electric night of contemporary Bangla rock, orchestral fusion, and live arena visuals under one roof.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14.5.sp,
            height: 1.5,
          ),
        ),
        SizedBox(height: 18.r),
        Container(
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            children: [
              const _InfoRow(
                icon: Icons.calendar_today_rounded,
                title: 'Friday, 12 February 2027',
                subtitle: 'Doors 5:30 PM · Showtime 7:00 PM BST',
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 10.r),
                child: const Divider(height: 1, color: AppColors.borderSubtle),
              ),
              _InfoRow(
                icon: Icons.location_on_rounded,
                title: venueName,
                subtitle: '9 sections · 2,880 seats · 30 accessible spots',
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 10.r),
                child: const Divider(height: 1, color: AppColors.borderSubtle),
              ),
              const _InfoRow(
                icon: Icons.visibility_rounded,
                title: 'Live Stage Sightline Preview',
                subtitle:
                    'Hold any seat on the map to preview stage angle & acoustics',
                accent: AppColors.accent,
              ),
            ],
          ),
        ),
        SizedBox(height: 20.r),
        SizedBox(
          height: 52.r,
          child: ElevatedButton.icon(
            key: const ValueKey('select_seats_cta'),
            onPressed: onBookPressed,
            icon: Icon(Icons.event_seat_rounded, size: 20.r),
            label: Text('Select Your Seats (Up to $maxSeats)'),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accent = AppColors.stageGold,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38.r,
          height: 38.r,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(11.r),
          ),
          child: Icon(icon, size: 19.r, color: accent),
        ),
        SizedBox(width: 12.r),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 2.r),
              Text(
                subtitle,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TierPricingSection extends StatelessWidget {
  const _TierPricingSection({
    required this.priceByTier,
    required this.onSelectTier,
  });

  final Map<SeatTier, int> priceByTier;
  final ValueChanged<SeatTier> onSelectTier;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Seating Tiers',
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: 8.r),
            Flexible(
              child: Text(
                'Tap to spotlight',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.sp),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.r),
        for (final tier in SeatTier.values) ...[
          InkWell(
            onTap: () => onSelectTier(tier),
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              margin: EdgeInsets.only(bottom: 10.r),
              padding: EdgeInsets.symmetric(horizontal: 14.r, vertical: 13.r),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.forTier(tier).withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 12.r,
                    height: 32.r,
                    decoration: BoxDecoration(
                      color: AppColors.forTier(tier),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                  SizedBox(width: 12.r),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tier.label,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          tier.tagline,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatBdt(priceByTier[tier] ?? 0),
                    style: TextStyle(
                      color: AppColors.forTier(tier),
                      fontSize: 15.5.sp,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  SizedBox(width: 6.r),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18.r,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
