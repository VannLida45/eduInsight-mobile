import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'motion_kit.dart';

/// Standard elevated white card container matching the Figma dual drop-shadow
/// (no harsh outline stroke) with optional tactile press feedback.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.onTap,
    this.color = AppColors.surface,
    this.borderColor,
    this.showShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color color;
  final Color? borderColor;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final card = Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: borderColor != null ? Border.all(color: borderColor!) : null,
        boxShadow: showShadow ? AppColors.cardShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );

    if (onTap == null) return card;
    return PressableScale(
      onTap: onTap,
      scale: 0.982,
      child: card,
    );
  }
}
