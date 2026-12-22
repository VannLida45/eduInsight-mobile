import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/student_avatar.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../student/data/models/student_models.dart';
import '../../../student/data/repositories/student_repository.dart';

/// Figma `06 · My Profile` backed by `GET /me`, `PUT /me`, and `GET /student/dashboard`.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _repository = StudentRepository();

  bool _isLoading = true;
  UserModel? _user;
  StudentDashboardData? _dashboard;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _repository.getProfile(),
        _repository.getDashboard().catchError(
              (_) => const StudentDashboardData(
                studentName: '',
                studentCode: '',
                major: '',
                faculty: '',
                department: '',
                yearLevel: '',
                classGroup: '',
                cgpa: 0,
                gpaDelta: 0,
                semesterGpa: 0,
                creditsCompleted: 0,
                creditsRequired: 136,
                averageScore: 0,
                aiRecommendationSummary: '',
                upcomingExams: [],
                recentAnnouncements: [],
              ),
            ),
      ]);
      if (!mounted) return;
      setState(() {
        _user = results[0] as UserModel;
        _dashboard = results[1] as StudentDashboardData;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showEditContactSheet() async {
    final user = _user;
    if (user == null) return;
    final phoneController = TextEditingController(text: user.phone);
    final addressController = TextEditingController(text: user.address);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Update Contact Info', style: AppTextStyles.title),
            const SizedBox(height: 14),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone number'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addressController,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () async {
                  try {
                    final updated = await _repository.updateProfile(
                      phone: phoneController.text.trim(),
                      address: addressController.text.trim(),
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (mounted) setState(() => _user = updated);
                  } on ApiException catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.message)),
                    );
                  }
                },
                child: const Text('Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final dash = _dashboard;

    final name = user?.name.isNotEmpty == true && user!.name != 'Student'
        ? user.name
        : (dash?.studentName ?? 'Student');
    final program = user != null && user.programDisplay != 'Student'
        ? user.programDisplay
        : (dash?.major.isNotEmpty == true ? dash!.major : '—');
    final studentId = user?.studentCode.isNotEmpty == true
        ? user!.studentCode
        : (dash?.studentCode ?? '—');
    final faculty = user?.faculty.isNotEmpty == true
        ? user!.faculty
        : (dash?.faculty.isNotEmpty == true ? dash!.faculty : '—');
    final department = user?.department.isNotEmpty == true
        ? user!.department
        : (dash?.department.isNotEmpty == true ? dash!.department : '—');
    final level = user?.yearLevel.isNotEmpty == true
        ? user!.yearLevel
        : (dash?.yearLevel.isNotEmpty == true ? dash!.yearLevel : 'Student');
    final yearClass = user?.yearAndClass.isNotEmpty == true
        ? user!.yearAndClass
        : level;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadProfile,
          color: AppColors.primary,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              widget.embedded ? 112 : 28,
            ),
            children: [
              Row(
                children: [
                  if (!widget.embedded) ...[
                    CircleIconButton(
                      icon: Icons.chevron_left_rounded,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 12),
                  ],
                  const Expanded(
                    child: Text('My Profile', style: AppTextStyles.screenTitle),
                  ),
                  CircleIconButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.settings),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (_isLoading && user == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                // Hero Profile Summary Card
                GentleReveal(
                  offsetY: 10,
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 22,
                    ),
                    borderRadius: 24,
                    child: Column(
                      children: [
                        StudentAvatar(
                          initials: user?.initials ?? 'ST',
                          avatarUrl: user?.avatarUrl ?? '',
                          size: 76,
                          fontSize: 26,
                        ),
                        const SizedBox(height: 12),
                        Text(name, style: AppTextStyles.title),
                        const SizedBox(height: 3),
                        Text(program, style: AppTextStyles.caption),
                        const SizedBox(height: 10),
                        StatusBadge.success(
                          user?.status ?? 'Active',
                          showDot: true,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            _statCol(
                              (dash?.cgpa ?? 0.0).toStringAsFixed(2),
                              'CGPA',
                            ),
                            _statCol(
                              '${dash?.creditsCompleted ?? 0}',
                              'Credits',
                            ),
                            _statCol(level, 'Level'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Student information card
                GentleReveal(
                  delay: const Duration(milliseconds: 70),
                  offsetY: 10,
                  child: AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Student information',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cardTitle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 12,
                                  color: AppColors.textSecondary,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Read only',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _infoTile(Icons.person_outline_rounded, 'Student ID', studentId),
                      _infoTile(Icons.badge_outlined, 'Full name', name),
                      _infoTile(Icons.school_outlined, 'Faculty', faculty),
                      _infoTile(Icons.grid_view_rounded, 'Department', department),
                      _infoTile(Icons.calendar_today_outlined, 'Year · Class', yearClass),
                      if (user?.email.isNotEmpty == true)
                        _infoTile(Icons.mail_outline_rounded, 'Email', user!.email),
                      if (user?.phone.isNotEmpty == true)
                        _infoTile(Icons.phone_outlined, 'Phone', user!.phone),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _showEditContactSheet,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Update contact info'),
                        ),
                      ),
                    ],
                  ),
                ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCol(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                const SizedBox(height: 1),
                Text(value, style: AppTextStyles.cardTitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
