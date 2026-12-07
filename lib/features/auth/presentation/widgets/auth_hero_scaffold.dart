import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/circle_icon_button.dart';

/// Shared Figma auth layout: blue gradient hero with decorative bubbles & dot
/// matrix, plus rounded 32px white bottom sheet.
class AuthHeroScaffold extends StatelessWidget {
  const AuthHeroScaffold({
    super.key,
    required this.heroChild,
    required this.sheetChild,
  });

  final Widget heroChild;
  final Widget sheetChild;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primary,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Stack(
          children: [
            // Decorative translucent circles matching Figma deco layers
            Positioned(
              right: -60,
              top: -70,
              child: _decoCircle(240, 0.10),
            ),
            Positioned(
              left: -90,
              top: 150,
              child: _decoCircle(200, 0.07),
            ),
            Positioned(
              right: -20,
              top: 190,
              child: _decoCircle(110, 0.08),
            ),
            Positioned(
              left: 24,
              top: topPad + 24,
              child: const _DecoDotGrid(),
            ),
            SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                              child: heroChild,
                            ),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(32),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF0D1A4D)
                                          .withValues(alpha: 0.18),
                                      blurRadius: 24,
                                      offset: const Offset(0, -8),
                                    ),
                                  ],
                                ),
                                padding: EdgeInsets.fromLTRB(
                                  24,
                                  28,
                                  24,
                                  MediaQuery.of(context).padding.bottom + 24,
                                ),
                                child: sheetChild,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _decoCircle(double size, double opacity) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: opacity),
        ),
      ),
    );
  }
}

class _DecoDotGrid extends StatelessWidget {
  const _DecoDotGrid();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        children: List.generate(
          4,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: List.generate(
                6,
                (_) => Container(
                  width: 3,
                  height: 3,
                  margin: const EdgeInsets.only(right: 13),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top hero row + frosted glass icon + title + subtitle for Steps 1..3.
class AuthStepHero extends StatelessWidget {
  const AuthStepHero({
    super.key,
    required this.step,
    required this.totalSteps,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onBack,
  });

  final int step;
  final int totalSteps;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CircleIconButton(
              icon: Icons.chevron_left_rounded,
              onDarkHero: true,
              onPressed: onBack ?? () => Navigator.maybePop(context),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                'Step $step of $totalSteps',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
            ),
          ),
          child: Icon(icon, size: 30, color: Colors.white),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 14,
            height: 1.45,
            color: AppColors.primaryTint,
          ),
        ),
      ],
    );
  }
}

/// 3-segment progress stepper inside the sheet for Forgot / Verify / Reset.
class AuthSheetStepper extends StatelessWidget {
  const AuthSheetStepper({
    super.key,
    required this.activeStep,
    this.labels = const ['1. Email', '2. Verify', '3. Reset'],
  });

  final int activeStep;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(labels.length, (i) {
        final stepNumber = i + 1;
        final isActive = stepNumber <= activeStep;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < labels.length - 1 ? 8 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive
                        ? AppColors.primaryDark
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Inline error / info banner for auth forms.
class AuthAlertBanner extends StatelessWidget {
  const AuthAlertBanner({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isError ? AppColors.dangerLight : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError
              ? AppColors.danger.withValues(alpha: 0.25)
              : AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
            size: 18,
            color: isError ? AppColors.danger : AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isError ? AppColors.danger : AppColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
