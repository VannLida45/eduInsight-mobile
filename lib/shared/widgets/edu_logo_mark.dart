import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_assets.dart';

/// Brand logo used on the splash, login hero, transcript and announcement
/// detail screens. All artwork has a transparent background.
///
/// - [showWordmark] true: the full logo (book mark + "EduInsight").
/// - [showWordmark] false: only the square book/chart mark.
/// - [onDark] true: the version for blue backgrounds, where the navy parts
///   are white so they stay readable.
class EduLogoMark extends StatelessWidget {
  const EduLogoMark({
    super.key,
    this.onDark = true,
    this.size = 40,
    this.showWordmark = true,
  });

  final bool onDark;

  /// Height of the logo artwork.
  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final String asset = !showWordmark
        ? AppAssets.logoMark
        : (onDark ? AppAssets.logoOnDark : AppAssets.logo);

    return Image.asset(
      asset,
      height: size,
      width: showWordmark ? null : size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'EduInsight',
    );
  }
}
