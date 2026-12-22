import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'motion_kit.dart';

/// Floating pill bottom navigation bar matching the Figma Student Mobile App:
/// Home | Results | [Raised Blue AI Button] | Alerts | Profile
/// Includes the soft bottom fade scrim so scrolling content tucks beneath it.
class StudentBottomNav extends StatelessWidget {
  const StudentBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadAlerts = 0,
  });

  /// Tab indices: 0 = Home, 1 = Results, 2 = AI, 3 = Alerts, 4 = Profile
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadAlerts;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.45, 1.0],
          colors: [
            AppColors.background.withValues(alpha: 0.0),
            AppColors.background.withValues(alpha: 0.94),
            AppColors.background,
          ],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          bottomPadding > 0 ? bottomPadding : 16,
        ),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: AppColors.navPillShadow,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                outlinedIcon: Icons.home_outlined,
                label: 'Home',
                active: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.show_chart_rounded,
                outlinedIcon: Icons.show_chart_rounded,
                label: 'Results',
                active: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              _AiCenterButton(
                active: currentIndex == 2,
                onTap: () => onTap(2),
              ),
              _NavItem(
                icon: Icons.notifications_rounded,
                outlinedIcon: Icons.notifications_outlined,
                label: 'Alerts',
                active: currentIndex == 3,
                badgeCount: unreadAlerts,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                outlinedIcon: Icons.person_outline_rounded,
                label: 'Profile',
                active: currentIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.outlinedIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData outlinedIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: PressableScale(
        onTap: onTap,
        scale: 0.9,
        child: SizedBox(
          height: 54,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: active ? 1.06 : 1.0,
                    duration: AppMotion.fast,
                    curve: AppMotion.pop,
                    child: Icon(
                      active ? icon : outlinedIcon,
                      size: active ? 23 : 22,
                      color: active ? AppColors.primary : AppColors.textMuted,
                    ),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -4,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.warning,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              AnimatedSwitcher(
                duration: AppMotion.fast,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: active
                    ? Container(
                        key: const ValueKey('dot'),
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      )
                    : Text(
                        label,
                        key: const ValueKey('label'),
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiCenterButton extends StatelessWidget {
  const _AiCenterButton({
    required this.active,
    required this.onTap,
  });

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: PressableScale(
        onTap: onTap,
        scale: 0.91,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.settle,
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: AppColors.aiGradient,
            shape: BoxShape.circle,
            border: active
                ? Border.all(color: AppColors.primaryTint, width: 2.5)
                : null,
            boxShadow: AppColors.primaryShadow,
          ),
          child: AnimatedRotation(
            turns: active ? 0.125 : 0.0,
            duration: AppMotion.normal,
            curve: AppMotion.settle,
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
