import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../../market/models.dart';
import '../../notify/push.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../account/extras_screens.dart';
import '../admin/admin_home.dart';
import '../auction/auction_screen.dart';
import '../doctor/crop_doctor_screen.dart';
import '../dryer/dryer_planter.dart';
import '../history/history_screens.dart';
import '../groups/group_orders_screen.dart';
import '../inputs/my_bookings_screen.dart';
import '../labour/leader_screen.dart';
import '../labour/planter_labour_screen.dart';
import '../market/buyer_lots_screen.dart';
import '../market/lot_quotes_screen.dart';
import '../market/my_lots_screen.dart';
import '../market/my_quotes_screen.dart';
import '../posts/posts_screens.dart';
import '../staff/staff_owner_screens.dart';
import '../staff/staff_self_screens.dart';
import '../staff/pay_screens.dart';
import '../support/support_screens.dart';
import '../todo/todo_screens.dart';
import '../trust/admin_reports_screen.dart';
import '../workforce/workers_screen.dart';

/// Where a tapped notification leads: a screen to open, or the home
/// screen itself (bookings, slot requests and tasks are shown there).
class NotificationTarget {
  const NotificationTarget(Widget this.screen) : home = false;
  const NotificationTarget.home() : screen = null, home = true;
  final Widget? screen;
  final bool home;
}

/// The screen for a notification of [kind] with [data], for the signed-in
/// user. Null when the notification is only a message (nothing to open).
Future<NotificationTarget?> notificationTarget(
  AppState app,
  String kind,
  Map<String, dynamic> data,
) async {
  final me = app.profile;
  if (me == null) return null;
  final role = me.role;
  Future<Place> farmPlace() async {
    try {
      return (await app.farms.load(me.id))?.place ?? idukkiPlaces.first;
    } catch (_) {
      return idukkiPlaces.first;
    }
  }

  const home = NotificationTarget.home();
  NotificationTarget go(Widget w) => NotificationTarget(w);

  switch (kind) {
    case 'quote_new' || 'lot_closing' || 'lot_auto_closed':
      // Open the lot's quotes when the lot is found, else the lot list.
      try {
        final code = data['lot'];
        final lots = await app.market.myLots(me.id);
        final lot = lots.where((l) => l.code == code).firstOrNull;
        if (lot != null) {
          return kind == 'quote_new'
              ? go(LotQuotesScreen(lot: lot))
              : go(MyLotsScreen(kind: lot.kind));
        }
      } catch (_) {}
      return go(
        MyLotsScreen(
          kind: role == UserRole.buyer ? lotKindB2b : lotKindPlanter,
        ),
      );
    case 'quote_accepted' || 'lot_sold_price':
      return go(const MyQuotesScreen());
    case 'lot_new' || 'lot_new_pepper':
      return go(
        BuyerLotsScreen(
          kind: role == UserRole.b2b ? lotKindB2b : lotKindPlanter,
        ),
      );
    case 'booking_closed':
      return go(const MyBookingsScreen());
    case 'booking_new' ||
        'task_new' ||
        'case_new' ||
        'store_approved' ||
        'dryer_slot_new' ||
        'weather_alert':
      return home;
    case 'worker_reply':
      return go(const WorkersScreen());
    case 'advisor_reply':
      final p = await farmPlace();
      return go(CropDoctorScreen(lat: p.lat, lon: p.lon, initialTab: 2));
    case 'store_new':
      return go(const StoreApprovalScreen());
    case 'group_ready' || 'group_placed':
      final p = await farmPlace();
      return go(GroupOrdersScreen(lat: p.lat, lon: p.lon));
    case 'labour_offer' ||
        'labour_counter' ||
        'labour_accepted' ||
        'labour_declined' ||
        'labour_paid':
      if (role == UserRole.worker) return go(const LeaderScreen());
      return go(PlanterLabourScreen(place: await farmPlace()));
    case 'dryer_received' || 'dryer_delivered' || 'dryer_slot_reply':
      return go(const MyDryingScreen());
    case 'dryer_new':
      return go(const DryerApprovalsScreen());
    case 'gst_new':
      return go(const AdminGstScreen());
    case 'gst_verified' || 'gst_rejected':
      return go(const GstScreen());
    case 'referral_joined':
      return go(const ReferScreen());
    case 'support_new':
      return go(const AdminSupportScreen());
    case 'support_reply':
      return go(const SupportChatScreen());
    case 'post_new':
      return go(const PostsScreen());
    case 'todo_today':
      return go(const WorkPlanScreen());
    case 'my_advisor_ok' ||
        'my_advisor_no' ||
        'my_advisor_still' ||
        'suggestion_new' ||
        'suggestion_off':
      return go(const MyAdvisorScreen());
    case 'my_advisor_new' ||
        'suggestion_done' ||
        'suggestion_no' ||
        'suggestion_result':
      return go(const MyPlantersScreen());
    case 'suggestion_msg' || 'my_advisor_end':
      // Both sides get these.
      return go(
        role == UserRole.planter
            ? const MyAdvisorScreen()
            : const MyPlantersScreen(),
      );
    case 'history_shared':
      return go(const SharedHistoriesScreen());
    case 'history_photo' || 'history_request' || 'history_advice':
      return go(const HistoryListScreen());
    case 'price_alert':
      return go(const AuctionScreen());
    case 'report_new':
      return go(const AdminReportsScreen());
    case 'staff_in' || 'staff_late' || 'staff_out':
      return go(const StaffAttendanceScreen());
    case 'staff_leave_new':
      return go(const LeavesAdminScreen());
    case 'staff_payslip' || 'staff_paid':
      try {
        final jobs = await app.staff.myJobs(me);
        final store = data['store'];
        final job = jobs.length == 1
            ? jobs.single
            : jobs.where((j) => j.storeName == store).firstOrNull;
        if (job != null) return go(MySlipsScreen(job: job));
      } catch (_) {}
      return home;
    case 'staff_leave_ok' || 'staff_leave_no' || 'staff_notice':
      try {
        final jobs = await app.staff.myJobs(me);
        final store = data['store'];
        final job = jobs.length == 1
            ? jobs.single
            : jobs.where((j) => j.storeName == store).firstOrNull;
        if (job != null) return go(StaffPunchScreen(job: job));
      } catch (_) {}
      return home;
  }
  return null;
}

/// Opens [target] over the current screen, or goes back to the home screen.
void openNotificationTarget(NavigatorState nav, NotificationTarget target) {
  final screen = target.screen;
  if (screen == null) {
    nav.popUntil((r) => r.isFirst);
  } else {
    nav.push(MaterialPageRoute(builder: (_) => screen));
  }
}

/// Opens the screen of a push the user tapped, and offers to open a push
/// that arrives while the app is open. Sits on the home screen.
class PushOpener extends StatefulWidget {
  const PushOpener({super.key, required this.child});
  final Widget child;

  @override
  State<PushOpener> createState() => _PushOpenerState();
}

class _PushOpenerState extends State<PushOpener> {
  AppState? _app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    if (identical(app, _app)) return;
    _app?.pushOpened.removeListener(_opened);
    _app?.pushArrived.removeListener(_arrived);
    _app = app
      ..pushOpened.addListener(_opened)
      ..pushArrived.addListener(_arrived);
    // A push that opened the app may have come before this screen.
    if (app.pushOpened.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _opened());
    }
  }

  @override
  void dispose() {
    _app?.pushOpened.removeListener(_opened);
    _app?.pushArrived.removeListener(_arrived);
    super.dispose();
  }

  /// Finds the notification row of [tap] for its data (lot code etc.).
  Future<Map<String, dynamic>> _data(AppState app, PushTap tap) async {
    final id = tap.id;
    final me = app.profile;
    if (id == null || me == null) return const {};
    try {
      final all = await app.notifications.list(me);
      return all.where((n) => n.id == id).firstOrNull?.data ?? const {};
    } catch (_) {
      return const {};
    }
  }

  Future<void> _open(PushTap tap) async {
    final app = _app!;
    final target = await notificationTarget(
      app,
      tap.kind,
      await _data(app, tap),
    );
    final nav = app.navigatorKey.currentState;
    if (target == null || nav == null || !mounted) return;
    openNotificationTarget(nav, target);
  }

  void _opened() {
    final app = _app;
    final tap = app?.pushOpened.value;
    if (app == null || tap == null) return;
    app.pushOpened.value = null;
    _open(tap);
  }

  void _arrived() {
    final app = _app;
    final tap = app?.pushArrived.value;
    if (app == null || tap == null) return;
    app.pushArrived.value = null;
    final text = tap.text ?? app.t('n.new');
    app.messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('push-snack'),
          content: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            key: const Key('push-snack-open'),
            label: app.t('n.open'),
            onPressed: () => _open(tap),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
