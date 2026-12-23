import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/push/push_service.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/motion_kit.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../student/data/models/student_models.dart';
import '../../../student/data/repositories/student_repository.dart';

/// Figma `16 · Notifications` backed by `/me/notifications`,
/// `/me/notifications/read-all`, `/me/notifications/{id}/read`, and delete.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.embedded = false,
    this.onUnreadCountChanged,
  });

  final bool embedded;
  final ValueChanged<int>? onUnreadCountChanged;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _repository = StudentRepository();
  static const _tabs = ['All', 'Academic', 'AI', 'System'];

  bool _isLoading = true;
  String? _error;
  String _selectedTab = 'All';
  List<AppNotification> _items = const [];
  final List<StreamSubscription<void>> _pushSubs = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    // A push means there is something new on the server: reload the list.
    final push = PushService.instance;
    _pushSubs
      ..add(push.onForegroundMessage.listen((_) => _refreshQuietly()))
      ..add(push.onOpenAlerts.listen((_) => _refreshQuietly()));
  }

  @override
  void dispose() {
    for (final sub in _pushSubs) {
      sub.cancel();
    }
    super.dispose();
  }

  /// Reloads without the loading spinner, keeping the current list on error.
  Future<void> _refreshQuietly() async {
    try {
      final list = await _repository.getNotifications(size: 50);
      if (!mounted) return;
      setState(() {
        _items = list;
        _error = null;
      });
      _emitUnreadCount();
    } catch (_) {}
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _repository.getNotifications(size: 50);
      if (!mounted) return;
      setState(() {
        _items = list;
        _isLoading = false;
      });
      _emitUnreadCount();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  void _emitUnreadCount() {
    final unread = _items.where((e) => !e.isRead).length;
    widget.onUnreadCountChanged?.call(unread);
  }

  Future<void> _markAllRead() async {
    try {
      await _repository.markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _items = _items.map((e) => e.copyWith(isRead: true)).toList();
      });
      _emitUnreadCount();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _markRead(AppNotification item) async {
    if (item.isRead) return;
    setState(() {
      _items = _items
          .map((e) => e.id == item.id ? e.copyWith(isRead: true) : e)
          .toList();
    });
    _emitUnreadCount();
    try {
      await _repository.markNotificationRead(item.id);
    } catch (_) {}
  }

  void _openNotificationDetail(AppNotification item) {
    _markRead(item);
    final (icon, bg, fg) = _styleFor(item);
    final (actionLabel, actionIcon, actionRoute) = _actionFor(item);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _NotificationDetailSheet(
        item: item,
        icon: icon,
        iconBg: bg,
        iconColor: fg,
        actionLabel: actionLabel,
        actionIcon: actionIcon,
        onAction: actionRoute == null
            ? null
            : () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, actionRoute);
              },
      ),
    );
  }

  (String?, IconData?, String?) _actionFor(AppNotification item) {
    final lower = item.title.toLowerCase();
    if (lower.contains('exam scheduled') || lower.contains('exam schedule')) {
      return ('View exam schedule', Icons.calendar_today_outlined, AppRoutes.examSchedule);
    }
    if (lower.contains('result') || lower.contains('grade')) {
      return ('View exam results', Icons.show_chart_rounded, AppRoutes.results);
    }
    if (item.category == 'AI') {
      return ('Open study plan', Icons.auto_awesome_rounded, AppRoutes.aiStudyPlan);
    }
    if (lower.contains('announcement')) {
      return ('View announcements', Icons.campaign_outlined, AppRoutes.announcements);
    }
    return (null, null, null);
  }

  Future<void> _deleteItem(AppNotification item) async {
    final previous = List<AppNotification>.from(_items);
    setState(() {
      _items = _items.where((e) => e.id != item.id).toList();
    });
    _emitUnreadCount();
    try {
      await _repository.deleteNotification(item.id);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _items = previous);
      _emitUnreadCount();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  bool _isToday(DateTime? dt) {
    if (dt == null) return true;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    if (_isToday(dt)) return DateFormat('H:mm').format(dt);
    return DateFormat('EEE').format(dt);
  }

  (IconData, Color, Color) _styleFor(AppNotification n) {
    if (n.category == 'AI') {
      return (
        Icons.auto_awesome_rounded,
        AppColors.primarySoft,
        AppColors.primary,
      );
    }
    if (n.category == 'System') {
      return (
        Icons.shield_outlined,
        AppColors.surfaceMuted,
        AppColors.textSecondary,
      );
    }
    final lower = n.title.toLowerCase();
    if (lower.contains('exam')) {
      return (
        Icons.schedule_rounded,
        AppColors.warningSoft,
        AppColors.warningText,
      );
    }
    if (lower.contains('announcement')) {
      return (
        Icons.campaign_outlined,
        AppColors.purpleSoft,
        AppColors.purple,
      );
    }
    return (
      Icons.workspace_premium_outlined,
      AppColors.successSoft,
      AppColors.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedTab == 'All'
        ? _items
        : _items.where((e) => e.category == _selectedTab).toList();

    final todayItems = filtered.where((e) => _isToday(e.createdAt)).toList();
    final earlierItems = filtered.where((e) => !_isToday(e.createdAt)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadNotifications,
          color: AppColors.primary,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              widget.embedded ? 112 : 28,
            ),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Notifications',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.screenTitle,
                    ),
                  ),
                  TextButton(
                    onPressed: _items.any((e) => !e.isRead) ? _markAllRead : null,
                    child: const Text(
                      'Mark all read',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Filter chips with counts
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _tabs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, index) {
                    final tab = _tabs[index];
                    final selected = tab == _selectedTab;
                    final count = tab == 'All'
                        ? _items.length
                        : _items.where((e) => e.category == tab).length;
                    return PressableScale(
                      scale: 0.94,
                      onTap: () => setState(() => _selectedTab = tab),
                      child: AnimatedContainer(
                        duration: AppMotion.fast,
                        curve: AppMotion.crisp,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tab,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                AppCard(
                  child: Column(
                    children: [
                      Text(_error!, style: AppTextStyles.body),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadNotifications,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (filtered.isEmpty)
                const AppCard(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'You are all caught up!',
                      style: AppTextStyles.body,
                    ),
                  ),
                )
              else ...[
                if (todayItems.isNotEmpty) ...[
                  const Text('Today', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  ...todayItems.map(_buildNotificationCard),
                ],
                if (earlierItems.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Earlier', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  ...earlierItems.map(_buildNotificationCard),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification item) {
    final (icon, bg, fg) = _styleFor(item);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => _deleteItem(item),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            color: AppColors.danger,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.delete_outline_rounded, color: Colors.white),
              SizedBox(height: 2),
              Text(
                'Delete',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        child: AppCard(
          onTap: () => _openNotificationDetail(item),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 20, color: fg),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(item.title, style: AppTextStyles.cardTitle),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(item.createdAt),
                          style: AppTextStyles.caption,
                        ),
                        if (!item.isRead) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(item.body, style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationDetailSheet extends StatelessWidget {
  const _NotificationDetailSheet({
    required this.item,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final AppNotification item;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final timestamp = item.createdAt != null
        ? DateFormat('d MMM yyyy · hh:mm a').format(item.createdAt!)
        : 'Notification';

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: 22, color: iconColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusBadge(
                          label: item.category,
                          backgroundColor: iconBg,
                          textColor: iconColor,
                        ),
                        const SizedBox(height: 4),
                        Text(timestamp, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(item.title, style: AppTextStyles.title),
              const SizedBox(height: 10),
              Text(
                item.body.isNotEmpty
                    ? item.body
                    : 'No additional details provided.',
                style: AppTextStyles.body.copyWith(height: 1.55),
              ),
              const SizedBox(height: 22),
              if (actionLabel != null && onAction != null) ...[
                AppButton(
                  label: actionLabel!,
                  icon: actionIcon,
                  onPressed: onAction,
                ),
                const SizedBox(height: 10),
              ],
              AppButton(
                label: 'Close',
                secondary: true,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
