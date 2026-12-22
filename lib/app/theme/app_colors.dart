import 'package:flutter/material.dart';
import 'package:stageseat/features/venue/domain/entities/seat_tier.dart';

/// Atmospheric concert-hall color system for StageSeat.
abstract final class AppColors {
  // Surfaces
  static const Color background = Color(0xFF090C14);
  static const Color surface = Color(0xFF111624);
  static const Color surfaceElevated = Color(0xFF181F32);
  static const Color surfaceHighlight = Color(0xFF212A42);
  static const Color border = Color(0xFF252E47);
  static const Color borderSubtle = Color(0xFF1A2135);

  // Typography
  static const Color textPrimary = Color(0xFFF6F7FB);
  static const Color textSecondary = Color(0xFFA0ABBE);
  static const Color textMuted = Color(0xFF66728A);

  // Brand & Stage accents
  static const Color stageGold = Color(0xFFF5B742);
  static const Color stageAmber = Color(0xFFFF8A3D);
  static const Color accent = Color(0xFF22D3EE);
  static const Color selected = Color(0xFF10F5A8);
  static const Color selectedStroke = Color(0xFFFFFFFF);

  // Tier jewel tones (high contrast against dark arena floor)
  static const Color tierPlatinum = Color(0xFFC084FC);
  static const Color tierGold = Color(0xFFF5B742);
  static const Color tierSilver = Color(0xFF38BDF8);
  static const Color tierBronze = Color(0xFFE88652);

  // Seat states
  static const Color seatSold = Color(0xFF232B3E);
  static const Color seatBlocked = Color(0xFF171C2B);
  static const Color seatBlockedMark = Color(0xFF3A4460);

  // Semantic feedback
  static const Color conflict = Color(0xFFFF5A6E);
  static const Color conflictSurface = Color(0xFF2C151D);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFFBBF24);
  static const Color livePulse = Color(0xFFFF6B57);

  static Color forTier(SeatTier tier) {
    return switch (tier) {
      SeatTier.platinum => tierPlatinum,
      SeatTier.gold => tierGold,
      SeatTier.silver => tierSilver,
      SeatTier.bronze => tierBronze,
    };
  }
}
