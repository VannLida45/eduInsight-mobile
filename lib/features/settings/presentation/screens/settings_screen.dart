import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/student_avatar.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/presentation/screens/set_new_password_screen.dart';
import '../../../student/data/models/student_models.dart';
import '../../../student/data/repositories/student_repository.dart';

/// Figma `17 · Settings` backed by `GET /me`, `GET/PUT /me/notification-preferences`,
/// `POST /auth/change-password`, and `POST /auth/sign-out`.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _studentRepository = StudentRepository();
  final _authRepository = AuthRepository();

  bool _isLoading = true;
  bool _isSigningOut = false;
  UserModel? _user;
  List<NotificationPreferenceItem> _prefs = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _studentRepository.getProfile(),
        _studentRepository
            .getNotificationPreferences()
            .catchError((_) => _defaultPreferences()),
      ]);
      if (!mounted) return;
      final loadedPrefs = results[1] as List<NotificationPreferenceItem>;
      setState(() {
        _user = results[0] as UserModel;
        _prefs = loadedPrefs.isNotEmpty ? loadedPrefs : _defaultPreferences();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _prefs = _defaultPreferences();
        _isLoading = false;
      });
    }
  }

  List<NotificationPreferenceItem> _defaultPreferences() => const [
        NotificationPreferenceItem(
          category: 'GENERAL',
          push: true,
          email: true,
          inApp: true,
        ),
        NotificationPreferenceItem(
          category: 'EXAMS',
          push: true,
          email: true,
          inApp: true,
        ),
        NotificationPreferenceItem(
          category: 'RESULTS',
          push: true,
          email: true,
          inApp: true,
        ),
        NotificationPreferenceItem(
          category: 'AI_STUDY',
          push: false,
          email: false,
          inApp: true,
        ),
        NotificationPreferenceItem(
          category: 'ANNOUNCEMENTS',
          push: true,
          email: true,
          inApp: true,
        ),
      ];

  Future<void> _togglePref(int index, bool value) async {
    final previous = List<NotificationPreferenceItem>.from(_prefs);
    final updated = List<NotificationPreferenceItem>.from(_prefs);
    updated[index] = updated[index].copyWith(push: value);
    setState(() => _prefs = updated);

    try {
      final saved =
          await _studentRepository.updateNotificationPreferences(updated);
      if (mounted && saved.isNotEmpty) {
        setState(() => _prefs = saved);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _prefs = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    await _authRepository.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (_) => false,
    );
  }

  (String, IconData, Color, Color) _prefMeta(String category) {
    final upper = category.toUpperCase();
    if (upper.contains('EXAM')) {
      return (
        'Exam reminders',
        Icons.schedule_rounded,
        AppColors.warningSoft,
        AppColors.warningText,
      );
    }
    if (upper.contains('RESULT')) {
      return (
        'Results published',
        Icons.workspace_premium_outlined,
        AppColors.successSoft,
        AppColors.success,
      );
    }
    if (upper.contains('AI') || upper.contains('STUDY')) {
      return (
        'AI study reminders',
        Icons.auto_awesome_rounded,
        AppColors.purpleSoft,
        AppColors.purple,
      );
    }
    if (upper.contains('ANNOUNCE')) {
      return (
        'Announcements',
        Icons.campaign_outlined,
        AppColors.primarySoft,
        AppColors.primary,
      );
    }
    return (
      'Push notifications',
      Icons.notifications_none_rounded,
      AppColors.warningSoft,
      AppColors.warningText,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.chevron_left_rounded,
                  onPressed: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: 12),
                const Text('Settings', style: AppTextStyles.screenTitle),
              ],
            ),
            const SizedBox(height: 18),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              // Profile card
              AppCard(
                onTap: () => Navigator.pop(context),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    StudentAvatar(
                      initials: user?.initials ?? 'ST',
                      avatarUrl: user?.avatarUrl ?? '',
                      size: 48,
                      fontSize: 16,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Student',
                            style: AppTextStyles.cardTitle,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (user?.studentCode.isNotEmpty == true)
                                user!.studentCode,
                              if (user?.programDisplay.isNotEmpty == true)
                                user!.programDisplay,
                            ].join(' · '),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'ACCOUNT',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    InkWell(
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.setNewPassword,
                        arguments: const SetNewPasswordArgs(
                          mode: PasswordUpdateMode.changePasswordFromSettings,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            _iconBox(
                              Icons.lock_outline_rounded,
                              AppColors.primarySoft,
                              AppColors.primary,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Update password',
                                style: AppTextStyles.cardTitle,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          _iconBox(
                            Icons.mail_outline_rounded,
                            AppColors.primarySoft,
                            AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          const Text('Email', style: AppTextStyles.cardTitle),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              user?.email ?? '—',
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'NOTIFICATION PREFERENCES',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: List.generate(_prefs.length, (i) {
                    final pref = _prefs[i];
                    final (title, icon, bg, fg) = _prefMeta(pref.category);
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              _iconBox(icon, bg, fg),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(title, style: AppTextStyles.cardTitle),
                              ),
                              Switch.adaptive(
                                value: pref.push,
                                activeTrackColor: AppColors.primary,
                                onChanged: (val) => _togglePref(i, val),
                              ),
                            ],
                          ),
                        ),
                        if (i < _prefs.length - 1)
                          const Divider(height: 1, color: AppColors.cardBorder),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'APP',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                padding: EdgeInsets.zero,
                onTap: _isSigningOut ? null : _signOut,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      _iconBox(
                        Icons.logout_rounded,
                        AppColors.dangerSoft,
                        AppColors.danger,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Sign out',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                      if (_isSigningOut)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.danger,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _iconBox(IconData icon, Color bg, Color fg) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: fg),
    );
  }
}
