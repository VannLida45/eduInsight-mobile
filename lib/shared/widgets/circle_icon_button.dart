import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'motion_kit.dart';

/// Circular header action button matching Figma dual drop-shadow style
/// (40x40 default, 44x44 for Home notification bell) with tactile press.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.onDarkHero = false,
    this.showDot = false,
    this.iconColor,
    this.tooltip,
    this.size = 40,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final bool onDarkHero;
  final bool showDot;
  final Color? iconColor;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final btn = PressableScale(
      onTap: onPressed,
      scale: 0.92,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: onDarkHero
                  ? Colors.white.withValues(alpha: 0.16)
                  : AppColors.surface,
              shape: BoxShape.circle,
              border: onDarkHero
                  ? Border.all(color: Colors.white.withValues(alpha: 0.28))
                  : null,
              boxShadow: onDarkHero ? null : AppColors.cardShadow,
            ),
            child: Center(
              child: Icon(
                icon,
                size: 20,
                color: iconColor ??
                    (onDarkHero ? Colors.white : AppColors.textPrimary),
              ),
            ),
          ),
          if (showDot)
            Positioned(
              top: size * 0.22,
              right: size * 0.22,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.warning,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
              ),
            ),
        ],
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}
