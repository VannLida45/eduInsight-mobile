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

class _SplashScreenState extends State<SplashScreen> {
  final _authRepository = AuthRepository();

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.delayed(const Duration(milliseconds: 850));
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
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                EduLogoMark(onDark: true, size: 54, fontSize: 28),
                SizedBox(height: 16),
                Text(
                  'Student Academic Portal',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primaryTint,
                  ),
                ),
                SizedBox(height: 28),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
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
