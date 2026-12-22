import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Hand-tuned motion primitives designed to feel calm, tactile, and physically
/// grounded — fast confident starts, silky damped landings, no gimmicky bounce.
class AppMotion {
  AppMotion._();

  /// Signature settling curve (swift launch, smooth unhurried landing).
  static const Curve settle = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Snappy micro-interaction curve for taps, toggles, and focus states.
  static const Curve crisp = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Soft spring-like curve strictly for tiny checkmarks and indicator dots.
  static const Curve pop = Cubic(0.18, 0.9, 0.32, 1.08);

  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 480);
  static const Duration chart = Duration(milliseconds: 850);
}

/// Fluid horizontal glide route with subtle parallax on the underlying screen.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({
    required WidgetBuilder builder,
    super.settings,
  }) : super(
          transitionDuration: const Duration(milliseconds: 340),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.of(context).disableAnimations) return child;

            final enterSlide = Tween<Offset>(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: AppMotion.settle));

            final enterFade = CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.72, curve: Curves.easeOut),
            );

            final exitSlide = Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.04, 0),
            ).animate(
              CurvedAnimation(
                parent: secondaryAnimation,
                curve: AppMotion.settle,
              ),
            );

            return SlideTransition(
              position: exitSlide,
              child: FadeTransition(
                opacity: enterFade,
                child: SlideTransition(
                  position: enterSlide,
                  child: child,
                ),
              ),
            );
          },
        );
}

/// Soft cross-fade route used for splash -> login and login -> home transitions.
class AppFadeRoute<T> extends PageRouteBuilder<T> {
  AppFadeRoute({
    required WidgetBuilder builder,
    super.settings,
  }) : super(
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.of(context).disableAnimations) return child;
            final curved = CurvedAnimation(
              parent: animation,
              curve: AppMotion.settle,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// Tactile press wrapper that compresses slightly on touch-down and releases
/// cleanly with zero robotic bounce.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.972,
    this.duration = const Duration(milliseconds: 110),
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final Duration duration;
  final HitTestBehavior behavior;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: widget.duration,
        curve: AppMotion.crisp,
        child: widget.child,
      ),
    );
  }
}

/// Restrained entrance transition (subtle vertical drift + fade) that starts
/// cleanly once and respects `disableAnimations`.
class GentleReveal extends StatefulWidget {
  const GentleReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.offsetY = 12,
    this.fromScale = 1.0,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;
  final double fromScale;

  @override
  State<GentleReveal> createState() => _GentleRevealState();
}

class _GentleRevealState extends State<GentleReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.settle,
  );
  Timer? _delayTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        final t = _progress.value;
        final scale = widget.fromScale + (1.0 - widget.fromScale) * t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, widget.offsetY * (1 - t)),
            child: widget.fromScale == 1.0
                ? child
                : Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

/// Smoothly interpolates numeric KPI values with tabular figures so digits
/// never jitter horizontally while rolling into place.
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    super.key,
    required this.value,
    required this.formatter,
    this.style,
    this.duration = const Duration(milliseconds: 700),
    this.begin = 0,
  });

  final double value;
  final String Function(double) formatter;
  final TextStyle? style;
  final Duration duration;
  final double begin;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.of(context).disableAnimations;
    final effectiveStyle = (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (disabled) {
      return Text(formatter(value), style: effectiveStyle);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: begin, end: value),
      duration: duration,
      curve: AppMotion.settle,
      builder: (_, v, _) => Text(formatter(v), style: effectiveStyle),
    );
  }
}

/// Smooth animated linear progress bar matching Figma rounded pill tracks.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.backgroundColor = AppColors.surfaceTrack,
    this.color = AppColors.primary,
    this.duration = const Duration(milliseconds: 680),
  });

  final double value;
  final double height;
  final Color backgroundColor;
  final Color color;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0);
    final disabled = MediaQuery.of(context).disableAnimations;

    Widget buildBar(double v) => Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(999),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: v.clamp(0.0, 1.0),
            child: AnimatedContainer(
              duration: AppMotion.normal,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        );

    if (disabled) return buildBar(target);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: AppMotion.settle,
      builder: (_, v, _) => buildBar(v),
    );
  }
}

/// Smoothly sliding iOS-style pill segmented control used on Exam Schedule
/// and Transcript screens.
class SlidingSegmentedControl extends StatelessWidget {
  const SlidingSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    assert(labels.length >= 2);
    final clamped = selectedIndex.clamp(0, labels.length - 1);
    final fraction = labels.length == 1
        ? 0.0
        : -1.0 + (2.0 * clamped / (labels.length - 1));

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 240),
            curve: AppMotion.settle,
            alignment: Alignment(fraction, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120F1729),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: List.generate(labels.length, (i) {
              final selected = i == clamped;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: AppMotion.fast,
                      curve: AppMotion.crisp,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                      child: Text(labels[i]),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Damped horizontal micro-shake triggered whenever [trigger] changes to a
/// non-null value (invalid credentials, wrong OTP, etc.).
class ShakeOnTrigger extends StatefulWidget {
  const ShakeOnTrigger({
    super.key,
    required this.trigger,
    required this.child,
  });

  final int trigger;
  final Widget child;

  @override
  State<ShakeOnTrigger> createState() => _ShakeOnTriggerState();
}

class _ShakeOnTriggerState extends State<ShakeOnTrigger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void didUpdateWidget(covariant ShakeOnTrigger oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      if (!MediaQuery.of(context).disableAnimations) {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        // Decaying sine wave: confident tactile "nope", never violent.
        final decay = (1 - t);
        final dx = t == 0 || t == 1
            ? 0.0
            : decay * decay * 9.0 * _sin(t * 3 * 3.1415926535 * 2);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }

  double _sin(double x) {
    // Wrap to [-pi, pi] then Taylor approximation (no dart:math import needed).
    const pi = 3.141592653589793;
    var r = x % (2 * pi);
    if (r > pi) r -= 2 * pi;
    final r2 = r * r;
    return r * (1 - r2 / 6 * (1 - r2 / 20 * (1 - r2 / 42)));
  }
}

/// Calm 3-dot editorial typing indicator for AI Assistant responses.
class TypingDots extends StatefulWidget {
  const TypingDots({super.key, this.color = AppColors.primary});

  final Color color;

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = ((_controller.value - i * 0.16) % 1.0);
            final wave = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
            final lift = -3.0 * wave;
            final alpha = 0.35 + 0.65 * wave;
            return Transform.translate(
              offset: Offset(0, lift),
              child: Container(
                width: 6,
                height: 6,
                margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: alpha),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
