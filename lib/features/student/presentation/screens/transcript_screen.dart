import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/edu_logo_mark.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../auth/data/models/user_model.dart';
import '../../data/models/student_models.dart';
import '../../data/repositories/student_repository.dart';

/// Figma `12 · Transcript` backed by `GET /student/transcript.pdf`,
/// `GET /student/dashboard`, and `GET /me`.
class TranscriptScreen extends StatefulWidget {
  const TranscriptScreen({super.key});

  @override
  State<TranscriptScreen> createState() => _TranscriptScreenState();
}

class _TranscriptScreenState extends State<TranscriptScreen> {
  final _repository = StudentRepository();

  bool _isLoading = true;
  bool _isDownloading = false;
  bool _isUnofficial = true;
  UserModel? _profile;
  StudentDashboardData? _dashboard;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _repository.getProfile(),
        _repository.getDashboard(),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = results[0] as UserModel;
        _dashboard = results[1] as StudentDashboardData;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generatePdf() async {
    if (!_isUnofficial) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Official stamped transcripts can be requested from the Academic Office.',
          ),
        ),
      );
      return;
    }

    setState(() => _isDownloading = true);
    try {
      final bytes = await _repository.downloadTranscriptPdf();
      final dir = await getTemporaryDirectory();
      final code = _profile?.studentCode.isNotEmpty == true
          ? _profile!.studentCode
          : 'student';
      final file = File('${dir.path}/EduInsight_Transcript_$code.pdf');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'EduInsight Academic Transcript',
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final name = profile != null && profile.name.isNotEmpty && profile.name != 'Student'
        ? profile.name
        : (_dashboard?.studentName ?? 'Student');
    final code = profile != null && profile.studentCode.isNotEmpty
        ? profile.studentCode
        : (_dashboard?.studentCode ?? '—');
    final program = profile != null && profile.programDisplay != 'Student'
        ? profile.programDisplay
        : (_dashboard?.major.isNotEmpty == true ? _dashboard!.major : '—');
    final faculty = profile != null && profile.faculty.isNotEmpty
        ? profile.faculty
        : (_dashboard?.faculty.isNotEmpty == true ? _dashboard!.faculty : '—');
    final yearClass = profile != null && profile.yearAndClass.isNotEmpty
        ? profile.yearAndClass
        : (_dashboard?.yearLevel ?? '—');
    final cgpa = _dashboard?.cgpa ?? 0.0;
    final credits = _dashboard?.creditsCompleted ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
                const Text('Transcript', style: AppTextStyles.screenTitle),
              ],
            ),
            const SizedBox(height: 18),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              // Transcript Preview Card
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(
                          child: EduLogoMark(
                            onDark: false,
                            size: 30,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge.warning(
                          _isUnofficial ? 'Unofficial' : 'Official',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _previewField('Student', name),
                        ),
                        Expanded(
                          child: _previewField('ID', code),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _previewField('Program', program),
                        ),
                        Expanded(
                          child: _previewField(
                            'Year',
                            yearClass.isNotEmpty ? yearClass : '—',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ...List.generate(
                      4,
                      (i) => Container(
                        height: 8,
                        width: i == 3 ? 210 : double.infinity,
                        margin: const EdgeInsets.only(bottom: 7),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'CGPA ${cgpa.toStringAsFixed(2)} · $credits credits',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('PDF Ready', style: AppTextStyles.caption),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text('Transcript type', style: AppTextStyles.title),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _typeTab('Unofficial', _isUnofficial, () {
                      setState(() => _isUnofficial = true);
                    }),
                    _typeTab('Official', !_isUnofficial, () {
                      setState(() => _isUnofficial = false);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Verify information',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardTitle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge.success(
                          'All correct',
                          icon: Icons.check_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _infoRow('Full name', name),
                    _infoRow('Student ID', code),
                    _infoRow('Faculty', faculty),
                    _infoRow('Credits earned', '$credits'),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              AppButton(
                label: 'Generate PDF',
                icon: Icons.description_outlined,
                isLoading: _isDownloading,
                onPressed: _generatePdf,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _previewField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.cardTitle,
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.body),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.cardTitle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeTab(String label, bool selected, VoidCallback onTap) {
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
