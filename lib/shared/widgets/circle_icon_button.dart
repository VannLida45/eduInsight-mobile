import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// 40x40 circular header action button (back arrow, settings, download, filter).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.onDarkHero = false,
    this.showDot = false,
    this.iconColor,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final bool onDarkHero;
  final bool showDot;
  final Color? iconColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: onDarkHero
                ? Colors.white.withValues(alpha: 0.16)
                : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: onDarkHero
                  ? Colors.white.withValues(alpha: 0.25)
                  : AppColors.cardBorder,
            ),
            boxShadow: onDarkHero
                ? null
                : [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: Center(
                child: Icon(
                  icon,
                  size: 20,
                  color: iconColor ??
                      (onDarkHero ? Colors.white : AppColors.textPrimary),
                ),
              ),
            ),
          ),
        ),
        if (showDot)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.warning,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
            ),
          ),
      ],
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}
