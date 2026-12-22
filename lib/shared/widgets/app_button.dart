import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'motion_kit.dart';

/// Primary gradient CTA button and soft secondary button matching Figma,
/// with restrained tactile press compression and smooth spinner morph.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.secondary = false,
    this.outlined = false,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool secondary;
  final bool outlined;
  final double height;

  Widget _buildLabelRow(Color foreground) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: foreground),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final disabled = isLoading || onPressed == null;

    if (outlined) {
      return PressableScale(
        onTap: disabled ? null : onPressed,
        scale: 0.975,
        child: Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: AppColors.cardShadow,
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.primary,
                    ),
                  )
                : _buildLabelRow(AppColors.textPrimary),
          ),
        ),
      );
    }

    if (secondary) {
      return PressableScale(
        onTap: disabled ? null : onPressed,
        scale: 0.972,
        child: Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(child: _buildLabelRow(AppColors.textPrimary)),
        ),
      );
    }

    return PressableScale(
      onTap: disabled ? null : onPressed,
      scale: 0.975,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          gradient: disabled ? null : AppColors.buttonGradient,
          color: disabled ? AppColors.border : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: disabled ? null : AppColors.primaryShadow,
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: AppMotion.fast,
            child: isLoading
                ? const SizedBox(
                    key: ValueKey('loading'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : KeyedSubtree(
                    key: const ValueKey('label'),
                    child: _buildLabelRow(Colors.white),
                  ),
          ),
        ),
      ),
    );
  }
}
