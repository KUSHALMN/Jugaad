import 'package:flutter/material.dart';

class AppColors {
  // BRAND COLOR PALETTE
  static const Color background = Color(0xFFF8FAFC); // clean, crisp neutral background
  static const Color surface = Color(0xFFFFFFFF); // elevated surfaces/cards
  
  // JUGAAD Brand Colors: Obsidian & Signal Emerald
  static const Color obsidian = Color(0xFF0F172A);
  static const Color primary = Color(0xFF059669); // Signal Emerald
  static const Color primaryLight = Color(0xFF10B981); // Bright Emerald
  static const Color secondary = Color(0xFF0F172A); // Obsidian Slate
  static const Color secondaryLight = Color(0xFF334155); // Slate
  static const Color accentOrange = Color(0xFFF59E0B); // Safety Amber
  
  static const Color success = Color(0xFF059669); // Signal Emerald (success/online/earnings)
  static const Color warning = Color(0xFFF59E0B); // Safety Amber (warning/pending)
  static const Color danger = Color(0xFFDC2626); // Coral Red (danger/logout)
  
  static const Color textPrimary = Color(0xFF0F172A); // Obsidian text
  static const Color textSecondary = Color(0xFF64748B); // Cool slate text
  static const Color accentHighlight = Color(0xFFECFDF5); // Mint Wash tint
  static const Color accentOrangeLight = Color(0xFFFFFBEB); // Soft amber tint

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, Color(0xFF16A34A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [secondary, Color(0xFFF97316)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Compatibility Aliases for existing features
  static const Color kUserPrimary = primary;
  static const Color kUserPrimaryLight = accentHighlight;
  static const Color kUserBorder = Color(0xFFDCFCE7);
  static const Color kWorkerPrimary = primary;
  static const Color kWorkerPrimaryLight = accentHighlight;
  static const Color kWorkerBorder = Color(0xFFDCFCE7);
  static const Color kAdminPrimary = primary;
  static const Color kWarning = warning;
  static const Color kWarningLight = Color(0xFFFFFBEB);
  static const Color kWarningBorder = warning;
  static const Color kDanger = danger;
  static const Color kDangerLight = Color(0xFFFEF2F2);
  static const Color kDangerBorder = danger;
  static const Color kSuccess = success;
  static const Color kNeutral = textSecondary;
  static const Color kNeutralLight = background;
  static const Color kNeutralBorder = Color(0xFFE2E8F0);
  static const Color kBackground = background;
  static const Color kSurface = surface;
  static const Color kSurface2 = background;
  static const Color kSurface3 = Color(0xFFE2E8F0);
  static const Color kBorder = Color(0xFFE2E8F0);
  static const Color kTextPrimary = textPrimary;
  static const Color kTextSecond = textSecondary;
  static const Color kTextTertiary = textSecondary;

  // Extra helper for opacity rings
  static Color opacityColor(Color color, double opacity) {
    return color.withValues(alpha: opacity);
  }
}
