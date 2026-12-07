import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/gpa_charts.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../student/data/models/student_models.dart';
import '../../../student/data/repositories/student_repository.dart';

/// Figma `14 · AI Analytics` backed by `POST /ai/my-gpa-prediction`,
/// `GET /student/gpa-history`, and `GET /student/results`.
class AiAnalyticsScreen extends StatefulWidget {
  const AiAnalyticsScreen({super.key});

  @override
  State<AiAnalyticsScreen> createState() => _AiAnalyticsScreenState();
}

class _AiAnalyticsScreenState extends State<AiAnalyticsScreen> {
  final _repository = StudentRepository();

  bool _isLoading = true;
  String? _error;
  AiGpaPrediction? _prediction;
  List<GpaHistoryPoint> _history = const [];
  List<SubjectResultItem> _subjects = const [];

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
        _repository.getMyGpaPrediction(),
        _repository.getGpaHistory().catchError((_) => <GpaHistoryPoint>[]),
        _repository.getResults().catchError((_) => <SemesterResultGroup>[]),
      ]);
      if (!mounted) return;
      final semGroups = results[2] as List<SemesterResultGroup>;
      final published = semGroups.where((g) => g.isPublished).toList();
      final latestSubjects =
          published.isNotEmpty ? published.first.subjects : const <SubjectResultItem>[];

      setState(() {
        _prediction = results[0] as AiGpaPrediction;
        _history = results[1] as List<GpaHistoryPoint>;
        _subjects = latestSubjects;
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
    final pred = _prediction;
    final isLowRisk = pred == null ||
        pred.riskLevel.contains('LOW') ||
        pred.riskLevel.contains('NONE') ||
        pred.riskLevel.contains('ON_TRACK');
    final deltaSinceStart = _history.length >= 2
        ? _history.last.gpa - _history.first.gpa
        : 0.0;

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
                    child: Text('AI Analytics', style: AppTextStyles.screenTitle),
                  ),
                  CircleIconButton(
                    icon: Icons.refresh_rounded,
                    onPressed: _loadData,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (_isLoading && pred == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null && pred == null)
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
              else ...[
                // Status Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isLowRisk
                        ? AppColors.successSoft
                        : AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.shield_outlined,
                          color: isLowRisk
                              ? AppColors.success
                              : AppColors.warningText,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pred?.statusText ?? 'Academic status: On track',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isLowRisk
                                    ? const Color(0xFF14532D)
                                    : AppColors.warningText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pred?.subtitle ?? '',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isLowRisk
                                    ? AppColors.success
                                    : AppColors.warningText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // GPA Trend Card
                AppCard(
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
                          if (deltaSinceStart != 0) ...[
                            const SizedBox(width: 8),
                            StatusBadge.success(
                              '${deltaSinceStart >= 0 ? '+' : ''}${deltaSinceStart.toStringAsFixed(2)} since ${_history.first.label}',
                              icon: Icons.trending_up_rounded,
                            ),
                          ],
                        ],
                      ),
                      if (pred != null && pred.predictedGpa > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Predicted next semester GPA: ${pred.predictedGpa.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      GpaTrendChart(
                        points: _history
                            .map((e) => GpaChartDatum(label: e.label, gpa: e.gpa))
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Subject comparison
                if (_subjects.isNotEmpty)
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Subject comparison',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.title,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _legendDot(AppColors.primary, 'You'),
                                const SizedBox(width: 10),
                                _legendDot(const Color(0xFFCBD5E1), 'Class avg'),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ..._subjects.map((sub) {
                          final classAvg = sub.classAverage ?? 78.0;
                          final belowAvg = sub.score < classAvg;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        sub.subjectName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.body,
                                      ),
                                    ),
                                    Text(
                                      '${sub.score.toStringAsFixed(0)} / ${classAvg.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: belowAvg
                                            ? AppColors.warningText
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: (sub.score / 100).clamp(0.0, 1.0),
                                    minHeight: 7,
                                    backgroundColor: AppColors.surfaceMuted,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      belowAvg
                                          ? AppColors.warning
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: (classAvg / 100).clamp(0.0, 1.0),
                                    minHeight: 5,
                                    backgroundColor: AppColors.surfaceMuted,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      Color(0xFFCBD5E1),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}
