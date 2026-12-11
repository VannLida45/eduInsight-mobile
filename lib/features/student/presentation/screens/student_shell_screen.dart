import 'dart:async';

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
  int _notificationsVersion = 0; // bump to reload the Alerts tab
  final List<StreamSubscription<dynamic>> _pushSubs = [];

  static const int _alertsTab = 3;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    ApiClient.instance.onSessionExpired = _handleSessionExpired;
    _loadUnreadCount();
    _setUpPush();
  }

  /// Signed in: register this phone for push, and react to incoming / tapped notifications.
  void _setUpPush() {
    final push = PushService.instance;
    push.registerDevice();
    _pushSubs.add(push.onForegroundMessage.listen((message) {
      if (!mounted) return;
      _refreshNotifications();
      final n = message.notification;
      if (n == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(n.title ?? n.body ?? 'New notification'),
          action: SnackBarAction(label: 'View', onPressed: _openAlerts),
        ),
      );
    }));
    _pushSubs.add(push.onNotificationOpened.listen((_) => _openAlerts()));
    if (push.initialMessage != null) {
      push.initialMessage = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openAlerts());
    }
  }

  void _refreshNotifications() {
    setState(() => _notificationsVersion++);
    _loadUnreadCount();
  }

  void _openAlerts() {
    if (!mounted) return;
    setState(() {
      _currentIndex = _alertsTab;
      _notificationsVersion++;
    });
    _loadUnreadCount();
  }

  @override
  void dispose() {
    for (final s in _pushSubs) {
      s.cancel();
    }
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
        key: ValueKey(_notificationsVersion),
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
