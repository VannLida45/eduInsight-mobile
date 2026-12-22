import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../../../shared/widgets/student_avatar.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../data/models/student_models.dart';
import '../../data/repositories/student_repository.dart';

/// Figma `05 · Home Dashboard` backed by `GET /student/dashboard`,
/// `GET /student/exams`, `GET /student/results`, and `GET /announcements/feed`.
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
  final _scrollController = ScrollController();

  bool _isLoading = true;
  String? _error;
  double _scrollOffset = 0;
  UserModel? _user;
  StudentDashboardData? _dashboard;
  List<StudentExam> _exams = const [];
  List<SubjectResultItem> _recentResults = const [];
  List<AnnouncementItem> _announcements = const [];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadData();
  }

  void _onScroll() {
    final next = _scrollController.offset.clamp(0.0, 220.0);
    if ((next - _scrollOffset).abs() > 1.0 && mounted) {
      setState(() => _scrollOffset = next);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _studentRepository.getDashboard(),
        _authRepository
            .getCurrentUser()
            .catchError((_) => const UserModel(id: '', name: 'Student', email: '')),
        _studentRepository.getExams().catchError((_) => <StudentExam>[]),
        _studentRepository
            .getAnnouncementsFeed(limit: 3)
            .catchError((_) => <AnnouncementItem>[]),
        _studentRepository
            .getResults()
            .catchError((_) => <SemesterResultGroup>[]),
      ]);
      if (!mounted) return;
      final dash = results[0] as StudentDashboardData;
      final user = results[1] as UserModel;
      final exams = (results[2] as List<StudentExam>)
          .where((e) => e.isUpcoming)
          .toList();
      final announcements = results[3] as List<AnnouncementItem>;
      final resultGroups = results[4] as List<SemesterResultGroup>;
      final published = resultGroups.where((g) => g.isPublished).toList();
      final recentSubjects = published.isNotEmpty
          ? published.first.subjects.take(3).toList()
          : const <SubjectResultItem>[];

      setState(() {
        _dashboard = dash;
        _user = user;
        _exams = exams.isNotEmpty ? exams : dash.upcomingExams;
        _recentResults = recentSubjects;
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

  String _relativeTime(DateTime? date) {
    if (date == null) return 'Recent';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes.clamp(1, 59)}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays}d ago';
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
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 118),
            children: [
              // Top bar (exact Figma: 44px avatar, greeting, 44px bell)
              Row(
                children: [
                  PressableScale(
                    scale: 0.93,
                    onTap: () => widget.onNavigateTab(4),
                    child: StudentAvatar(
                      initials: initials,
                      avatarUrl: _user?.avatarUrl ?? '',
                      size: 44,
                      fontSize: 16,
                    ),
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
                            letterSpacing: -0.2,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.notifications_none_rounded,
                    size: 44,
                    showDot: widget.unreadCount > 0,
                    onPressed: () => widget.onNavigateTab(3),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              if (_isLoading && _dashboard == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null && _dashboard == null)
                _ErrorStateCard(message: _error!, onRetry: _loadData)
              else ...[
                GentleReveal(
                  offsetY: 12,
                  child: _buildHeroGpaCard(_dashboard!),
                ),
                const SizedBox(height: 22),
                GentleReveal(
                  delay: const Duration(milliseconds: 60),
                  offsetY: 10,
                  child: _buildQuickActions(),
                ),
                const SizedBox(height: 22),
                GentleReveal(
                  delay: const Duration(milliseconds: 110),
                  offsetY: 10,
                  child: _buildAiRecommendationCard(_dashboard!),
                ),
                const SizedBox(height: 24),
                GentleReveal(
                  delay: const Duration(milliseconds: 150),
                  offsetY: 10,
                  child: _buildUpcomingExamsSection(),
                ),
                if (_recentResults.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  GentleReveal(
                    delay: const Duration(milliseconds: 185),
                    offsetY: 10,
                    child: _buildRecentResultsSection(),
                  ),
                ],
                if (_announcements.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  GentleReveal(
                    delay: const Duration(milliseconds: 215),
                    offsetY: 10,
                    child: _buildAnnouncementsSection(),
                  ),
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
    // Gentle scroll-linked parallax on the ambient rings.
    final drift = _scrollOffset * 0.14;

    return PressableScale(
      scale: 0.988,
      onTap: () => Navigator.pushNamed(context, AppRoutes.gpaProgress),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppColors.primaryShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -30 - drift * 0.4,
              top: -60 + drift,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              right: -20 + drift * 0.3,
              bottom: -36 + drift * 0.6,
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
                          fontSize: 14,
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
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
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
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      AnimatedNumber(
                        value: dash.cgpa,
                        begin: dash.cgpa > 0 ? (dash.cgpa - 0.6).clamp(0, 4) : 0,
                        duration: const Duration(milliseconds: 800),
                        formatter: (v) => v.toStringAsFixed(2),
                        style: AppTextStyles.heroNumber,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '/ 4.00',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryTintSoft,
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
                          fontFeatures: AppTextStyles.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedProgressBar(
                    value: dash.graduationProgress,
                    height: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    color: Colors.white,
                    duration: const Duration(milliseconds: 820),
                  ),
                ],
              ),
            ),
          ],
        ),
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
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontFeatures: AppTextStyles.tabular,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.primaryTintSoft,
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

  /// Exact Figma flat #EFF6FF soft-blue AI recommendation card with #2563EB icon box.
  Widget _buildAiRecommendationCard(StudentDashboardData dash) {
    final text = dash.aiRecommendationSummary.isNotEmpty
        ? dash.aiRecommendationSummary
        : 'Review your subject insights and personalized weekly targets to boost your upcoming semester GPA.';
    return PressableScale(
      scale: 0.985,
      onTap: () => Navigator.pushNamed(context, AppRoutes.aiStudyPlan),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI RECOMMENDATION',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.43,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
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
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String actionLabel,
    VoidCallback onAction,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTextStyles.title),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onAction,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              actionLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Exact Figma grouped white card with crisp #F1F5F9 dividers.
  Widget _buildUpcomingExamsSection() {
    final visible = _exams.take(2).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          'Upcoming exams',
          'See all',
          () => Navigator.pushNamed(context, AppRoutes.examSchedule),
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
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
          AppCard(
            padding: EdgeInsets.zero,
            onTap: () => Navigator.pushNamed(context, AppRoutes.examSchedule),
            child: Column(
              children: List.generate(visible.length, (i) {
                final exam = visible[i];
                final date = exam.examDate;
                final month = date != null
                    ? DateFormat('MMM').format(date).toUpperCase()
                    : 'TBA';
                final day =
                    date != null ? DateFormat('dd').format(date) : '--';
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  month,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                                Text(
                                  day,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                    height: 1.1,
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
                                const SizedBox(height: 4),
                                Text(
                                  '${exam.timeRange} · ${exam.room}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                    if (i < visible.length - 1)
                      const Divider(height: 1, color: AppColors.divider),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }

  /// Exact Figma "Recent results" grouped white card (was missing previously).
  Widget _buildRecentResultsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          'Recent results',
          'View all',
          () => widget.onNavigateTab(1),
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: EdgeInsets.zero,
          onTap: () => widget.onNavigateTab(1),
          child: Column(
            children: List.generate(_recentResults.length, (i) {
              final subject = _recentResults[i];
              final isStrong = subject.score >= 80;
              final scoreColor =
                  isStrong ? AppColors.textPrimary : AppColors.warningText;
              final badgeBg =
                  isStrong ? AppColors.successSoft : AppColors.warningSoft;
              final badgeFg =
                  isStrong ? AppColors.success : AppColors.warningText;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subject.subjectName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${subject.credits} credits',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          subject.score.toStringAsFixed(0),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: scoreColor,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 36,
                          height: 28,
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              subject.letterGrade,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: badgeFg,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < _recentResults.length - 1)
                    const Divider(height: 1, color: AppColors.divider),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  /// Exact Figma "Latest announcement" card with category pill + relative time.
  Widget _buildAnnouncementsSection() {
    final item = _announcements.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          'Latest announcement',
          'See all',
          () => Navigator.pushNamed(context, AppRoutes.announcements),
        ),
        const SizedBox(height: 12),
        AppCard(
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.announcementDetail,
            arguments: item,
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.category,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _relativeTime(item.publishedAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (item.body.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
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
        padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
        borderRadius: 20,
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
                color: AppColors.textBody,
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
