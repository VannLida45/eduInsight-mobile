import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:edu_insight/app.dart';
import 'package:edu_insight/core/network/api_client.dart';
import 'package:edu_insight/core/network/api_exception.dart';
import 'package:edu_insight/core/utils/validators.dart';
import 'package:edu_insight/features/ai/presentation/screens/ai_analytics_screen.dart';
import 'package:edu_insight/features/ai/presentation/screens/ai_assistant_screen.dart';
import 'package:edu_insight/features/ai/presentation/screens/ai_study_plan_screen.dart';
import 'package:edu_insight/features/auth/data/models/user_model.dart';
import 'package:edu_insight/features/auth/presentation/screens/register_screen.dart';
import 'package:edu_insight/features/auth/presentation/screens/set_new_password_screen.dart';
import 'package:edu_insight/features/auth/presentation/screens/verify_otp_screen.dart';
import 'package:edu_insight/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:edu_insight/features/profile/presentation/screens/profile_screen.dart';
import 'package:edu_insight/features/settings/presentation/screens/settings_screen.dart';
import 'package:edu_insight/features/student/data/models/student_models.dart';
import 'package:edu_insight/features/student/data/repositories/student_repository.dart';
import 'package:edu_insight/features/student/presentation/screens/announcement_detail_screen.dart';
import 'package:edu_insight/features/student/presentation/screens/announcements_screen.dart';
import 'package:edu_insight/features/student/presentation/screens/exam_results_screen.dart';
import 'package:edu_insight/features/student/presentation/screens/exam_schedule_screen.dart';
import 'package:edu_insight/features/student/presentation/screens/gpa_progress_screen.dart';
import 'package:edu_insight/features/student/presentation/screens/student_shell_screen.dart';
import 'package:edu_insight/features/student/presentation/screens/transcript_screen.dart';
import 'package:edu_insight/shared/widgets/gpa_charts.dart';
import 'package:edu_insight/shared/widgets/student_bottom_nav.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBackendAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    final dynamic payload = switch (path) {
      '/auth/me' || '/me' => {
          'id': 'u1',
          'fullName': 'Chan Sreypov',
          'email': 'chan.sreypov@email.edu.kh',
          'studentCode': '240112',
          'facultyName': 'Engineering',
          'departmentName': 'Civil Engineering',
          'majorName': 'Civil Engineering',
          'yearLevelName': 'Year 3',
          'className': 'A3',
          'status': 'Active',
        },
      '/student/dashboard' => {
          'student': {
            'fullName': 'Chan Sreypov',
            'studentCode': '240112',
            'majorName': 'Civil Engineering',
            'facultyName': 'Engineering',
            'yearLevelName': 'Year 3',
          },
          'cgpa': 3.82,
          'gpaDelta': 0.08,
          'semesterGpa': 3.90,
          'creditsCompleted': 98,
          'creditsRequired': 136,
          'averageScore': 92.15,
          'aiRecommendationSummary':
              'Environmental Engineering (75) is below your average.',
        },
      '/student/results' => [
          {
            'semesterCode': 'Y3-S1',
            'semesterName': 'Year 3 · Semester 1',
            'isPublished': true,
            'publishedAt': '20 Nov 2026',
            'semesterGpa': 3.90,
            'credits': 18,
            'averageScore': 92.6,
            'subjects': [
              {
                'subjectName': 'Structural Analysis',
                'subjectCode': 'CE301',
                'credits': 4,
                'totalScore': 100,
                'gpa': 4.0,
                'letterGrade': 'A',
                'classAverage': 82,
              },
              {
                'subjectName': 'Environmental Engineering',
                'subjectCode': 'CE330',
                'credits': 3,
                'totalScore': 75,
                'gpa': 3.0,
                'letterGrade': 'B',
                'classAverage': 78,
              },
            ],
          },
          {
            'semesterCode': 'Y3-S2',
            'semesterName': 'Year 3 · Semester 2',
            'isPublished': false,
          },
        ],
      '/student/gpa-history' => [
          {'shortLabel': 'Y1-S1', 'semesterName': 'Year 1 · S1', 'gpa': 3.45, 'credits': 18},
          {'shortLabel': 'Y1-S2', 'semesterName': 'Year 1 · S2', 'gpa': 3.58, 'credits': 20},
          {'shortLabel': 'Y2-S1', 'semesterName': 'Year 2 · S1', 'gpa': 3.70, 'credits': 20},
          {'shortLabel': 'Y2-S2', 'semesterName': 'Year 2 · S2', 'gpa': 3.78, 'credits': 22},
          {'shortLabel': 'Y3-S1', 'semesterName': 'Year 3 · S1', 'gpa': 3.90, 'credits': 18},
        ],
      '/student/exams' => [
          {
            'id': 'e1',
            'subjectName': 'Structural Analysis',
            'subjectCode': 'CE301',
            'examDate': '2026-12-08',
            'startTime': '08:00',
            'endTime': '10:00',
            'room': 'Room B-204',
            'seatNumber': '17',
          },
        ],
      '/announcements/feed' => [
          {
            'id': 'a1',
            'title': 'Final exam schedule for Semester 1 is now published',
            'content': 'Check your exam rooms and arrive 15 minutes early.',
            'category': 'Academic',
            'authorName': 'Academic Office',
            'isImportant': true,
          },
        ],
      '/me/notifications/unread-count' => {'count': 2},
      '/me/notifications' => {
          'items': [
            {
              'id': 'n1',
              'title': 'Results published',
              'body': 'Your Year 3 · Semester 1 results are now available.',
              'category': 'ACADEMIC',
              'isRead': false,
              'createdAt': DateTime.now().toIso8601String(),
            },
          ],
        },
      '/me/notification-preferences' => [
          {'category': 'GENERAL', 'push': true, 'email': true, 'inApp': true},
          {'category': 'EXAMS', 'push': true, 'email': true, 'inApp': true},
        ],
      '/ai/my-gpa-prediction' => {
          'predictedGpa': 3.92,
          'riskLevel': 'LOW',
          'statusLabel': 'Academic status: On track',
          'subtitle': 'Low risk · Top 8% of Civil Engineering Y3',
        },
      '/ai/my-recommendations' => {
          'targetGpa': 3.95,
          'weeklyHours': 12,
          'focusSubjects': [
            {
              'subjectName': 'Environmental Engineering',
              'reason': 'Score 75 · below your avg 92',
              'priority': 'High',
              'hoursPerWeek': 5,
            },
          ],
          'tasks': [
            {
              'id': 't1',
              'title': 'Review water-quality formulas',
              'subtitle': 'Environmental Eng. · 45 min',
              'completed': false,
            },
          ],
        },
      _ => <String, dynamic>{},
    };

    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  late HttpClientAdapter originalAdapter;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    originalAdapter = ApiClient.instance.dio.httpClientAdapter;
    ApiClient.instance.dio.httpClientAdapter = _FakeBackendAdapter();
  });

  tearDown(() {
    ApiClient.instance.dio.httpClientAdapter = originalAdapter;
  });

  testWidgets('Splash navigates to Figma Login screen and opens Forgot Password',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EduInsightApp());
    expect(find.text('Student Academic Portal'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Send code'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
  });

  testWidgets('Auth screens render cleanly without overflow on phone viewport',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    expect(find.text('Activate account'), findsOneWidget);
    expect(find.text('Send verification code'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: VerifyOtpScreen(
          args: VerifyOtpArgs(
            email: 'chan.sreypov@email.edu.kh',
            mode: VerifyOtpMode.resetPassword,
          ),
        ),
      ),
    );
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('Verify code'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: SetNewPasswordScreen(
          args: SetNewPasswordArgs(
            mode: PasswordUpdateMode.resetPassword,
            email: 'chan.sreypov@email.edu.kh',
            code: '123456',
          ),
        ),
      ),
    );
    expect(find.text('Create new password'), findsOneWidget);
    expect(find.text('Reset password'), findsOneWidget);
  });

  testWidgets('All Student Shell & sub-screens render with backend data without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Shell (Home Dashboard, Results, AI Assistant, Notifications, Profile)
    await tester.pumpWidget(const MaterialApp(home: StudentShellScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Chan Sreypov'), findsWidgets);
    expect(find.text('3.82'), findsOneWidget);
    expect(find.text('Structural Analysis'), findsWidgets);

    // Switch to Results tab & also tap unpublished semester Y3-S2
    await tester.tap(find.text('Results').last);
    await tester.pumpAndSettle();
    expect(find.text('Exam Results'), findsOneWidget);
    await tester.tap(find.text('Y3-S2'));
    await tester.pumpAndSettle();
    expect(find.text('Results not published yet'), findsOneWidget);

    // Switch to Alerts & Profile tabs
    await tester.tap(find.text('Alerts').last);
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);

    // Standalone screens
    for (final screen in const <Widget>[
      GpaProgressScreen(),
      ExamScheduleScreen(),
      AnnouncementsScreen(),
      TranscriptScreen(),
      AiAssistantScreen(),
      AiAnalyticsScreen(),
      AiStudyPlanScreen(),
      NotificationsScreen(),
      SettingsScreen(),
      ProfileScreen(),
      ExamResultsScreen(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('AnnouncementDetail, GpaCharts, and BottomNav render cleanly',
      (WidgetTester tester) async {
    var tappedIndex = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const Column(
            children: [
              GpaTrendChart(
                points: [
                  GpaChartDatum(label: 'Y1-S1', gpa: 3.45),
                  GpaChartDatum(label: 'Y1-S2', gpa: 3.58),
                  GpaChartDatum(label: 'Y2-S1', gpa: 3.70),
                  GpaChartDatum(label: 'Y2-S2', gpa: 3.78),
                  GpaChartDatum(label: 'Y3-S1', gpa: 3.90),
                ],
              ),
              CreditsDonutRing(progress: 0.72, percentLabel: '72%'),
            ],
          ),
          bottomNavigationBar: StudentBottomNav(
            currentIndex: 0,
            unreadAlerts: 2,
            onTap: (i) => tappedIndex = i,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('72%'), findsOneWidget);
    expect(find.text('Results'), findsOneWidget);
    await tester.tap(find.text('Results'));
    expect(tappedIndex, 1);

    final announcement = AnnouncementItem(
      id: '1',
      title: 'Final exam schedule for Semester 1 is now published',
      body: 'Dear students, please check your exam room.',
      category: 'Exams',
      author: 'Academic Office',
      publishedAt: DateTime(2026, 11, 27, 9, 30),
      isImportant: true,
      isUnread: true,
      periodTitle: 'Exam period',
      periodValue: '8 - 19 December 2026',
    );
    await tester.pumpWidget(
      MaterialApp(home: AnnouncementDetailScreen(announcement: announcement)),
    );
    expect(find.text('View my exam schedule'), findsOneWidget);
    expect(find.text('Important'), findsOneWidget);
  });

  test('Validators enforce backend password complexity rules', () {
    expect(Validators.strongPassword('weak'), isNotNull);
    expect(Validators.strongPassword('Password1'), isNotNull);
    expect(Validators.strongPassword('Password1!'), isNull);
    expect(Validators.passwordStrengthScore('Password1!'), 4);
  });

  test('ApiException parses backend VALIDATION_ERROR and field errors', () {
    final dioErr = DioException(
      requestOptions: RequestOptions(path: '/auth/sign-in'),
      response: Response(
        requestOptions: RequestOptions(path: '/auth/sign-in'),
        statusCode: 400,
        data: {
          'status': 400,
          'code': 'VALIDATION_ERROR',
          'message': 'Invalid request',
          'fields': {'email': 'must not be blank'},
        },
      ),
      type: DioExceptionType.badResponse,
    );

    final ex = ApiException.fromDioException(dioErr);
    expect(ex.statusCode, 400);
    expect(ex.code, 'VALIDATION_ERROR');
    expect(ex.fields['email'], 'must not be blank');
  });

  test('StudentDashboardData, SemesterResultGroup, and UserModel parse JSON',
      () {
    final dash = StudentDashboardData.fromJson({
      'student': {
        'fullName': 'Chan Sreypov',
        'studentCode': '240112',
        'majorName': 'Civil Engineering',
      },
      'cgpa': 3.82,
      'gpaDelta': 0.08,
      'semesterGpa': 3.90,
      'creditsCompleted': 98,
      'creditsRequired': 136,
      'averageScore': 92.15,
    });
    expect(dash.studentName, 'Chan Sreypov');
    expect(dash.cgpa, 3.82);
    expect(dash.graduationPercent, 72);

    final sem = SemesterResultGroup.fromJson({
      'semesterCode': 'Y3-S1',
      'isPublished': true,
      'semesterGpa': 3.90,
      'subjects': [
        {
          'subjectName': 'Structural Analysis',
          'subjectCode': 'CE301',
          'credits': 4,
          'totalScore': 100,
          'gpa': 4.0,
          'letterGrade': 'A',
        },
      ],
    });
    expect(sem.label, 'Y3-S1');
    expect(sem.isPublished, isTrue);
    expect(sem.subjects.single.letterGrade, 'A');

    final user = UserModel.fromJson({
      'id': 'u1',
      'fullName': 'Chan Sreypov',
      'email': 'chan@edu.kh',
      'studentCode': '240112',
    });
    expect(user.initials, 'CS');
  });

  test('StudentRepository.getResults handles flat subject result arrays',
      () async {
    ApiClient.instance.dio.httpClientAdapter = _FlatResultsAdapter();
    final groups = await StudentRepository().getResults();
    expect(groups.length, 1);
    expect(groups.first.label, 'Y3-S1');
    expect(groups.first.subjects.length, 2);
  });
}

class _FlatResultsAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode([
        {
          'semesterCode': 'Y3-S1',
          'subjectName': 'Structural Analysis',
          'subjectCode': 'CE301',
          'score': 96,
        },
        {
          'semesterCode': 'Y3-S1',
          'subjectName': 'Fluid Mechanics',
          'subjectCode': 'CE310',
          'score': 91,
        },
      ]),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}
