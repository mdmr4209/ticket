import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/core/utils/currency_formatter.dart';
import 'package:stageseat/core/utils/responsive_utils.dart';
import 'package:stageseat/di/injection_container.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/domain/entities/venue.dart';
import 'package:stageseat/presentation/config/themes/app_colors.dart';
import 'package:stageseat/presentation/feature/booking/cubit/booking_cubit.dart';
import 'package:stageseat/presentation/feature/booking/cubit/performance_overlay_cubit.dart';
import 'package:stageseat/presentation/feature/event_page/cubit/event_cubit.dart';
import 'package:stageseat/presentation/feature/event_page/cubit/event_state.dart';
import 'package:stageseat/presentation/feature/event_page/widgets/event_hero_stage.dart';
import 'package:stageseat/presentation/navigation/app_router.dart';

class EventScreen extends StatelessWidget {
  const EventScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<EventCubit>(
      create: (context) => sl<EventCubit>(param1: context.read<BookingCubit>()),
      child: const _EventView(),
    );
  }
}

class _EventView extends StatelessWidget {
  const _EventView();

  void _openSeatMap(BuildContext context, {SeatTier? initialTier}) {
    final eventCubit = context.read<EventCubit>();
    if (!eventCubit.canEnterSeatMap(tier: initialTier)) return;
    AppRouter.toSeatMap(context, initialTier: initialTier);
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
                              BlocSelector<
                                  EventCubit,
                                  EventState,
                                  ({
                                    String label,
                                    bool isSoldOut,
                                    bool isLow,
                                  })>(
                                selector: (s) => (
                                  label: s.demandBadgeLabel,
                                  isSoldOut: s.isSoldOut,
                                  isLow: s.isLowAvailability,
                                ),
                                builder: (_, badge) => _LiveDemandPill(
                                  label: badge.label,
                                  isSoldOut: badge.isSoldOut,
                                  isLowAvailability: badge.isLow,
                                ),
                              ),
                              SizedBox(height: 10.r),
                              BlocSelector<EventCubit, EventState, String>(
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
                      child: BlocSelector<
                          EventCubit,
                          EventState,
                          ({
                            VenueMeta meta,
                            Map<SeatTier, int> prices,
                            bool canBook,
                            String ctaLabel,
                          })>(
                        selector: (s) => (
                          meta: s.meta,
                          prices: s.priceByTier,
                          canBook: s.canBook,
                          ctaLabel: s.ctaLabel,
                        ),
                        builder: (context, data) {
                          if (isTablet) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: _EventOverviewColumn(
                                    venueName: data.meta.displayVenueName,
                                    ctaLabel: data.ctaLabel,
                                    onBookPressed: data.canBook
                                        ? () => _openSeatMap(context)
                                        : null,
                                  ),
                                ),
                                SizedBox(width: 24.r),
                                Expanded(
                                  flex: 10,
                                  child: _TierPricingSection(
                                    priceByTier: data.prices,
                                    enabled: data.canBook,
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
                                ctaLabel: data.ctaLabel,
                                onBookPressed: data.canBook
                                    ? () => _openSeatMap(context)
                                    : null,
                              ),
                              SizedBox(height: 24.r),
                              _TierPricingSection(
                                priceByTier: data.prices,
                                enabled: data.canBook,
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
    required this.label,
    required this.isSoldOut,
    required this.isLowAvailability,
  });

  final String label;
  final bool isSoldOut;
  final bool isLowAvailability;

  @override
  Widget build(BuildContext context) {
    final dotColor = isSoldOut
        ? AppColors.conflict
        : isLowAvailability
            ? AppColors.stageGold
            : AppColors.selected;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.r, vertical: 5.r),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: dotColor.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7.r,
            height: 7.r,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 7.r),
          Flexible(
            child: Text(
              label,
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
    required this.ctaLabel,
    required this.onBookPressed,
  });

  final String venueName;
  final String ctaLabel;
  final VoidCallback? onBookPressed;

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
            label: Text(ctaLabel),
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
    required this.enabled,
    required this.onSelectTier,
  });

  final Map<SeatTier, int> priceByTier;
  final bool enabled;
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
            onTap: enabled ? () => onSelectTier(tier) : null,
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
