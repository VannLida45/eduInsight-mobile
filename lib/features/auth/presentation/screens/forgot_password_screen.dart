import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/auth_hero_scaffold.dart';
import 'verify_otp_screen.dart';

/// Figma `02 · Forgot Password` -> `POST /auth/forgot-password`.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _authRepository = AuthRepository();

  bool _isLoading = false;
  int _shakeTrigger = 0;
  String? _bannerError;
  String? _emailFieldError;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSendCode() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _bannerError = null;
      _emailFieldError = null;
    });
    if (!_formKey.currentState!.validate()) {
      setState(() => _shakeTrigger++);
      return;
    }

    final email = _emailController.text.trim();
    setState(() => _isLoading = true);
    try {
      await _authRepository.forgotPassword(email: email);
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        AppRoutes.verifyOtp,
        arguments: VerifyOtpArgs(
          email: email,
          mode: VerifyOtpMode.resetPassword,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _emailFieldError = e.fields['email'];
        _bannerError = e.message;
        _shakeTrigger++;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthHeroScaffold(
      heroChild: const AuthStepHero(
        step: 1,
        totalSteps: 3,
        icon: Icons.lock_outline_rounded,
        title: 'Forgot password?',
        subtitle:
            'No worries — we will send a 6-digit code to your student email.',
      ),
      sheetChild: Form(
        key: _formKey,
        child: ShakeOnTrigger(
          trigger: _shakeTrigger,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthSheetStepper(activeStep: 1),
              const SizedBox(height: 24),
              if (_bannerError != null) ...[
                AuthAlertBanner(message: _bannerError!),
                const SizedBox(height: 16),
              ],
              AppTextField(
                label: 'Student email',
                hintText: 'chan.sreypov@email.edu.kh',
                controller: _emailController,
                validator: Validators.email,
                errorText: _emailFieldError,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                prefixIcon: Icons.mail_outline_rounded,
                onFieldSubmitted: (_) => _onSendCode(),
              ),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Use the email registered with the Academic Office.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Send code',
                icon: Icons.send_rounded,
                isLoading: _isLoading,
                onPressed: _onSendCode,
              ),
              const Spacer(),
              const SizedBox(height: 36),
              Center(
                child: PressableScale(
                  onTap: () => Navigator.pop(context),
                  scale: 0.96,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 2),
                        Text(
                          'Back to Sign in',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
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
