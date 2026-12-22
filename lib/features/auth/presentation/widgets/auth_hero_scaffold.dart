import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/motion_kit.dart';

/// Shared Figma auth layout: blue gradient hero with calm drifting geometric
/// circles & dot matrix, plus rounded 32px white bottom sheet.
class AuthHeroScaffold extends StatefulWidget {
  const AuthHeroScaffold({
    super.key,
    required this.heroChild,
    required this.sheetChild,
    this.animateAmbient = false,
  });

  final Widget heroChild;
  final Widget sheetChild;

  /// Enables a barely perceptible, unhurried orbital drift on the hero
  /// backdrop circles and light sheen (used on the Login screen). Automatically
  /// pauses whenever another route covers this screen or reduced motion is on.
  final bool animateAmbient;

  @override
  State<AuthHeroScaffold> createState() => _AuthHeroScaffoldState();
}

class _AuthHeroScaffoldState extends State<AuthHeroScaffold>
    with SingleTickerProviderStateMixin {
  AnimationController? _ambient;

  @override
  void initState() {
    super.initState();
    if (widget.animateAmbient) {
      _ambient = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 18),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _ambient?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final disableMotion = MediaQuery.of(context).disableAnimations;
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    final runAmbient = widget.animateAmbient && !disableMotion && isCurrent;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: TickerMode(
          enabled: isCurrent,
          child: _AmbientHeroBackdrop(
            controller: runAmbient ? _ambient : null,
            topPad: topPad,
            child: SafeArea(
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
                              child: widget.heroChild,
                            ),
                            Expanded(
                              child: GentleReveal(
                                offsetY: 24,
                                duration: const Duration(milliseconds: 480),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(32),
                                    ),
                                    boxShadow: AppColors.sheetShadow,
                                  ),
                                  padding: EdgeInsets.fromLTRB(
                                    24,
                                    28,
                                    24,
                                    MediaQuery.of(context).padding.bottom + 24,
                                  ),
                                  child: widget.sheetChild,
                                ),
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
          ),
        ),
      ),
    );
  }
}

class _AmbientHeroBackdrop extends StatelessWidget {
  const _AmbientHeroBackdrop({
    required this.controller,
    required this.topPad,
    required this.child,
  });

  final AnimationController? controller;
  final double topPad;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (controller == null) {
      return _buildLayer(0);
    }
    return AnimatedBuilder(
      animation: controller!,
      child: child,
      builder: (_, innerChild) => _buildLayer(controller!.value, innerChild),
    );
  }

  Widget _buildLayer(double t, [Widget? inner]) {
    final angle = t * math.pi * 2;
    final dx1 = math.sin(angle) * 14;
    final dy1 = math.cos(angle) * 10;
    final dx2 = math.cos(angle * 0.8 + 1.2) * 12;
    final dy2 = math.sin(angle * 0.8 + 1.2) * 14;
    final dx3 = math.sin(angle * 1.1 + 2.5) * 9;
    final dy3 = math.cos(angle * 1.1 + 2.5) * 8;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(
            -0.85 + math.sin(angle) * 0.12,
            -0.75 + math.cos(angle) * 0.08,
          ),
          end: Alignment(
            0.85 - math.sin(angle) * 0.1,
            0.95,
          ),
          stops: const [0.0, 0.5, 1.0],
          colors: const [
            AppColors.primaryLight,
            AppColors.primary,
            AppColors.primaryDeep,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Soft ambient top-right glass sphere
          Positioned(
            right: -60 + dx1,
            top: -70 + dy1,
            child: _decoCircle(240, 0.10),
          ),
          // Soft ambient mid-left sphere
          Positioned(
            left: -90 + dx2,
            top: 150 + dy2,
            child: _decoCircle(200, 0.07),
          ),
          // Soft accent right sphere
          Positioned(
            right: -20 + dx3,
            top: 190 + dy3,
            child: _decoCircle(110, 0.08),
          ),
          // Architectural dot grid texture
          Positioned(
            left: 24,
            top: topPad + 24,
            child: _DecoDotGrid(phase: angle),
          ),
          inner ?? child,
        ],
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
  const _DecoDotGrid({this.phase = 0});

  final double phase;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        children: List.generate(
          4,
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: List.generate(
                6,
                (c) {
                  final wave = math.sin(phase - (r + c) * 0.45);
                  final alpha = (0.20 + 0.12 * wave).clamp(0.10, 0.34);
                  return Container(
                    width: 3,
                    height: 3,
                    margin: const EdgeInsets.only(right: 13),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: alpha),
                      shape: BoxShape.circle,
                    ),
                  );
                },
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
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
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
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        GentleReveal(
          offsetY: 10,
          fromScale: 0.9,
          duration: const Duration(milliseconds: 380),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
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
            ),
          ),
        ),
        const SizedBox(height: 18),
        GentleReveal(
          delay: const Duration(milliseconds: 60),
          offsetY: 10,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.45,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 8),
        GentleReveal(
          delay: const Duration(milliseconds: 110),
          offsetY: 8,
          child: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.primaryTint,
            ),
          ),
        ),
      ],
    );
  }
}

/// 3-segment progress stepper inside the sheet with smooth animated fill.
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
        final isCurrent = stepNumber == activeStep;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < labels.length - 1 ? 8 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.centerLeft,
                  child: isCurrent
                      ? TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0.25, end: 1.0),
                          duration: const Duration(milliseconds: 420),
                          curve: AppMotion.settle,
                          builder: (_, v, _) => FractionallySizedBox(
                            widthFactor: v,
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        )
                      : AnimatedContainer(
                          duration: AppMotion.normal,
                          height: 4,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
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

/// Inline error / info banner for auth forms with smooth reveal.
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
    return GentleReveal(
      offsetY: -4,
      duration: AppMotion.fast,
      child: Container(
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
              isError
                  ? Icons.error_outline_rounded
                  : Icons.info_outline_rounded,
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
      ),
    );
  }
}
