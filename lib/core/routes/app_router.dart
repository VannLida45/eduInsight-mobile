import 'package:material_ui/material_ui.dart';

import '../../features/ai/presentation/screens/ai_analytics_screen.dart';
import '../../features/ai/presentation/screens/ai_assistant_screen.dart';
import '../../features/ai/presentation/screens/ai_study_plan_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/set_new_password_screen.dart';
import '../../features/auth/presentation/screens/verify_otp_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/student/data/models/student_models.dart';
import '../../features/student/presentation/screens/announcement_detail_screen.dart';
import '../../features/student/presentation/screens/announcements_screen.dart';
import '../../features/student/presentation/screens/exam_results_screen.dart';
import '../../features/student/presentation/screens/exam_schedule_screen.dart';
import '../../features/student/presentation/screens/gpa_progress_screen.dart';
import '../../features/student/presentation/screens/student_shell_screen.dart';
import '../../features/student/presentation/screens/transcript_screen.dart';
import '../../shared/widgets/motion_kit.dart';
import 'app_routes.dart';

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      AppRoutes.splash => const SplashScreen(),
      AppRoutes.login => const LoginScreen(),
      AppRoutes.register => const RegisterScreen(),
      AppRoutes.forgotPassword => const ForgotPasswordScreen(),
      AppRoutes.verifyOtp => VerifyOtpScreen(
          args: settings.arguments is VerifyOtpArgs
              ? settings.arguments as VerifyOtpArgs
              : const VerifyOtpArgs(email: '', mode: VerifyOtpMode.resetPassword),
        ),
      AppRoutes.setNewPassword => SetNewPasswordScreen(
          args: settings.arguments is SetNewPasswordArgs
              ? settings.arguments as SetNewPasswordArgs
              : const SetNewPasswordArgs(mode: PasswordUpdateMode.resetPassword),
        ),
      AppRoutes.home => const StudentShellScreen(),
      AppRoutes.profile => const ProfileScreen(),
      AppRoutes.results => const ExamResultsScreen(),
      AppRoutes.gpaProgress => const GpaProgressScreen(),
      AppRoutes.examSchedule => const ExamScheduleScreen(),
      AppRoutes.announcements => const AnnouncementsScreen(),
      AppRoutes.announcementDetail => AnnouncementDetailScreen(
          announcement: settings.arguments is AnnouncementItem
              ? settings.arguments as AnnouncementItem
              : const AnnouncementItem(
                  id: '',
                  title: 'Announcement',
                  body: '',
                  category: 'Academic',
                  author: 'Academic Office',
                  publishedAt: null,
                  isImportant: false,
                  isUnread: false,
                ),
        ),
      AppRoutes.transcript => const TranscriptScreen(),
      AppRoutes.aiAssistant => const AiAssistantScreen(),
      AppRoutes.aiAnalytics => const AiAnalyticsScreen(),
      AppRoutes.aiStudyPlan => const AiStudyPlanScreen(),
      AppRoutes.notifications => const NotificationsScreen(),
      AppRoutes.settings => const SettingsScreen(),
      _ => Scaffold(
          body: Center(child: Text('No route defined for ${settings.name}')),
        ),
    };
    if (settings.name == AppRoutes.login ||
        settings.name == AppRoutes.home ||
        settings.name == AppRoutes.splash) {
      return AppFadeRoute(builder: (_) => page, settings: settings);
    }
    return AppPageRoute(builder: (_) => page, settings: settings);
  }
}
