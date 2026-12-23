import 'package:flutter/material.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

/// Clean, flat, zero-gradient minimalist light color system for StageSeat.
abstract final class AppColors {
  // Flat surfaces
  static const Color background = Color(0xFFF8F9FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFF1F5F9);
  static const Color surfaceHighlight = Color(0xFFE2E8F0);
  static const Color border = Color(0xFFCBD5E1);
  static const Color borderSubtle = Color(0xFFE2E8F0);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Primary & semantic flat accents
  static const Color stageGold = Color(0xFF111827);
  static const Color stageAmber = Color(0xFF2563EB);
  static const Color accent = Color(0xFF2563EB);
  static const Color selected = Color(0xFF059669);
  static const Color selectedStroke = Color(0xFFFFFFFF);

  // Solid, high-contrast tier colors
  static const Color tierPlatinum = Color(0xFF7C3AED);
  static const Color tierGold = Color(0xFFD97706);
  static const Color tierSilver = Color(0xFF0284C7);
  static const Color tierBronze = Color(0xFFC2410C);

  // Seat states
  static const Color seatSold = Color(0xFFCBD5E1);
  static const Color seatBlocked = Color(0xFFE2E8F0);
  static const Color seatBlockedMark = Color(0xFF94A3B8);

  // Feedback
  static const Color conflict = Color(0xFFDC2626);
  static const Color conflictSurface = Color(0xFFFEF2F2);
  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFD97706);
  static const Color livePulse = Color(0xFFEA580C);

  static Color forTier(SeatTier tier) {
    return switch (tier) {
      SeatTier.platinum => tierPlatinum,
      SeatTier.gold => tierGold,
      SeatTier.silver => tierSilver,
      SeatTier.bronze => tierBronze,
    };
  }
}
