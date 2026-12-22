import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/edu_logo_mark.dart';
import '../../../../shared/widgets/gpa_charts.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/auth_hero_scaffold.dart';
import 'set_new_password_screen.dart';
import 'verify_otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authRepository = AuthRepository();

  bool _rememberMe = true;
  bool _isLoading = false;
  int _shakeTrigger = 0;
  String? _bannerError;
  Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    _loadRemembered();
  }

  Future<void> _loadRemembered() async {
    final (remember, identifier) =
        await _authRepository.storage.getRememberedLogin();
    if (!mounted) return;
    setState(() {
      _rememberMe = remember;
      if (identifier.isNotEmpty) {
        _emailController.text = identifier;
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSignIn() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _bannerError = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) {
      setState(() => _shakeTrigger++);
      return;
    }

    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      setState(() {
        _fieldErrors = {
          'email': 'Enter your registered student email (e.g. name@edu.kh)',
        };
        _shakeTrigger++;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      final tokens = await _authRepository.signIn(
        email: email,
        password: _passwordController.text,
      );
      await _authRepository.storage.saveRememberedLogin(
        rememberMe: _rememberMe,
        identifier: email,
      );

      if (!mounted) return;
      if (tokens.requiresPasswordChange) {
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.setNewPassword,
          arguments: SetNewPasswordArgs(
            mode: PasswordUpdateMode.forceChangePassword,
            currentPassword: _passwordController.text,
          ),
        );
      } else {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'EMAIL_NOT_VERIFIED') {
        Navigator.pushNamed(
          context,
          AppRoutes.verifyOtp,
          arguments: VerifyOtpArgs(
            email: email,
            mode: VerifyOtpMode.verifyEmail,
          ),
        );
        return;
      }
      setState(() {
        _fieldErrors = e.fields;
        _bannerError = e.message;
        _shakeTrigger++;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onQuickBiometricTap() async {
    final token = await _authRepository.storage.getRefreshToken();
    if (!mounted) return;
    if (token != null && token.isNotEmpty) {
      setState(() => _isLoading = true);
      try {
        await _authRepository.getCurrentUser();
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, AppRoutes.home);
        return;
      } catch (_) {
        // Token expired; fall through to informative snackbar
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Sign in once with your student account to enable quick Face ID / saved session.',
        ),
      ),
    );
  }

  void _showRegistrarDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Contact Academic Registrar'),
        content: const Text(
          'First-time students must activate their account using the Student ID and email registered by the Academic Office.\n\nYou can tap "Activate Account" below or contact eduinsight.rupp@gmail.com.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, AppRoutes.register);
            },
            child: const Text('Activate Account'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthHeroScaffold(
      animateAmbient: true,
      heroChild: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GentleReveal(
            offsetY: 8,
            duration: Duration(milliseconds: 380),
            child: EduLogoMark(onDark: true, size: 36),
          ),
          const SizedBox(height: 22),
          GentleReveal(
            delay: const Duration(milliseconds: 80),
            offsetY: 14,
            duration: const Duration(milliseconds: 480),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cumulative GPA',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryTint,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                AnimatedNumber(
                                  value: 3.82,
                                  begin: 3.10,
                                  duration: const Duration(milliseconds: 900),
                                  formatter: (v) => v.toStringAsFixed(2),
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.45,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GentleReveal(
                                  delay: const Duration(milliseconds: 420),
                                  offsetY: 4,
                                  fromScale: 0.85,
                                  duration: const Duration(milliseconds: 300),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.successBright,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.trending_up_rounded,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 3),
                                        Text(
                                          '+0.08',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const HeroGpaSparkline(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GentleReveal(
                delay: const Duration(milliseconds: 160),
                offsetY: 8,
                child: _heroChip(
                  Icons.calendar_today_rounded,
                  'Exam in 11 days',
                ),
              ),
              GentleReveal(
                delay: const Duration(milliseconds: 230),
                offsetY: 8,
                child: _heroChip(
                  Icons.auto_awesome_rounded,
                  'AI study plan ready',
                ),
              ),
            ],
          ),
        ],
      ),
      sheetChild: Form(
        key: _formKey,
        child: ShakeOnTrigger(
          trigger: _shakeTrigger,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(AppStrings.welcomeBack, style: AppTextStyles.display),
              const SizedBox(height: 6),
              const Text(
                AppStrings.signInSubtitle,
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 22),
              if (_bannerError != null) ...[
                AuthAlertBanner(message: _bannerError!),
                const SizedBox(height: 16),
              ],
              AppTextField(
                label: 'Student ID or email',
                hintText: 'student@edu.kh',
                controller: _emailController,
                validator: Validators.loginIdentifier,
                errorText: _fieldErrors['email'],
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                prefixIcon: Icons.person_outline_rounded,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: AppStrings.password,
                hintText: '••••••••••',
                controller: _passwordController,
                validator: Validators.loginPassword,
                errorText: _fieldErrors['password'],
                obscureText: true,
                textInputAction: TextInputAction.done,
                prefixIcon: Icons.lock_outline_rounded,
                onFieldSubmitted: (_) => _onSignIn(),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PressableScale(
                    scale: 0.95,
                    onTap: () => setState(() => _rememberMe = !_rememberMe),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: AppMotion.fast,
                            curve: AppMotion.crisp,
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: _rememberMe
                                  ? AppColors.primary
                                  : AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _rememberMe
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: AnimatedScale(
                              scale: _rememberMe ? 1.0 : 0.0,
                              duration: AppMotion.fast,
                              curve: AppMotion.pop,
                              child: const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            AppStrings.rememberMe,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textBody,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.forgotPassword),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      AppStrings.forgotPassword,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              AppButton(
                label: AppStrings.signIn,
                isLoading: _isLoading,
                onPressed: _onSignIn,
              ),
              const SizedBox(height: 18),
              const Row(
                children: [
                  Expanded(child: Divider(color: AppColors.cardBorder)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'or continue with',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.cardBorder)),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Email OTP',
                      icon: Icons.mail_outline_rounded,
                      secondary: true,
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.register),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Face ID',
                      icon: Icons.face_retouching_natural_rounded,
                      secondary: true,
                      onPressed: _onQuickBiometricTap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Trouble signing in? ',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  GestureDetector(
                    onTap: _showRegistrarDialog,
                    child: const Text(
                      'Contact Registrar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroChip(IconData icon, String label) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
