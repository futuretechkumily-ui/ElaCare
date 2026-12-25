import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../notify/notifications.dart';
import '../../state/app_state.dart';
import '../market/lot_widgets.dart';
import 'notification_routes.dart';
import '../common/app_theme.dart';

IconData _icon(String kind) => switch (kind) {
  'quote_new' || 'quote_accepted' => Icons.request_quote_outlined,
  'lot_new' || 'lot_new_pepper' => Icons.inventory_2_outlined,
  'booking_new' || 'booking_closed' => Icons.storefront_outlined,
  'task_new' || 'worker_reply' => Icons.translate,
  'advisor_reply' => Icons.support_agent,
  'spray_alert' => Icons.umbrella_outlined,
  'support_new' || 'support_reply' => Icons.chat_outlined,
  'gst_new' || 'gst_verified' || 'gst_rejected' => Icons.verified_outlined,
  'referral_joined' => Icons.card_giftcard_outlined,
  'post_new' => Icons.campaign_outlined,
  'todo_today' => Icons.checklist,
  'history_photo' => Icons.photo_camera_outlined,
  'my_advisor_new' ||
  'my_advisor_ok' ||
  'my_advisor_no' ||
  'my_advisor_end' ||
  'my_advisor_still' => Icons.support_agent,
  'suggestion_new' ||
  'suggestion_done' ||
  'suggestion_no' ||
  'suggestion_msg' ||
  'suggestion_off' ||
  'suggestion_result' => Icons.tips_and_updates_outlined,
  'history_request' || 'history_shared' || 'history_advice' => Icons.timeline,
  'price_alert' => Icons.notifications_active_outlined,
  'weather_alert' => Icons.thunderstorm_outlined,
  'report_new' || 'report_closed' => Icons.report_outlined,
  'staff_in' || 'staff_late' || 'staff_out' => Icons.fingerprint,
  'staff_leave_new' ||
  'staff_leave_ok' ||
  'staff_leave_no' => Icons.event_busy_outlined,
  'staff_notice' => Icons.campaign_outlined,
  'staff_payslip' || 'staff_paid' => Icons.payments_outlined,
  _ => Icons.notifications_outlined,
};

/// App bar bell with unread badge.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key, this.color});
  final Color? color;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _unread = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refresh();
  }

  Future<void> _refresh() async {
    final app = AppScope.of(context);
    final me = app.profile;
    if (me == null) return;
    final n = await app.notifications.unreadCount(me);
    if (mounted) setState(() => _unread = n);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return IconButton(
      key: const Key('bell'),
      tooltip: app.t('n.title'),
      color: widget.color,
      onPressed: () async {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
        _refresh();
      },
      icon: Badge(
        isLabelVisible: _unread > 0,
        label: Text('$_unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with LoadGuard<NotificationsScreen> {
  List<AppNotification>? _items;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_items == null) _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final items = await app.notifications.list(me);
    if (!mounted) return;
    setState(() => _items = items);
    // Showing them counts as reading them; keep the bold style for this visit.
    if (items.any((n) => n.unread)) await app.notifications.markAllRead(me);
  });

  /// Opens the screen the notification is about (lot, chat, leave...).
  Future<void> _open(AppNotification n) async {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final target = await notificationTarget(app, n.kind, n.data);
    if (target == null || !mounted) return;
    openNotificationTarget(nav, target);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('n.title'))),
      body: items == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : items.isEmpty
          ? Center(child: Text(app.t('n.empty')))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final n = items[i];
                  return ListTile(
                    key: Key('notification-${n.id}'),
                    leading: CircleAvatar(
                      backgroundColor: context.tint(Color(0xFFE8F1EA)),
                      child: Icon(
                        _icon(n.kind),
                        color: context.ink(Color(0xFF1E5B3A)),
                      ),
                    ),
                    title: Text(
                      n.text(app.lang),
                      style: TextStyle(
                        fontWeight: n.unread
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                    subtitle: Text(formatDateTime(n.createdAt)),
                    onTap: () => _open(n),
                    trailing: n.unread
                        ? Icon(
                            Icons.circle,
                            size: 10,
                            color: context.ink(Color(0xFF1E5B3A)),
                          )
                        : null,
                  );
                },
              ),
            ),
    );
  }
}
