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

enum PasswordUpdateMode {
  resetPassword,
  forceChangePassword,
  changePasswordFromSettings,
}

class SetNewPasswordArgs {
  const SetNewPasswordArgs({
    required this.mode,
    this.email,
    this.code,
    this.currentPassword,
  });

  final PasswordUpdateMode mode;
  final String? email;
  final String? code;
  final String? currentPassword;
}

/// Figma `04 · Set New Password` — handles both Reset Password
/// (`POST /auth/reset-password`) and Change Password (`POST /auth/change-password`).
class SetNewPasswordScreen extends StatefulWidget {
  const SetNewPasswordScreen({super.key, required this.args});

  final SetNewPasswordArgs args;

  @override
  State<SetNewPasswordScreen> createState() => _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends State<SetNewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _authRepository = AuthRepository();

  bool _isLoading = false;
  int _shakeTrigger = 0;
  String? _bannerError;
  Map<String, String> _fieldErrors = {};

  bool get _isChangePassword =>
      widget.args.mode != PasswordUpdateMode.resetPassword;

  @override
  void initState() {
    super.initState();
    if (widget.args.currentPassword != null) {
      _currentPasswordController.text = widget.args.currentPassword!;
    }
    _newPasswordController.addListener(() => setState(() {}));
    _confirmController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _bannerError = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) {
      setState(() => _shakeTrigger++);
      return;
    }
    if (_newPasswordController.text != _confirmController.text) {
      setState(() {
        _bannerError = 'Passwords do not match.';
        _shakeTrigger++;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isChangePassword) {
        await _authRepository.changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password updated successfully.')),
        );
        if (widget.args.mode == PasswordUpdateMode.forceChangePassword) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.home,
            (_) => false,
          );
        } else {
          Navigator.pop(context);
        }
      } else {
        await _authRepository.resetPassword(
          email: widget.args.email ?? '',
          code: widget.args.code ?? '',
          newPassword: _newPasswordController.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Password reset complete. Sign in with your new password.',
            ),
          ),
        );
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.fields;
        _bannerError = e.message;
        _shakeTrigger++;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pwd = _newPasswordController.text;
    final confirm = _confirmController.text;
    final score = Validators.passwordStrengthScore(pwd);
    final has8 = Validators.hasMinLength(pwd);
    final hasUpper = Validators.hasUpperCase(pwd) && Validators.hasLowerCase(pwd);
    final hasNumSym = Validators.hasNumberOrSymbol(pwd);
    final matches = pwd.isNotEmpty && pwd == confirm;

    final strengthLabel = switch (score) {
      <= 1 => pwd.isEmpty ? '' : 'Weak',
      2 => 'Fair',
      3 => 'Good',
      _ => 'Strong',
    };
    final strengthColor = switch (score) {
      <= 1 => AppColors.danger,
      2 => AppColors.warning,
      3 => AppColors.primary,
      _ => AppColors.success,
    };

    return AuthHeroScaffold(
      heroChild: AuthStepHero(
        step: _isChangePassword ? 1 : 3,
        totalSteps: _isChangePassword ? 1 : 3,
        icon: Icons.verified_user_outlined,
        title: _isChangePassword ? 'Update password' : 'Create new password',
        subtitle: widget.args.mode == PasswordUpdateMode.forceChangePassword
            ? 'For your security, please replace your temporary password before continuing.'
            : 'Choose a strong password you have not used before.',
      ),
      sheetChild: Form(
        key: _formKey,
        child: ShakeOnTrigger(
          trigger: _shakeTrigger,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_isChangePassword) ...[
                const AuthSheetStepper(activeStep: 3),
                const SizedBox(height: 22),
              ],
              if (_bannerError != null) ...[
                AuthAlertBanner(message: _bannerError!),
                const SizedBox(height: 16),
              ],
              if (_isChangePassword && widget.args.currentPassword == null) ...[
                AppTextField(
                  label: 'Current password',
                  hintText: '••••••••••',
                  controller: _currentPasswordController,
                  validator: Validators.loginPassword,
                  errorText: _fieldErrors['currentPassword'],
                  obscureText: true,
                  prefixIcon: Icons.lock_clock_outlined,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
              ],
              AppTextField(
                label: 'New password',
                hintText: '••••••••••••',
                controller: _newPasswordController,
                validator: Validators.strongPassword,
                errorText: _fieldErrors['newPassword'],
                obscureText: true,
                prefixIcon: Icons.lock_outline_rounded,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: List.generate(4, (index) {
                        final active = index < score;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: AppMotion.settle,
                            height: 4,
                            margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                            decoration: BoxDecoration(
                              color: active ? strengthColor : AppColors.border,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  AnimatedSize(
                    duration: AppMotion.fast,
                    curve: AppMotion.settle,
                    child: strengthLabel.isNotEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: AnimatedDefaultTextStyle(
                              duration: AppMotion.fast,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: strengthColor,
                              ),
                              child: Text(strengthLabel),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Confirm password',
                hintText: '••••••••••••',
                controller: _confirmController,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Confirm your password';
                  if (v != _newPasswordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
                obscureText: true,
                prefixIcon: Icons.lock_outline_rounded,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _onSubmit(),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _RuleChip(label: '8+ characters', met: has8),
                  _RuleChip(label: 'Upper & lower', met: hasUpper),
                  _RuleChip(label: 'Number & symbol', met: hasNumSym),
                  _RuleChip(label: 'Passwords match', met: matches),
                ],
              ),
              const SizedBox(height: 28),
              AppButton(
                label: _isChangePassword ? 'Update password' : 'Reset password',
                isLoading: _isLoading,
                onPressed: _onSubmit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.crisp,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: met ? AppColors.successSoft : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedScale(
            scale: met ? 1.0 : 0.88,
            duration: AppMotion.fast,
            curve: AppMotion.pop,
            child: Icon(
              met ? Icons.check_rounded : Icons.circle_outlined,
              size: 13,
              color: met ? AppColors.success : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 5),
          AnimatedDefaultTextStyle(
            duration: AppMotion.fast,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: met ? AppColors.success : AppColors.textSecondary,
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}
