import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/edu_logo_mark.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/student_models.dart';

/// Figma `11 · Announcement Detail`.
class AnnouncementDetailScreen extends StatelessWidget {
  const AnnouncementDetailScreen({super.key, required this.announcement});

  final AnnouncementItem announcement;

  @override
  Widget build(BuildContext context) {
    final publishedText = announcement.publishedAt != null
        ? DateFormat('d MMM yyyy · hh:mm a').format(announcement.publishedAt!)
        : 'Academic Notice';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleIconButton(
                  icon: Icons.chevron_left_rounded,
                  onPressed: () => Navigator.maybePop(context),
                ),
                CircleIconButton(
                  icon: Icons.share_outlined,
                  onPressed: () {
                    SharePlus.instance.share(
                      ShareParams(
                        text: '${announcement.title}\n\n${announcement.body}',
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              children: [
                StatusBadge.primary(announcement.category),
                if (announcement.isImportant)
                  StatusBadge.danger('Important', showDot: true),
              ],
            ),
            const SizedBox(height: 14),
            Text(announcement.title, style: AppTextStyles.heading),
            const SizedBox(height: 16),
            Row(
              children: [
                const EduLogoMark(
                  onDark: false,
                  size: 36,
                  showWordmark: false,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      announcement.author,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(publishedText, style: AppTextStyles.caption),
                  ],
                ),
              ],
            ),
            if (announcement.periodValue.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.cardGradient,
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
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: AppColors.primaryTint,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          announcement.periodTitle.isNotEmpty
                              ? announcement.periodTitle
                              : 'Key Dates',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryTint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      announcement.periodValue,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (announcement.periodSubtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        announcement.periodSubtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFBFDBFE),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              announcement.body.isNotEmpty
                  ? announcement.body
                  : 'No additional details provided.',
              style: const TextStyle(
                fontSize: 15,
                height: 1.55,
                color: AppColors.textBody,
              ),
            ),
            if (announcement.attachmentName.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        color: AppColors.danger,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            announcement.attachmentName,
                            style: AppTextStyles.cardTitle,
                          ),
                          if (announcement.attachmentSize.isNotEmpty)
                            Text(
                              announcement.attachmentSize,
                              style: AppTextStyles.caption,
                            ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.download_rounded,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
            if (announcement.category.toLowerCase().contains('exam') ||
                announcement.title.toLowerCase().contains('exam')) ...[
              const SizedBox(height: 24),
              AppButton(
                label: 'View my exam schedule',
                icon: Icons.calendar_today_outlined,
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.examSchedule),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
