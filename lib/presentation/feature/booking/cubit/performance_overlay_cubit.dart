import 'package:flutter_bloc/flutter_bloc.dart';

/// Controls Flutter's built-in Performance Overlay at runtime or via
/// `--dart-define=PERF_OVERLAY=true` for profile-mode recording.
class PerformanceOverlayCubit extends Cubit<bool> {
  PerformanceOverlayCubit({bool? initial})
      : super(
          initial ??
              const bool.fromEnvironment('PERF_OVERLAY', defaultValue: false),
        );

  void toggle() => emit(!state);
}
