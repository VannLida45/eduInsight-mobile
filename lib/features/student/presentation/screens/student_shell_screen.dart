import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/push/push_service.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/motion_kit.dart';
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

  void _showForegroundPush(RemoteMessage message) {
    _loadUnreadCount();
    if (!mounted) return;
    final title = message.notification?.title ?? 'New notification';
    final body = message.notification?.body;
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
    if (index == _currentIndex) return;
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
        body: _AnimatedIndexedStack(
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

/// Keeps inactive tabs properly offstage (preserving state, accessibility, and
/// layout performance) while playing a subtle fade + lift when switching tabs.
class _AnimatedIndexedStack extends StatefulWidget {
  const _AnimatedIndexedStack({
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<_AnimatedIndexedStack> createState() => _AnimatedIndexedStackState();
}

class _AnimatedIndexedStackState extends State<_AnimatedIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1.0,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.settle,
  );

  @override
  void didUpdateWidget(covariant _AnimatedIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      child: IndexedStack(
        index: widget.index,
        children: widget.children,
      ),
      builder: (_, child) {
        final t = _progress.value;
        return Opacity(
          opacity: 0.85 + 0.15 * t,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}
