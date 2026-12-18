import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/push/push_service.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/student_bottom_nav.dart';
import '../../../ai/presentation/screens/ai_assistant_screen.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../data/repositories/student_repository.dart';
import 'exam_results_screen.dart';
import 'home_dashboard_screen.dart';

/// Main Student navigation shell with the 5-tab floating pill bottom nav:
/// Home | Results | AI | Alerts | Profile
class StudentShellScreen extends StatefulWidget {
  const StudentShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<StudentShellScreen> createState() => _StudentShellScreenState();
}

class _StudentShellScreenState extends State<StudentShellScreen> {
  final _studentRepository = StudentRepository();
  late int _currentIndex;
  int _unreadCount = 0;
  StreamSubscription<RemoteMessage>? _foregroundPushSub;
  StreamSubscription<void>? _openAlertsSub;

  static const _alertsTabIndex = 3;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    ApiClient.instance.onSessionExpired = _handleSessionExpired;
    _loadUnreadCount();
    _setUpPush();
  }

  void _setUpPush() {
    final push = PushService.instance;
    push.registerDevice();
    _foregroundPushSub = push.onForegroundMessage.listen(_showForegroundPush);
    _openAlertsSub = push.onOpenAlerts.listen((_) => _openAlertsFromPush());
    if (push.consumePendingOpenAlerts()) {
      _currentIndex = _alertsTabIndex;
    }
  }

  /// The OS does not show a push while the app is open, so show it here.
  void _showForegroundPush(RemoteMessage message) {
    _loadUnreadCount();
    if (!mounted) return;
    final title = message.notification?.title ?? 'New notification';
    final body = message.notification?.body;
    // Replace any earlier push bar instead of queueing behind it.
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            body == null || body.isEmpty ? title : '$title\n$body',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: 'View',
            onPressed: () => _selectTab(_alertsTabIndex),
          ),
        ),
      );
  }

  void _openAlertsFromPush() {
    if (!mounted) return;
    PushService.instance.consumePendingOpenAlerts();
    // Close any screens opened on top of the shell, but not the shell itself.
    final shellRoute = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == shellRoute);
    _selectTab(_alertsTabIndex);
  }

  @override
  void dispose() {
    _foregroundPushSub?.cancel();
    _openAlertsSub?.cancel();
    if (ApiClient.instance.onSessionExpired == _handleSessionExpired) {
      ApiClient.instance.onSessionExpired = null;
    }
    super.dispose();
  }

  void _handleSessionExpired() {
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (_) => false,
    );
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await _studentRepository.getUnreadCount();
      if (mounted) setState(() => _unreadCount = count);
    } catch (_) {}
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    _loadUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeDashboardScreen(
        unreadCount: _unreadCount,
        onNavigateTab: _selectTab,
        onRefreshNotifications: _loadUnreadCount,
      ),
      const ExamResultsScreen(embedded: true),
      AiAssistantScreen(
        embedded: true,
        onBackToHome: () => _selectTab(0),
      ),
      NotificationsScreen(
        embedded: true,
        onUnreadCountChanged: (count) {
          if (mounted) setState(() => _unreadCount = count);
        },
      ),
      const ProfileScreen(embedded: true),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
        bottomNavigationBar: StudentBottomNav(
          currentIndex: _currentIndex,
          unreadAlerts: _unreadCount,
          onTap: _selectTab,
        ),
      ),
    );
  }
}
