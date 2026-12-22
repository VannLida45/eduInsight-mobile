import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/auth_hero_scaffold.dart';
import 'set_new_password_screen.dart';

enum VerifyOtpMode { resetPassword, verifyEmail }

class VerifyOtpArgs {
  const VerifyOtpArgs({required this.email, required this.mode});
  final String email;
  final VerifyOtpMode mode;
}

/// Figma `03 · Verify OTP` — supports Forgot Password OTP (`POST /auth/reset-password/verify`)
/// and Student Sign-Up Email Verification (`POST /auth/verify-email`).
class VerifyOtpScreen extends StatefulWidget {
  const VerifyOtpScreen({super.key, required this.args});

  final VerifyOtpArgs args;

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final _authRepository = AuthRepository();
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _secondsRemaining = 300;
  int _shakeTrigger = 0;
  bool _isLoading = false;
  bool _isResending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startTimer();
    for (final node in _focusNodes) {
      node.addListener(() {
        if (mounted) setState(() {});
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 300);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 0) {
        timer.cancel();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otpCode => _controllers.map((c) => c.text.trim()).join();

  String get _formattedTimer {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _onDigitChanged(int index, String value) {
    setState(() => _errorMessage = null);

    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (var i = 0; i < 6 && i < digits.length; i++) {
        _controllers[i].text = digits[i];
      }
      final nextIndex = digits.length >= 6 ? 5 : digits.length;
      _focusNodes[nextIndex].requestFocus();
      return;
    }

    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _onVerify() async {
    final code = _otpCode;
    if (code.length < 6) {
      setState(() {
        _errorMessage = 'Please enter all 6 digits.';
        _shakeTrigger++;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (widget.args.mode == VerifyOtpMode.verifyEmail) {
        final tokens = await _authRepository.verifyEmail(
          email: widget.args.email,
          code: code,
        );
        if (!mounted) return;
        if (tokens.requiresPasswordChange) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.setNewPassword,
            (_) => false,
            arguments: const SetNewPasswordArgs(
              mode: PasswordUpdateMode.forceChangePassword,
            ),
          );
        } else {
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.home,
            (_) => false,
          );
        }
      } else {
        await _authRepository.verifyResetCode(
          email: widget.args.email,
          code: code,
        );
        if (!mounted) return;
        Navigator.pushNamed(
          context,
          AppRoutes.setNewPassword,
          arguments: SetNewPasswordArgs(
            mode: PasswordUpdateMode.resetPassword,
            email: widget.args.email,
            code: code,
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _shakeTrigger++;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onResend() async {
    if (_isResending) return;
    setState(() {
      _isResending = true;
      _errorMessage = null;
    });
    try {
      if (widget.args.mode == VerifyOtpMode.verifyEmail) {
        await _authRepository.resendVerificationEmail(email: widget.args.email);
      } else {
        await _authRepository.forgotPassword(email: widget.args.email);
      }
      _startTimer();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('A new 6-digit code was sent to ${widget.args.email}'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReset = widget.args.mode == VerifyOtpMode.resetPassword;
    return AuthHeroScaffold(
      heroChild: AuthStepHero(
        step: 2,
        totalSteps: isReset ? 3 : 2,
        icon: Icons.mail_outline_rounded,
        title: 'Check your email',
        subtitle: 'We sent a 6-digit code to\n${widget.args.email}',
      ),
      sheetChild: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthSheetStepper(
            activeStep: 2,
            labels: isReset
                ? const ['1. Email', '2. Verify', '3. Reset']
                : const ['1. Student details', '2. Verify email'],
          ),
          const SizedBox(height: 24),
          const Text(
            'Enter verification code',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ShakeOnTrigger(
            trigger: _shakeTrigger,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                6,
                (i) => _OtpDigitBox(
                  controller: _controllers[i],
                  focusNode: _focusNodes[i],
                  isFocused: _focusNodes[i].hasFocus,
                  hasValue: _controllers[i].text.isNotEmpty,
                  onChanged: (v) => _onDigitChanged(i, v),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: AppColors.warningText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _secondsRemaining > 0
                            ? 'Expires in $_formattedTimer'
                            : 'Code expired',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warningText,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Didn't get it? ",
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: _isResending ? null : _onResend,
                      child: Text(
                        _isResending ? 'Sending...' : 'Resend',
                        style: const TextStyle(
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
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            AuthAlertBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 24),
          AppButton(
            label: 'Verify code',
            icon: Icons.check_rounded,
            isLoading: _isLoading,
            onPressed: _onVerify,
          ),
          const Spacer(),
          const SizedBox(height: 36),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.help_outline_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Check your spam folder if the email does not arrive within 2 minutes.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OtpDigitBox extends StatelessWidget {
  const _OtpDigitBox({
    required this.controller,
    required this.focusNode,
    required this.isFocused,
    required this.hasValue,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isFocused;
  final bool hasValue;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final fillColor = isFocused
        ? AppColors.surface
        : hasValue
            ? AppColors.primarySoft
            : AppColors.surfaceMuted;

    return AnimatedScale(
      scale: isFocused ? 1.04 : 1.0,
      duration: AppMotion.fast,
      curve: AppMotion.settle,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.crisp,
        width: 48,
        height: 58,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isFocused ? AppColors.primary : Colors.transparent,
            width: 1.8,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Center(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 6,
            cursorColor: AppColors.primary,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.zero,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
