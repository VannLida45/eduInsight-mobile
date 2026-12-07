import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Brand logo mark + "EduInsight" wordmark used on auth hero, transcript, and
/// announcement detail screens.
class EduLogoMark extends StatelessWidget {
  const EduLogoMark({
    super.key,
    this.onDark = true,
    this.size = 40,
    this.fontSize = 22,
    this.showWordmark = true,
  });

  final bool onDark;
  final double size;
  final double fontSize;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDark ? Colors.white : AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: (onDark ? const Color(0xFF0F1729) : AppColors.primary)
                .withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.show_chart_rounded,
        color: onDark ? AppColors.primary : Colors.white,
        size: size * 0.56,
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Flexible(
          child: RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
              children: [
                TextSpan(
                  text: 'Edu',
                  style: TextStyle(
                    color: onDark ? Colors.white : AppColors.primary,
                  ),
                ),
                TextSpan(
                  text: 'Insight',
                  style: TextStyle(
                    color: onDark ? AppColors.amberAccent : AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
