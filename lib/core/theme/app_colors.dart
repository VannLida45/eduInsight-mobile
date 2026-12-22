import 'package:material_ui/material_ui.dart';

/// Exact color, gradient, and shadow tokens extracted from the
/// EduInsight Student Mobile App Figma.
class AppColors {
  AppColors._();

  // Brand blues
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryDeep = Color(0xFF1E3A8A);
  static const Color primaryCardEnd = Color(0xFF1E40AF);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color primaryTint = Color(0xFFDBEAFE);
  static const Color primaryTintSoft = Color(0xFFBFDBFE);

  // Surfaces & neutrals
  static const Color background = Color(0xFFF4F6FA);
  static const Color backgroundAlt = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F4F9);
  static const Color surfaceTrack = Color(0xFFF1F5F9);
  static const Color surfaceSubtle = Color(0xFFE9EDF3);
  static const Color divider = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE5E7EB);
  static const Color cardBorder = Color(0xFFEEF1F6);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textBody = Color(0xFF334155);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Semantic accents
  static const Color success = Color(0xFF15803D);
  static const Color successDark = Color(0xFF14532D);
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
  static const Color slateBar = Color(0xFFCBD5E1);

  // Gradients matched to Figma angles and stops
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment(-0.85, -0.75),
    end: Alignment(0.85, 0.95),
    stops: [0.0, 0.5, 1.0],
    colors: [primaryLight, primary, primaryDeep],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment(-0.35, -1.0),
    end: Alignment(0.35, 1.0),
    colors: [primaryLight, primaryDark],
  );

  static const LinearGradient aiGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primaryDark],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment(-0.7, -0.8),
    end: Alignment(0.8, 0.95),
    colors: [primary, primaryCardEnd],
  );

  // Figma dual-layer soft card elevation:
  // drop-shadow(0px 8px 12px #0f17290f, 0px 1px 1px #0f17290a)
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F0F1729),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x0A0F1729),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  // Subtle floating nav pill shadow:
  // 0px 16px 40px -8px #0f17291f, 0px 2px 6px 0px #0f17290f
  static const List<BoxShadow> navPillShadow = [
    BoxShadow(
      color: Color(0x1F0F1729),
      blurRadius: 36,
      spreadRadius: -6,
      offset: Offset(0, 14),
    ),
    BoxShadow(
      color: Color(0x0F0F1729),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  // Blue accent glow for hero cards & primary CTAs: #2663eb47
  static const List<BoxShadow> primaryShadow = [
    BoxShadow(
      color: Color(0x472663EB),
      blurRadius: 20,
      spreadRadius: -4,
      offset: Offset(0, 10),
    ),
  ];

  static const List<BoxShadow> primaryShadowTight = [
    BoxShadow(
      color: Color(0x382663EB),
      blurRadius: 10,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];

  // Auth bottom sheet top shadow
  static const List<BoxShadow> sheetShadow = [
    BoxShadow(
      color: Color(0x2E0D1A4D),
      blurRadius: 24,
      offset: Offset(0, -8),
    ),
  ];
}
