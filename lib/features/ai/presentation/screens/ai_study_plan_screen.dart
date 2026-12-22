import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../student/data/models/student_models.dart';
import '../../../student/data/repositories/student_repository.dart';

/// Figma `15 · AI Study Plan` ("Study Recommendations") backed by
/// `POST /ai/my-recommendations`.
class AiStudyPlanScreen extends StatefulWidget {
  const AiStudyPlanScreen({super.key});

  @override
  State<AiStudyPlanScreen> createState() => _AiStudyPlanScreenState();
}

class _AiStudyPlanScreenState extends State<AiStudyPlanScreen> {
  final _repository = StudentRepository();
  final _storage = TokenStorage();

  bool _isLoading = true;
  String? _error;
  AiStudyRecommendation? _plan;
  Set<String> _completedTaskIds = {};

  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  Future<void> _loadPlan() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _repository.getMyRecommendations(),
        _storage.getCompletedStudyTasks(_todayKey),
      ]);
      if (!mounted) return;
      final plan = results[0] as AiStudyRecommendation;
      final savedCompleted = results[1] as Set<String>;
      final initialCompleted = {
        ...savedCompleted,
        ...plan.tasks.where((t) => t.completed).map((t) => t.id),
      };

      setState(() {
        _plan = plan;
        _completedTaskIds = initialCompleted;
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

  Future<void> _toggleTask(String id) async {
    setState(() {
      if (_completedTaskIds.contains(id)) {
        _completedTaskIds.remove(id);
      } else {
        _completedTaskIds.add(id);
      }
    });
    await _storage.saveCompletedStudyTasks(_todayKey, _completedTaskIds);
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final tasks = plan?.tasks ?? const <StudyTaskItem>[];
    final totalTasks = tasks.length;
    final doneCount = tasks.where((t) => _completedTaskIds.contains(t.id)).length;
    final percent = totalTasks > 0 ? (doneCount / totalTasks).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadPlan,
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              Row(
                children: [
                  CircleIconButton(
                    icon: Icons.chevron_left_rounded,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Study Recommendations',
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.refresh_rounded,
                    onPressed: _loadPlan,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (_isLoading && plan == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null && plan == null)
                AppCard(
                  child: Column(
                    children: [
                      Text(_error!, style: AppTextStyles.body),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadPlan,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (plan != null) ...[
                // Hero Weekly Plan Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.28),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Generated for you · this week',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Weekly study plan',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _heroStat(
                            plan.targetGpa.toStringAsFixed(2),
                            'Target GPA',
                          ),
                          _heroStat('${plan.weeklyHours} h', 'This week'),
                          _heroStat(
                            '${plan.focusSubjects.length}',
                            'Focus subjects',
                          ),
                        ],
                      ),
                      if (totalTasks > 0) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Completed $doneCount of $totalTasks tasks',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryTint,
                              ),
                            ),
                            Text(
                              '${(percent * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        AnimatedProgressBar(
                          value: percent,
                          height: 7,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          color: Colors.white,
                          duration: const Duration(milliseconds: 420),
                        ),
                      ],
                    ],
                  ),
                ),

                if (plan.summary.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Text(plan.summary, style: AppTextStyles.body),
                  ),
                ],

                if (plan.focusSubjects.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text('Focus subjects', style: AppTextStyles.title),
                  const SizedBox(height: 12),
                  ...plan.focusSubjects.map((subj) {
                    final upper = subj.priority.toUpperCase();
                    final badge = upper.contains('HIGH')
                        ? StatusBadge.danger('High')
                        : upper.contains('LOW')
                            ? StatusBadge.success('Low')
                            : StatusBadge.warning('Medium');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    subj.subjectName,
                                    style: AppTextStyles.cardTitle,
                                  ),
                                  if (subj.reason.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      subj.reason,
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                badge,
                                const SizedBox(height: 6),
                                Text(
                                  '${subj.hoursPerWeek} h/week',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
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

                if (tasks.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Today · ${DateFormat('EEE d MMM').format(DateTime.now())}',
                        style: AppTextStyles.title,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...tasks.map((task) {
                    final isDone = _completedTaskIds.contains(task.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () => _toggleTask(task.id),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: AppMotion.fast,
                              curve: AppMotion.crisp,
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: isDone
                                    ? AppColors.primary
                                    : AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isDone
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                              ),
                              child: AnimatedScale(
                                scale: isDone ? 1.0 : 0.0,
                                duration: AppMotion.fast,
                                curve: AppMotion.pop,
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      decoration: isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: isDone
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  if (task.subtitle.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      task.subtitle,
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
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
      ),
    );
  }
}
