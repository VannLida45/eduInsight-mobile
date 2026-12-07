import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
    this.dotColor,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  factory StatusBadge.success(String label, {IconData? icon, bool showDot = false}) {
    return StatusBadge(
      label: label,
      backgroundColor: AppColors.successSoft,
      textColor: AppColors.success,
      icon: icon,
      dotColor: showDot ? AppColors.successBright : null,
    );
  }

  factory StatusBadge.warning(String label, {IconData? icon}) {
    return StatusBadge(
      label: label,
      backgroundColor: AppColors.warningSoft,
      textColor: AppColors.warningText,
      icon: icon,
    );
  }

  factory StatusBadge.danger(String label, {bool showDot = false}) {
    return StatusBadge(
      label: label,
      backgroundColor: AppColors.dangerSoft,
      textColor: AppColors.danger,
      dotColor: showDot ? AppColors.danger : null,
    );
  }

  factory StatusBadge.primary(String label, {IconData? icon}) {
    return StatusBadge(
      label: label,
      backgroundColor: AppColors.primarySoft,
      textColor: AppColors.primary,
      icon: icon,
    );
  }

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;
  final Color? dotColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: fontSize + 1, color: textColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
