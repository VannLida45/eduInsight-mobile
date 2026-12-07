/// Real EduInsight backend API endpoints.
class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://api-3-105-29-16.sslip.io/api/v1';

  // Auth
  static const String signIn = '/auth/sign-in';
  static const String signUp = '/auth/sign-up';
  static const String verifyEmail = '/auth/verify-email';
  static const String resendVerifyEmail = '/auth/verify-email/resend';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyResetCode = '/auth/reset-password/verify';
  static const String resetPassword = '/auth/reset-password';
  static const String changePassword = '/auth/change-password';
  static const String refresh = '/auth/refresh';
  static const String signOut = '/auth/sign-out';
  static const String authMe = '/auth/me';
  static const String firebaseSignIn = '/auth/firebase/sign-in';

  // Student portal
  static const String studentDashboard = '/student/dashboard';
  static const String studentCourses = '/student/courses';
  static String studentCourseDetail(String classSectionId) =>
      '/student/courses/$classSectionId';
  static const String studentResults = '/student/results';
  static const String studentGpaHistory = '/student/gpa-history';
  static const String studentExams = '/student/exams';
  static const String studentTranscriptPdf = '/student/transcript.pdf';

  // Announcements
  static const String announcementsFeed = '/announcements/feed';

  // Profile & notifications
  static const String me = '/me';
  static const String meAvatar = '/me/avatar';
  static const String meDevices = '/me/devices';
  static const String notifications = '/me/notifications';
  static const String notificationsUnreadCount =
      '/me/notifications/unread-count';
  static const String notificationsReadAll = '/me/notifications/read-all';
  static String notificationRead(String id) => '/me/notifications/$id/read';
  static String notificationDelete(String id) => '/me/notifications/$id';
  static const String notificationPreferences = '/me/notification-preferences';

  // AI Academic Assistant & Insights
  static const String aiChat = '/ai/chat';
  static const String aiChatSessions = '/ai/chat/sessions';
  static String aiChatSessionMessages(String id) =>
      '/ai/chat/sessions/$id/messages';
  static const String aiMyGpaPrediction = '/ai/my-gpa-prediction';
  static const String aiMyRecommendations = '/ai/my-recommendations';
}
