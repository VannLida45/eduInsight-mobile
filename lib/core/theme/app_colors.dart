import 'package:material_ui/material_ui.dart';

/// Exact color tokens extracted from the EduInsight Student Mobile App Figma.
class AppColors {
  AppColors._();

  // Brand blues
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryDeep = Color(0xFF1E3A8A);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color primaryTint = Color(0xFFDBEAFE);

  // Surfaces & neutrals
  static const Color background = Color(0xFFF4F6FA);
  static const Color backgroundAlt = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F4F9);
  static const Color surfaceSubtle = Color(0xFFE9EDF3);
  static const Color border = Color(0xFFE5E7EB);
  static const Color cardBorder = Color(0xFFEEF1F6);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textBody = Color(0xFF334155);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Semantic accents
  static const Color success = Color(0xFF15803D);
  static const Color successBright = Color(0xFF22C55E);
  static const Color successSoft = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningText = Color(0xFFC2410C);
  static const Color warningSoft = Color(0xFFFFEDD5);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color dangerLight = Color(0xFFFEF2F2);

  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleSoft = Color(0xFFEDE9FE);

  static const Color pink = Color(0xFFDB2777);
  static const Color pinkSoft = Color(0xFFFCE7F3);

  static const Color amberAccent = Color(0xFFFCD34D);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primary, primaryDeep],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primaryDark],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, Color(0xFF1E40AF)],
  );
}
