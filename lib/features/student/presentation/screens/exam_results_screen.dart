import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/student_models.dart';
import '../../data/repositories/student_repository.dart';

/// Figma `07 · Exam Results` & `18 · Results Not Published`
/// backed by `GET /student/results` and `GET /student/courses/{id}`.
class ExamResultsScreen extends StatefulWidget {
  const ExamResultsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ExamResultsScreen> createState() => _ExamResultsScreenState();
}

class _ExamResultsScreenState extends State<ExamResultsScreen> {
  final _repository = StudentRepository();

  bool _isLoading = true;
  bool _updatingNotificationPref = false;
  String? _error;
  List<SemesterResultGroup> _semesters = const [];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final groups = await _repository.getResults();
      if (!mounted) return;
      setState(() {
        _semesters = groups;
        _selectedIndex = 0;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _enableResultNotifications() async {
    setState(() => _updatingNotificationPref = true);
    try {
      final current = await _repository.getNotificationPreferences();
      final updated = current.map((p) {
        if (p.category.toUpperCase().contains('RESULT')) {
          return p.copyWith(push: true, inApp: true);
        }
        return p;
      }).toList();
      await _repository.updateNotificationPreferences(
        updated.isEmpty
            ? const [
                NotificationPreferenceItem(
                  category: 'RESULTS',
                  push: true,
                  email: true,
                  inApp: true,
                ),
              ]
            : updated,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Result notifications enabled!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _updatingNotificationPref = false);
    }
  }

  void _openSubjectDetail(SubjectResultItem subject) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SubjectDetailSheet(
        subject: subject,
        repository: _repository,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current =
        _semesters.isNotEmpty ? _semesters[_selectedIndex] : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadResults,
          color: AppColors.primary,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              widget.embedded ? 118 : 28,
            ),
            children: [
              // Exact Figma header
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
                    child: Text('Exam Results', style: AppTextStyles.screenTitle),
                  ),
                  CircleIconButton(
                    icon: Icons.download_rounded,
                    tooltip: 'Transcript',
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.transcript),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_semesters.isNotEmpty) ...[
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _semesters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final sem = _semesters[index];
                      final selected = index == _selectedIndex;
                      return PressableScale(
                        scale: 0.94,
                        onTap: () => setState(() => _selectedIndex = index),
                        child: AnimatedContainer(
                          duration: AppMotion.fast,
                          curve: AppMotion.crisp,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!sem.isPublished) ...[
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 12,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                sem.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? Colors.white
                                      : sem.isPublished
                                          ? AppColors.textBody
                                          : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                AppCard(
                  child: Column(
                    children: [
                      Text(_error!, style: AppTextStyles.body),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadResults,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: AppMotion.settle,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.025),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: (current == null || !current.isPublished)
                      ? KeyedSubtree(
                          key: ValueKey('unpub_${current?.label ?? 'none'}'),
                          child: _ResultsNotPublishedView(
                            semesterTitle:
                                current?.fullTitle ?? 'Current Semester',
                            scoresEntered: current?.scoresEntered ?? true,
                            verificationInProgress:
                                current?.verificationInProgress ?? true,
                            isLoading: _updatingNotificationPref,
                            onTurnOnNotifications: _enableResultNotifications,
                          ),
                        )
                      : KeyedSubtree(
                          key: ValueKey('pub_${current.label}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Exact Figma blue summary banner (radius 24)
                              PressableScale(
                                scale: 0.985,
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.gpaProgress,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.cardGradient,
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: AppColors.primaryShadow,
                                  ),
                                  child: Row(
                                    children: [
                                      _summaryCol(
                                        current.semesterGpa.toStringAsFixed(2),
                                        'Semester GPA',
                                      ),
                                      _summaryCol(
                                        '${current.credits}',
                                        'Credits',
                                      ),
                                      _summaryCol(
                                        '${current.subjects.length}',
                                        'Subjects',
                                      ),
                                      _summaryCol(
                                        current.averageScore.toStringAsFixed(1),
                                        'Average',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Subjects',
                                      style: AppTextStyles.title,
                                    ),
                                  ),
                                  if (current.publishedAt.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Published ${current.publishedAt}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.caption,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 16),
                              ...current.subjects.map((subject) {
                                final progress =
                                    (subject.score / 100).clamp(0.0, 1.0);
                                final isStrong = subject.score >= 80;
                                final badgeBg = isStrong
                                    ? AppColors.successSoft
                                    : AppColors.warningSoft;
                                final badgeFg = isStrong
                                    ? AppColors.success
                                    : AppColors.warningText;
                                final barColor = isStrong
                                    ? AppColors.primary
                                    : AppColors.warning;
                                final metricColor = isStrong
                                    ? AppColors.textBody
                                    : AppColors.warningText;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: AppCard(
                                    onTap: () => _openSubjectDetail(subject),
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    subject.subjectName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style:
                                                        AppTextStyles.cardTitle,
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    '${subject.subjectCode} · ${subject.credits} credits',
                                                    style:
                                                        AppTextStyles.caption,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: badgeBg,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  subject.letterGrade,
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    color: badgeFg,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        // Full-width bar row matching exact Figma spec
                                        Row(
                                          children: [
                                            Expanded(
                                              child: AnimatedProgressBar(
                                                value: progress,
                                                height: 6,
                                                backgroundColor:
                                                    AppColors.surfaceTrack,
                                                color: barColor,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            SizedBox(
                                              width: 66,
                                              child: Text(
                                                'Score ${subject.score.toStringAsFixed(0)}',
                                                textAlign: TextAlign.right,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: metricColor,
                                                  fontFeatures:
                                                      AppTextStyles.tabular,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            SizedBox(
                                              width: 50,
                                              child: Text(
                                                'GPA ${subject.gpa.toStringAsFixed(1)}',
                                                textAlign: TextAlign.right,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: metricColor,
                                                  fontFeatures:
                                                      AppTextStyles.tabular,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryCol(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFeatures: AppTextStyles.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.primaryTintSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma `18 · Results Not Published` view.
class _ResultsNotPublishedView extends StatelessWidget {
  const _ResultsNotPublishedView({
    required this.semesterTitle,
    required this.scoresEntered,
    required this.verificationInProgress,
    required this.isLoading,
    required this.onTurnOnNotifications,
  });

  final String semesterTitle;
  final bool scoresEntered;
  final bool verificationInProgress;
  final bool isLoading;
  final VoidCallback onTurnOnNotifications;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 24),
        GentleReveal(
          fromScale: 0.88,
          offsetY: 8,
          child: Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 24,
                  spreadRadius: 6,
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  size: 32,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Results not published yet',
          style: AppTextStyles.screenTitle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Your $semesterTitle results are still being verified by the Academic Office. We will notify you as soon as they are published.',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 28),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Publishing status', style: AppTextStyles.cardTitle),
              const SizedBox(height: 16),
              _statusRow(
                done: scoresEntered,
                inProgress: false,
                label: 'Scores entered by professors',
                trailing: const Text(
                  'Done',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _statusRow(
                done: false,
                inProgress: verificationInProgress,
                label: 'Results verification',
                trailing: StatusBadge.primary('In progress'),
              ),
              const SizedBox(height: 14),
              _statusRow(
                done: false,
                inProgress: false,
                label: 'Published to students',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppButton(
          label: 'Turn on result notifications',
          icon: Icons.notifications_none_rounded,
          outlined: true,
          isLoading: isLoading,
          onPressed: onTurnOnNotifications,
        ),
      ],
    );
  }

  Widget _statusRow({
    required bool done,
    required bool inProgress,
    required String label,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: done
                ? AppColors.success
                : Colors.transparent,
            shape: BoxShape.circle,
            border: done
                ? null
                : Border.all(
                    color: inProgress ? AppColors.primary : AppColors.border,
                    width: 2,
                  ),
          ),
          child: Center(
            child: done
                ? const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: Colors.white,
                  )
                : inProgress
                    ? Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: done || inProgress ? FontWeight.w600 : FontWeight.w500,
              color: done || inProgress
                  ? AppColors.textPrimary
                  : AppColors.textMuted,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _SubjectDetailSheet extends StatelessWidget {
  const _SubjectDetailSheet({
    required this.subject,
    required this.repository,
  });

  final SubjectResultItem subject;
  final StudentRepository repository;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subject.subjectName, style: AppTextStyles.title),
                    const SizedBox(height: 2),
                    Text(
                      '${subject.subjectCode} · ${subject.credits} credits',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              StatusBadge.success('Grade ${subject.letterGrade}'),
            ],
          ),
          const SizedBox(height: 16),
          if (subject.classSectionId.isNotEmpty)
            FutureBuilder<Map<String, dynamic>>(
              future: repository.getCourseDetail(subject.classSectionId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final data = snapshot.data ?? const {};
                final assessments = (data['assessments'] is List)
                    ? (data['assessments'] as List)
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList()
                    : const <Map<String, dynamic>>[];
                if (assessments.isEmpty) {
                  return _fallbackScoreSummary();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Assessments', style: AppTextStyles.cardTitle),
                    const SizedBox(height: 8),
                    ...assessments.map(
                      (a) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${a['name'] ?? a['title'] ?? 'Assessment'} (${a['weight'] ?? ''})',
                              style: AppTextStyles.body,
                            ),
                            Text(
                              '${a['score'] ?? '--'} / ${a['maxScore'] ?? 100}',
                              style: AppTextStyles.cardTitle,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            )
          else
            _fallbackScoreSummary(),
        ],
      ),
    );
  }

  Widget _fallbackScoreSummary() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _metric('Score', subject.score.toStringAsFixed(1)),
          _metric('Grade Point', subject.gpa.toStringAsFixed(2)),
          _metric('Credits', '${subject.credits}'),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Column(
      children: [
        Text(value, style: AppTextStyles.title),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}
