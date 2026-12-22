import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stageseat/app/theme/app_theme.dart';
import 'package:stageseat/features/booking/presentation/providers/venue_providers.dart';
import 'package:stageseat/features/booking/presentation/screens/event_screen.dart';

class StageSeatApp extends ConsumerWidget {
  const StageSeatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showPerformanceOverlay = ref.watch(performanceOverlayProvider);

    return MaterialApp(
      title: 'StageSeat',
      debugShowCheckedModeBanner: false,
      showPerformanceOverlay: showPerformanceOverlay,
      theme: AppTheme.dark,
      home: const EventScreen(),
    );
  }
}
