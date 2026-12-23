import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:stageseat/domain/entities/booking_ticket.dart';
import 'package:stageseat/domain/entities/seat_tier.dart';
import 'package:stageseat/presentation/feature/checkout_page/view/checkout_screen.dart';
import 'package:stageseat/presentation/feature/event_page/view/event_screen.dart';
import 'package:stageseat/presentation/feature/seat_map_page/view/seat_map_screen.dart';
import 'package:stageseat/presentation/feature/ticket_page/view/ticket_screen.dart';
import 'package:stageseat/presentation/navigation/route_path.dart';

/// Centralized `go_router` configuration and typed navigation helpers.
class AppRouter {
  const AppRouter._();

  static GoRouter create({String initialLocation = RoutePath.event}) {
    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: RoutePath.event,
          builder: (_, __) => const EventScreen(),
        ),
        GoRoute(
          path: RoutePath.seatMap,
          pageBuilder: (_, state) {
            final initialTier =
                state.extra is SeatTier ? state.extra as SeatTier : null;
            return CustomTransitionPage<void>(
              key: state.pageKey,
              transitionDuration: const Duration(milliseconds: 300),
              reverseTransitionDuration: const Duration(milliseconds: 240),
              child: SeatMapScreen(initialTierFilter: initialTier),
              transitionsBuilder: (_, animation, __, child) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                );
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
            );
          },
        ),
        GoRoute(
          path: RoutePath.checkout,
          builder: (_, __) => const CheckoutScreen(),
        ),
        GoRoute(
          path: RoutePath.ticket,
          redirect: (_, state) =>
              state.extra is BookingTicket ? null : RoutePath.event,
          pageBuilder: (_, state) {
            final ticket = state.extra as BookingTicket;
            return CustomTransitionPage<void>(
              key: state.pageKey,
              transitionDuration: const Duration(milliseconds: 340),
              child: TicketScreen(ticket: ticket),
              transitionsBuilder: (_, animation, __, child) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                );
                return FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
                    child: child,
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  static void toSeatMap(BuildContext context, {SeatTier? initialTier}) {
    if (context.mounted) {
      context.push(RoutePath.seatMap, extra: initialTier);
    }
  }

  static void toCheckout(BuildContext context) {
    if (context.mounted) {
      context.push(RoutePath.checkout);
    }
  }

  static void replaceWithTicket(BuildContext context, BookingTicket ticket) {
    if (context.mounted) {
      context.pushReplacement(RoutePath.ticket, extra: ticket);
    }
  }

  static void backToEvent(BuildContext context) {
    if (context.mounted) {
      context.go(RoutePath.event);
    }
  }

  static void pop(BuildContext context) {
    if (context.mounted && context.canPop()) {
      context.pop();
    }
  }
}
