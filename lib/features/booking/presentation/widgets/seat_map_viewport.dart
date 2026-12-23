import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stageseat/app/theme/app_colors.dart';
import 'package:stageseat/features/booking/presentation/cubit/seat_render_store.dart';
import 'package:stageseat/features/booking/presentation/widgets/seat_effects_painter.dart';
import 'package:stageseat/features/booking/presentation/widgets/seat_map_painter.dart';
import 'package:stageseat/features/booking/presentation/widgets/venue_background_painter.dart';

/// Controller allowing parent screens to smoothly fly the seat map camera to
/// specific venue coordinates, sections, or reset to full-arena overview.
class SeatMapCameraController {
  _SeatMapViewportState? _state;

  void _attach(_SeatMapViewportState state) => _state = state;
  void _detach(_SeatMapViewportState state) {
    if (_state == state) _state = null;
  }

  void fitWholeVenue({bool animate = true}) => _state?.fitWholeVenue(animate: animate);

  void focusOnPoint(Offset venuePoint, {double targetScale = 3.0}) =>
      _state?.focusOnPoint(venuePoint, targetScale: targetScale);

  void focusOnRect(Rect venueRect) => _state?.focusOnRect(venueRect);

  void zoomBy(double factor) => _state?.zoomBy(factor);
}

class SeatMapViewport extends StatefulWidget {
  const SeatMapViewport({
    super.key,
    required this.store,
    required this.onSeatTap,
    required this.onSeatLongPress,
    this.cameraController,
    this.bottomControlsInset = 0.0,
  });

  final SeatRenderStore store;
  final void Function(int seatIndex) onSeatTap;
  final void Function(int seatIndex) onSeatLongPress;
  final SeatMapCameraController? cameraController;
  final double bottomControlsInset;

  @override
  State<SeatMapViewport> createState() => _SeatMapViewportState();
}

class _SeatMapViewportState extends State<SeatMapViewport>
    with TickerProviderStateMixin {
  static const double _venueWidth = 1200.0;
  static const double _venueHeight = 760.0;

  late final TransformationController _transformController;
  late final AnimationController _cameraAnimController;
  late final AnimationController _effectsClock;

  Animation<Matrix4>? _cameraAnimation;
  Size _viewportSize = Size.zero;
  bool _hasInitializedFit = false;
  int _lodBand = 0;
  Offset? _lastDoubleTapDownLocal;

  @override
  void initState() {
    super.initState();
    _transformController = TransformationController()
      ..addListener(_onTransformChanged);
    _cameraAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addListener(() {
        final anim = _cameraAnimation;
        if (anim != null) {
          _transformController.value = anim.value;
        }
      });

    // Only runs when visual effects (pulses / conflict halos) exist!
    _effectsClock = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..addListener(_onEffectsTick);

    widget.store.effectsNotifier.addListener(_syncEffectsTicker);
    widget.cameraController?._attach(this);
    _syncEffectsTicker();
  }

  @override
  void didUpdateWidget(covariant SeatMapViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.effectsNotifier.removeListener(_syncEffectsTicker);
      widget.store.effectsNotifier.addListener(_syncEffectsTicker);
      _syncEffectsTicker();
    }
    if (oldWidget.cameraController != widget.cameraController) {
      oldWidget.cameraController?._detach(this);
      widget.cameraController?._attach(this);
    }
  }

  @override
  void dispose() {
    widget.cameraController?._detach(this);
    widget.store.effectsNotifier.removeListener(_syncEffectsTicker);
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    _cameraAnimController.dispose();
    _effectsClock.dispose();
    super.dispose();
  }

  void _syncEffectsTicker() {
    if (!mounted) return;
    if (widget.store.hasActiveEffects) {
      if (!_effectsClock.isAnimating) {
        _effectsClock.repeat();
      }
    } else if (_effectsClock.isAnimating) {
      _effectsClock.stop();
    }
  }

  void _onEffectsTick() {
    final now = DateTime.now().millisecondsSinceEpoch;
    widget.store.pruneExpiredPulses(now);
    if (!widget.store.hasActiveEffects && _effectsClock.isAnimating) {
      _effectsClock.stop();
    }
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    final baseFit = _computeFitScale(_viewportSize);
    final relativeZoom = baseFit > 0 ? scale / baseFit : 1.0;

    final nextLod = relativeZoom < 1.85 ? 0 : (relativeZoom < 3.1 ? 1 : 2);
    if (nextLod != _lodBand && mounted) {
      setState(() => _lodBand = nextLod);
    }
  }

  double _usableHeight(Size viewport) =>
      math.max(120.0, viewport.height - widget.bottomControlsInset);

  double _computeFitScale(Size viewport) {
    if (viewport.isEmpty) return 0.35;
    final sx = (viewport.width - 20) / _venueWidth;
    final sy = (_usableHeight(viewport) - 24) / _venueHeight;
    return math.min(sx, sy).clamp(0.18, 2.0);
  }

  Matrix4 _fitMatrix(Size viewport) {
    final scale = _computeFitScale(viewport);
    final usableH = _usableHeight(viewport);
    final dx = (viewport.width - _venueWidth * scale) / 2;
    final dy = (usableH - _venueHeight * scale) / 2;
    return Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void fitWholeVenue({bool animate = true}) {
    if (_viewportSize.isEmpty) return;
    final target = _fitMatrix(_viewportSize);
    if (animate) {
      _animateToMatrix(target);
    } else {
      _cameraAnimController.stop();
      _transformController.value = target;
    }
  }

  void focusOnPoint(Offset venuePoint, {double targetScale = 3.0}) {
    if (_viewportSize.isEmpty) return;
    final fit = _computeFitScale(_viewportSize);
    final scale = (fit * targetScale).clamp(fit * 0.9, fit * 7.5);
    final dx = _viewportSize.width / 2 - venuePoint.dx * scale;
    final dy = _usableHeight(_viewportSize) / 2 - venuePoint.dy * scale;
    final target = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    _animateToMatrix(target);
  }

  void focusOnRect(Rect venueRect) {
    if (_viewportSize.isEmpty) return;
    final padded = venueRect.inflate(36);
    final fit = _computeFitScale(_viewportSize);
    final usableH = _usableHeight(_viewportSize);
    final sx = _viewportSize.width / padded.width;
    final sy = usableH / padded.height;
    final scale = math.min(sx, sy).clamp(fit * 1.1, fit * 6.5);
    final center = padded.center;
    final dx = _viewportSize.width / 2 - center.dx * scale;
    final dy = usableH / 2 - center.dy * scale;
    final target = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    _animateToMatrix(target);
  }

  void zoomBy(double factor) {
    if (_viewportSize.isEmpty) return;
    final fit = _computeFitScale(_viewportSize);
    final current = _transformController.value;
    final currentScale = current.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(fit * 0.85, fit * 8.0);
    final center = Offset(_viewportSize.width / 2, _viewportSize.height / 2);
    final venueCenter = _toVenueCoords(center);

    final dx = center.dx - venueCenter.dx * nextScale;
    final dy = center.dy - venueCenter.dy * nextScale;
    final target = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(nextScale, nextScale, 1, 1);
    _animateToMatrix(target);
  }

  void _animateToMatrix(Matrix4 target) {
    _cameraAnimation = Matrix4Tween(
      begin: _transformController.value.clone(),
      end: target,
    ).animate(
      CurvedAnimation(parent: _cameraAnimController, curve: Curves.easeOutCubic),
    );
    _cameraAnimController
      ..reset()
      ..forward();
  }

  Offset _toVenueCoords(Offset viewportLocal) {
    return _transformController.toScene(viewportLocal);
  }

  int? _hitTestSeat(Offset viewportLocal) {
    final grid = widget.store.spatialGrid;
    if (grid == null) return null;
    final scene = _toVenueCoords(viewportLocal);
    // Smooth zoom-adaptive hit radius: forgiving when zoomed out, crisp when zoomed in
    final fit = _computeFitScale(_viewportSize);
    final relZoom = fit > 0
        ? _transformController.value.getMaxScaleOnAxis() / fit
        : 1.0;
    final hitRadius = (12.0 / relZoom).clamp(5.5, 16.0);
    return grid.findSeatIndexAt(scene.dx, scene.dy, maxDistance: hitRadius);
  }

  void _handleTapUp(TapUpDetails details) {
    final seatIndex = _hitTestSeat(details.localPosition);
    if (seatIndex == null) return;
    HapticFeedback.selectionClick();
    widget.onSeatTap(seatIndex);
  }

  void _handleDoubleTap() {
    final local = _lastDoubleTapDownLocal;
    if (local == null || _viewportSize.isEmpty) return;
    final fit = _computeFitScale(_viewportSize);
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    if (currentScale > fit * 2.2) {
      fitWholeVenue();
    } else {
      final scenePoint = _toVenueCoords(local);
      focusOnPoint(scenePoint, targetScale: 3.3);
    }
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    final seatIndex = _hitTestSeat(details.localPosition);
    if (seatIndex == null) return;
    HapticFeedback.mediumImpact();
    widget.onSeatLongPress(seatIndex);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size != _viewportSize && !size.isEmpty) {
          final isFirst = !_hasInitializedFit;
          _viewportSize = size;
          if (isFirst) {
            _hasInitializedFit = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) fitWholeVenue(animate: false);
            });
          }
        }

        final fitScale = _computeFitScale(size);

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: _handleTapUp,
                onDoubleTapDown: (d) => _lastDoubleTapDownLocal = d.localPosition,
                onDoubleTap: _handleDoubleTap,
                onLongPressStart: _handleLongPressStart,
                child: InteractiveViewer(
                  transformationController: _transformController,
                  constrained: false,
                  boundaryMargin: const EdgeInsets.all(240),
                  minScale: fitScale * 0.8,
                  maxScale: fitScale * 8.0,
                  panEnabled: true,
                  scaleEnabled: true,
                  child: SizedBox(
                    width: _venueWidth,
                    height: _venueHeight,
                    child: Stack(
                      children: [
                        // Layer 1: Static stage + section architecture
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              isComplex: true,
                              willChange: false,
                              painter: VenueBackgroundPainter(
                                venue: widget.store.venue,
                                lodBand: _lodBand,
                              ),
                            ),
                          ),
                        ),
                        // Layer 2: 2,880 seats (repaints only via repaintNotifier)
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              isComplex: true,
                              willChange: true,
                              painter: SeatMapPainter(
                                store: widget.store,
                                lodBand: _lodBand,
                              ),
                            ),
                          ),
                        ),
                        // Layer 3: Transient ripples, sightline beams, conflict arcs
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: SeatEffectsPainter(
                                  store: widget.store,
                                  clock: _effectsClock,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Floating zoom controls (bottom-right of canvas, cleanly above bottom sheet)
            Positioned(
              right: 12.r,
              bottom: 14.r + widget.bottomControlsInset,
              child: _MapZoomControls(
                onZoomIn: () => zoomBy(1.55),
                onZoomOut: () => zoomBy(0.65),
                onReset: () => fitWholeVenue(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MapZoomControls extends StatelessWidget {
  const _MapZoomControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ZoomButton(
            icon: Icons.add_rounded,
            tooltip: 'Zoom in',
            onTap: onZoomIn,
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
          _ZoomButton(
            icon: Icons.remove_rounded,
            tooltip: 'Zoom out',
            onTap: onZoomOut,
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
          _ZoomButton(
            icon: Icons.fit_screen_rounded,
            tooltip: 'Fit arena',
            onTap: onReset,
          ),
        ],
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: SizedBox(
          width: 40.r,
          height: 38.r,
          child: Icon(icon, size: 19.r, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
