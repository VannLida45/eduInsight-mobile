import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/student_avatar.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../data/models/student_models.dart';
import '../../data/repositories/student_repository.dart';

/// Figma `05 · Home Dashboard` backed by `GET /student/dashboard`,
/// `GET /student/exams`, and `GET /announcements/feed`.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({
    super.key,
    required this.unreadCount,
    required this.onNavigateTab,
    required this.onRefreshNotifications,
  });

  final int unreadCount;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onRefreshNotifications;

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final _studentRepository = StudentRepository();
  final _authRepository = AuthRepository();

  bool _isLoading = true;
  String? _error;
  UserModel? _user;
  StudentDashboardData? _dashboard;
  List<StudentExam> _exams = const [];
  List<AnnouncementItem> _announcements = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _studentRepository.getDashboard(),
        _authRepository.getCurrentUser().catchError((_) => const UserModel(id: '', name: 'Student', email: '')),
        _studentRepository.getExams().catchError((_) => <StudentExam>[]),
        _studentRepository.getAnnouncementsFeed(limit: 3).catchError((_) => <AnnouncementItem>[]),
      ]);
      if (!mounted) return;
      final dash = results[0] as StudentDashboardData;
      final user = results[1] as UserModel;
      final exams = (results[2] as List<StudentExam>)
          .where((e) => e.isUpcoming)
          .toList();
      final announcements = results[3] as List<AnnouncementItem>;

      setState(() {
        _dashboard = dash;
        _user = user;
        _exams = exams.isNotEmpty ? exams : dash.upcomingExams;
        _announcements =
            announcements.isNotEmpty ? announcements : dash.recentAnnouncements;
        _isLoading = false;
      });
      widget.onRefreshNotifications();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _dashboard?.studentName.isNotEmpty == true &&
            _dashboard!.studentName != 'Student'
        ? _dashboard!.studentName
        : (_user?.name ?? 'Student');
    final initials = JsonHelpers.initials(displayName);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
            children: [
              // Top bar
              Row(
                children: [
                  StudentAvatar(
                    initials: initials,
                    avatarUrl: _user?.avatarUrl ?? '',
                    size: 42,
                    fontSize: 15,
                    onTap: () => widget.onNavigateTab(4),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.notifications_none_rounded,
                    showDot: widget.unreadCount > 0,
                    onPressed: () => widget.onNavigateTab(3),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (_isLoading && _dashboard == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null && _dashboard == null)
                _ErrorStateCard(message: _error!, onRetry: _loadData)
              else ...[
                _buildHeroGpaCard(_dashboard!),
                const SizedBox(height: 18),
                _buildQuickActions(),
                const SizedBox(height: 18),
                _buildAiRecommendationCard(_dashboard!),
                const SizedBox(height: 22),
                _buildUpcomingExamsSection(),
                if (_announcements.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  _buildAnnouncementsSection(),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroGpaCard(StudentDashboardData dash) {
    final deltaSign = dash.gpaDelta >= 0 ? '+' : '';
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -35,
            top: -35,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: -10,
            bottom: -45,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cumulative GPA',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryTint,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$deltaSign${dash.gpaDelta.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      dash.cgpa.toStringAsFixed(2),
                      style: AppTextStyles.heroNumber,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      '/ 4.00',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryTint,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _heroKpi(
                        dash.semesterGpa.toStringAsFixed(2),
                        'Semester GPA',
                      ),
                    ),
                    Expanded(
                      child: _heroKpi(
                        '${dash.creditsCompleted}',
                        'Credits done',
                      ),
                    ),
                    Expanded(
                      child: _heroKpi(
                        dash.averageScore.toStringAsFixed(2),
                        'Average',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Graduation progress',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryTint,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${dash.creditsCompleted} / ${dash.creditsRequired} credits',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: dash.graduationProgress,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroKpi(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.primaryTint,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        _QuickActionTile(
          label: 'Results',
          icon: Icons.show_chart_rounded,
          bgColor: AppColors.primarySoft,
          iconColor: AppColors.primary,
          onTap: () => widget.onNavigateTab(1),
        ),
        const SizedBox(width: 10),
        _QuickActionTile(
          label: 'GPA',
          icon: Icons.trending_up_rounded,
          bgColor: AppColors.successSoft,
          iconColor: AppColors.success,
          onTap: () => Navigator.pushNamed(context, AppRoutes.gpaProgress),
        ),
        const SizedBox(width: 10),
        _QuickActionTile(
          label: 'Exams',
          icon: Icons.calendar_today_rounded,
          bgColor: AppColors.warningSoft,
          iconColor: AppColors.warningText,
          onTap: () => Navigator.pushNamed(context, AppRoutes.examSchedule),
        ),
        const SizedBox(width: 10),
        _QuickActionTile(
          label: 'Transcript',
          icon: Icons.description_outlined,
          bgColor: AppColors.purpleSoft,
          iconColor: AppColors.purple,
          onTap: () => Navigator.pushNamed(context, AppRoutes.transcript),
        ),
      ],
    );
  }

  Widget _buildAiRecommendationCard(StudentDashboardData dash) {
    final text = dash.aiRecommendationSummary.isNotEmpty
        ? dash.aiRecommendationSummary
        : 'Review your subject insights and personalized weekly targets to boost your upcoming semester GPA.';
    return AppCard(
      onTap: () => Navigator.pushNamed(context, AppRoutes.aiStudyPlan),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppColors.buttonGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI RECOMMENDATION',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View study plan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingExamsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Upcoming exams', style: AppTextStyles.title),
            TextButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.examSchedule),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'See all',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_exams.isEmpty)
          const AppCard(
            child: Row(
              children: [
                Icon(Icons.event_available_rounded, color: AppColors.primary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No upcoming exams scheduled right now.',
                    style: AppTextStyles.body,
                  ),
                ),
              ],
            ),
          )
        else
          ..._exams.take(2).map((exam) {
            final date = exam.examDate;
            final month = date != null
                ? DateFormat('MMM').format(date).toUpperCase()
                : 'TBA';
            final day = date != null ? DateFormat('dd').format(date) : '--';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.examSchedule),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            month,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            day,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exam.subjectName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardTitle,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${exam.timeRange} · ${exam.room}',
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
            );
          }),
      ],
    );
  }

  Widget _buildAnnouncementsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Announcements', style: AppTextStyles.title),
            TextButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.announcements),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'See all',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._announcements.take(2).map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.announcementDetail,
                    arguments: item,
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.campaign_outlined,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cardTitle,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.body,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
              ),
            ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        borderRadius: 18,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  const _ErrorStateCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 36, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: AppTextStyles.body),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
