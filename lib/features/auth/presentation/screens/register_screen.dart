import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/auth_hero_scaffold.dart';
import 'verify_otp_screen.dart';

/// Student registration / activation screen (`POST /auth/sign-up`) for students
/// already added by the registrar, then verifies 6-digit email OTP.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _studentCodeController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authRepository = AuthRepository();

  bool _isLoading = false;
  String? _bannerError;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _studentCodeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSignUp() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _bannerError = null;
      _fieldErrors = {};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final email = _emailController.text.trim();
      await _authRepository.signUp(
        studentCode: _studentCodeController.text.trim(),
        email: email,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        AppRoutes.verifyOtp,
        arguments: VerifyOtpArgs(
          email: email,
          mode: VerifyOtpMode.verifyEmail,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.fields;
        _bannerError = e.message;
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
        totalSteps: 2,
        icon: Icons.school_outlined,
        title: 'Activate account',
        subtitle:
            'Enter the Student ID and email registered by the Academic Office.',
      ),
      sheetChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthSheetStepper(
              activeStep: 1,
              labels: ['1. Student details', '2. Verify email'],
            ),
            const SizedBox(height: 22),
            if (_bannerError != null) ...[
              AuthAlertBanner(message: _bannerError!),
              const SizedBox(height: 16),
            ],
            AppTextField(
              label: 'Student ID',
              hintText: 'e.g. 240112',
              controller: _studentCodeController,
              validator: (v) =>
                  Validators.required(v, field: 'Student ID'),
              errorText: _fieldErrors['studentCode'],
              prefixIcon: Icons.badge_outlined,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Student email',
              hintText: 'chan.sreypov@email.edu.kh',
              controller: _emailController,
              validator: Validators.email,
              errorText: _fieldErrors['email'],
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.mail_outline_rounded,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Create password',
              hintText: '8+ chars, upper, lower, number & symbol',
              controller: _passwordController,
              validator: Validators.strongPassword,
              errorText: _fieldErrors['password'],
              obscureText: true,
              prefixIcon: Icons.lock_outline_rounded,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _onSignUp(),
            ),
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'A 6-digit verification code will be sent to your email.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            AppButton(
              label: 'Send verification code',
              icon: Icons.send_rounded,
              isLoading: _isLoading,
              onPressed: _onSignUp,
            ),
            const SizedBox(height: 24),
            Center(
              child: TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: const Text(
                  'Back to Sign in',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
