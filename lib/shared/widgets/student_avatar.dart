import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Shared circular student avatar showing network photo when available and
/// falling back to the Figma pink initials badge.
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    super.key,
    required this.initials,
    this.avatarUrl = '',
    this.size = 42,
    this.fontSize = 15,
    this.onTap,
  });

  final String initials;
  final String avatarUrl;
  final double size;
  final double fontSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initials,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: AppColors.pink,
        ),
      ),
    );

    final circle = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.pinkSoft,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: avatarUrl.isNotEmpty
          ? Image.network(
              avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
    );

    if (onTap == null) return circle;
    return GestureDetector(onTap: onTap, child: circle);
  }
}
