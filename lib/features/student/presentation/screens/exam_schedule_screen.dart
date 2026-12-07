import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/student_models.dart';
import '../../data/repositories/student_repository.dart';

/// Figma `09 · Exam Schedule` backed by `GET /student/exams`.
class ExamScheduleScreen extends StatefulWidget {
  const ExamScheduleScreen({super.key});

  @override
  State<ExamScheduleScreen> createState() => _ExamScheduleScreenState();
}

class _ExamScheduleScreenState extends State<ExamScheduleScreen> {
  final _repository = StudentRepository();

  bool _isLoading = true;
  String? _error;
  bool _showUpcoming = true;
  List<StudentExam> _exams = const [];
  late DateTime _weekStart;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _weekStart = _startOfWeek(now);
    _loadExams();
  }

  DateTime _startOfWeek(DateTime d) {
    final normalized = DateTime(d.year, d.month, d.day);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  Future<void> _loadExams() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _repository.getExams();
      if (!mounted) return;
      final upcoming = list.where((e) => e.isUpcoming && e.examDate != null).toList();
      setState(() {
        _exams = list;
        if (upcoming.isNotEmpty) {
          final firstDate = upcoming.first.examDate!;
          _weekStart = _startOfWeek(firstDate);
          _selectedDay = DateTime(firstDate.year, firstDate.month, firstDate.day);
        }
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

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final filtered = _exams.where((e) {
      if (_showUpcoming != e.isUpcoming) return false;
      if (_selectedDay != null && e.examDate != null) {
        // When user taps a specific day in the week strip, keep all or filter
        return true;
      }
      return true;
    }).toList();

    final weekDays = List.generate(7, (i) => _weekStart.add(Duration(days: i)));
    final examDates = _exams
        .where((e) => e.examDate != null)
        .map((e) => DateTime(e.examDate!.year, e.examDate!.month, e.examDate!.day))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadExams,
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
                    child: Text('Exam Schedule', style: AppTextStyles.screenTitle),
                  ),
                  CircleIconButton(
                    icon: Icons.calendar_today_outlined,
                    onPressed: () {
                      setState(() {
                        _weekStart = _startOfWeek(DateTime.now());
                        _selectedDay = null;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Upcoming / Past segmented toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _SegmentButton(
                      label: 'Upcoming',
                      selected: _showUpcoming,
                      onTap: () => setState(() => _showUpcoming = true),
                    ),
                    _SegmentButton(
                      label: 'Past',
                      selected: !_showUpcoming,
                      onTap: () => setState(() => _showUpcoming = false),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Interactive Week Calendar Card
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('MMMM yyyy').format(_weekStart),
                          style: AppTextStyles.title,
                        ),
                        Row(
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.chevron_left_rounded),
                              onPressed: () => setState(() {
                                _weekStart =
                                    _weekStart.subtract(const Duration(days: 7));
                              }),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.chevron_right_rounded),
                              onPressed: () => setState(() {
                                _weekStart =
                                    _weekStart.add(const Duration(days: 7));
                              }),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: weekDays.map((day) {
                        final isSelected = _selectedDay != null &&
                            _sameDay(day, _selectedDay!);
                        final hasExam = examDates.any((d) => _sameDay(d, day));

                        return GestureDetector(
                          onTap: () => setState(() {
                            _selectedDay = isSelected ? null : day;
                          }),
                          child: Container(
                            width: 42,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  DateFormat('E').format(day),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.primaryTint
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasExam
                                        ? (isSelected
                                            ? Colors.white
                                            : AppColors.primary)
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 56),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                AppCard(
                  child: Column(
                    children: [
                      Text(_error!, style: AppTextStyles.body),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadExams,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (filtered.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        size: 36,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _showUpcoming
                            ? 'No upcoming exams found.'
                            : 'No past exams recorded.',
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                )
              else
                ...filtered.asMap().entries.map((entry) {
                  final index = entry.key;
                  final exam = entry.value;
                  final accentColor = switch (index % 3) {
                    0 => AppColors.primary,
                    1 => AppColors.purple,
                    _ => AppColors.warning,
                  };
                  final dateLabel = exam.examDate != null
                      ? DateFormat('EEE, d MMM').format(exam.examDate!)
                      : 'Date TBA';
                  final days = exam.daysRemaining;
                  final badgeLabel = days == null
                      ? exam.examType
                      : days == 0
                          ? 'Today'
                          : days > 0
                              ? 'In $days days'
                              : '${days.abs()}d ago';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dateLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  decoration: BoxDecoration(
                                    color: accentColor,
                                    borderRadius: const BorderRadius.horizontal(
                                      left: Radius.circular(20),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                exam.subjectName,
                                                style: AppTextStyles.cardTitle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            StatusBadge.primary(badgeLabel),
                                          ],
                                        ),
                                        if (exam.subjectCode.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            exam.subjectCode,
                                            style: AppTextStyles.caption,
                                          ),
                                        ],
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 14,
                                          runSpacing: 6,
                                          children: [
                                            _meta(
                                              Icons.schedule_rounded,
                                              exam.timeRange,
                                            ),
                                            _meta(
                                              Icons.location_on_outlined,
                                              exam.room,
                                            ),
                                            if (exam.seat.isNotEmpty)
                                              _meta(
                                                Icons.person_outline_rounded,
                                                'Seat ${exam.seat}',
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
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textBody,
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
