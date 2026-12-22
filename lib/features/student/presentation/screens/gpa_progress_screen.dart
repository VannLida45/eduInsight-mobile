import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/gpa_charts.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../data/models/student_models.dart';
import '../../data/repositories/student_repository.dart';

/// Figma `08 · GPA & CGPA` ("Academic Progress") backed by
/// `GET /student/gpa-history` and `GET /student/dashboard`.
class GpaProgressScreen extends StatefulWidget {
  const GpaProgressScreen({super.key});

  @override
  State<GpaProgressScreen> createState() => _GpaProgressScreenState();
}

class _GpaProgressScreenState extends State<GpaProgressScreen> {
  final _repository = StudentRepository();

  bool _isLoading = true;
  String? _error;
  StudentDashboardData? _dashboard;
  List<GpaHistoryPoint> _history = const [];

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
        _repository.getDashboard(),
        _repository.getGpaHistory(),
      ]);
      if (!mounted) return;
      setState(() {
        _dashboard = results[0] as StudentDashboardData;
        _history = results[1] as List<GpaHistoryPoint>;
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

  @override
  Widget build(BuildContext context) {
    final dash = _dashboard;
    final latestTerm = _history.isNotEmpty ? _history.last : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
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
                      'Academic Progress',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_isLoading && dash == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null && dash == null)
                AppCard(
                  child: Column(
                    children: [
                      Text(_error!, style: AppTextStyles.body),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (dash != null) ...[
                // Top 2 KPI cards
                GentleReveal(
                  offsetY: 10,
                  child: Row(
                    children: [
                      Expanded(
                        child: AppCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.workspace_premium_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text('CGPA', style: AppTextStyles.caption),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  AnimatedNumber(
                                    value: dash.cgpa,
                                    begin: dash.cgpa > 0
                                        ? (dash.cgpa - 0.5).clamp(0, 4)
                                        : 0,
                                    formatter: (v) => v.toStringAsFixed(2),
                                    style: AppTextStyles.display,
                                  ),
                                  const SizedBox(width: 6),
                                  const Flexible(
                                    child: Text(
                                      'Overall',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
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
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.successSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.trending_up_rounded,
                                  color: AppColors.success,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Semester GPA',
                                style: AppTextStyles.caption,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  AnimatedNumber(
                                    value: dash.semesterGpa,
                                    begin: dash.semesterGpa > 0
                                        ? (dash.semesterGpa - 0.5).clamp(0, 4)
                                        : 0,
                                    formatter: (v) => v.toStringAsFixed(2),
                                    style: AppTextStyles.display,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      latestTerm?.label ?? 'Latest',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // GPA Trend chart card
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
                              child: Text('GPA trend', style: AppTextStyles.title),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Average ',
                                  style: AppTextStyles.caption,
                                ),
                                Text(
                                  dash.averageScore.toStringAsFixed(2),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                    fontFeatures: AppTextStyles.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        GpaTrendChart(
                          points: _history
                              .map((e) => GpaChartDatum(label: e.label, gpa: e.gpa))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Credits Donut card
                GentleReveal(
                  delay: const Duration(milliseconds: 130),
                  offsetY: 10,
                  child: AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Credits', style: AppTextStyles.title),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            CreditsDonutRing(
                              progress: dash.graduationProgress,
                              percentLabel: '${dash.graduationPercent}%',
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                children: [
                                  _creditRow(
                                    color: AppColors.primary,
                                    label: 'Completed credits',
                                    value: '${dash.creditsCompleted}',
                                  ),
                                  const SizedBox(height: 12),
                                  _creditRow(
                                    color: AppColors.primaryTint,
                                    label: 'Remaining credits',
                                    value: '${dash.remainingCredits}',
                                  ),
                                  const SizedBox(height: 12),
                                  _creditRow(
                                    color: AppColors.border,
                                    label: 'Required to graduate',
                                    value: '${dash.creditsRequired}',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Semester breakdown table
                if (_history.isNotEmpty)
                  GentleReveal(
                    delay: const Duration(milliseconds: 180),
                    offsetY: 10,
                    child: AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          const Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  'Semester',
                                  style: AppTextStyles.caption,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Credits',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.caption,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'GPA',
                                  textAlign: TextAlign.right,
                                  style: AppTextStyles.caption,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 22, color: AppColors.divider),
                          ..._history.reversed.map(
                            (term) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      term.fullTitle,
                                      style: AppTextStyles.cardTitle,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      '${term.credits}',
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.body,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      term.gpa.toStringAsFixed(2),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                        fontFeatures: AppTextStyles.tabular,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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

  Widget _creditRow({
    required Color color,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: AppTextStyles.caption)),
        Text(value, style: AppTextStyles.cardTitle),
      ],
    );
  }
}
