import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shared responsive breakpoints & tablet-safe `flutter_screenutil` helpers.
abstract final class Responsive {
  static const double tabletBreakpoint = 840.0;
  static const double largeTabletBreakpoint = 1100.0;

  static const Size phoneDesignSize = Size(390, 844);
  static const Size tabletDesignSize = Size(1024, 768);

  static bool isTabletWidth(double width) => width >= tabletBreakpoint;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  /// Picks the appropriate `ScreenUtilInit` design canvas for phone vs tablet
  /// so `.w`, `.h`, `.r`, and `.sp` scale harmoniously without blowing up on
  /// wide tablet screens.
  static Size designSizeFor(BoxConstraints constraints) {
    final width = constraints.maxWidth > 0 ? constraints.maxWidth : 390.0;
    return isTabletWidth(width) ? tabletDesignSize : phoneDesignSize;
  }

  /// Clamps `flutter_screenutil` font scaling to a comfortable legibility range
  /// across compact 360dp phones and large 1280dp tablets.
  static double fontSizeResolver(num fontSize, ScreenUtil instance) {
    final scale = math.min(instance.scaleWidth, instance.scaleHeight).clamp(0.88, 1.15);
    return fontSize * scale;
  }
}
