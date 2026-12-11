import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/edu_logo_mark.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/presentation/screens/set_new_password_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  final _authRepository = AuthRepository();

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  // Logo: fade + pop + slight rise.
  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
  );
  late final Animation<double> _logoScale = Tween<double>(begin: 0.72, end: 1)
      .animate(
        CurvedAnimation(
          parent: _intro,
          curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
        ),
      );
  late final Animation<Offset> _logoRise = Tween<Offset>(
    begin: const Offset(0, 0.25),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
    ),
  );

  // Tagline slides up after the logo lands.
  late final Animation<double> _taglineFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 0.8, curve: Curves.easeOut),
  );
  late final Animation<Offset> _taglineRise = Tween<Offset>(
    begin: const Offset(0, 0.6),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.45, 0.8, curve: Curves.easeOutCubic),
    ),
  );

  // Loader appears last.
  late final Animation<double> _loaderFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.75, 1.0, curve: Curves.easeIn),
  );

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isAnimating || _intro.isCompleted) return;
    // Respect the system "remove animations" setting.
    if (MediaQuery.of(context).disableAnimations) {
      _intro.value = 1;
    } else {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    // Let the intro animation finish before leaving the splash screen.
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    final token = await _authRepository.storage.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.login);
      return;
    }

    try {
      final user = await _authRepository.getCurrentUser();
      if (!mounted) return;
      if (user.requiresPasswordChange) {
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.setNewPassword,
          arguments: const SetNewPasswordArgs(
            mode: PasswordUpdateMode.forceChangePassword,
          ),
        );
      } else {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } catch (_) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: _logoFade,
                  child: SlideTransition(
                    position: _logoRise,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: const EduLogoMark(onDark: true, size: 52),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FadeTransition(
                  opacity: _taglineFade,
                  child: SlideTransition(
                    position: _taglineRise,
                    child: const Text(
                      'Student Academic Portal',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryTint,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                FadeTransition(
                  opacity: _loaderFade,
                  child: const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
