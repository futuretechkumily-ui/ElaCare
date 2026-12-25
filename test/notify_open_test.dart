import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/market/models.dart';
import 'package:highrange_agri/notify/push.dart';
import 'package:highrange_agri/screens/auction/auction_screen.dart';
import 'package:highrange_agri/screens/home/role_home.dart';
import 'package:highrange_agri/screens/inputs/my_bookings_screen.dart';
import 'package:highrange_agri/screens/inputs/store_portal_screen.dart';
import 'package:highrange_agri/screens/market/buyer_lots_screen.dart';
import 'package:highrange_agri/screens/market/lot_quotes_screen.dart';
import 'package:highrange_agri/screens/market/my_quotes_screen.dart';
import 'package:highrange_agri/screens/notify/notification_routes.dart';
import 'package:highrange_agri/screens/notify/notifications_screen.dart';
import 'package:highrange_agri/screens/support/support_screens.dart';
import 'package:highrange_agri/screens/workforce/workers_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

Profile _p(String id, UserRole role) => Profile(
  id: id,
  name: 'User $id',
  phone: '+9190000000${id.length}',
  role: role,
  lang: 'en',
);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

AppState _state(Profile p, {MarketRepository? market}) =>
    AppState(
        auth: DemoAuthService(),
        market: market ?? DemoMarketRepository(),
        isDemo: true,
        clock: () => DateTime(2026, 12, 21, 9),
      )
      ..setLanguage(AppLang.en)
      ..setProfile(p);

/// Home screen inside the real app keys, like the phone app.
Future<void> _home(WidgetTester t, AppState s) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(
    AppScope(
      state: s,
      child: MaterialApp(
        navigatorKey: s.navigatorKey,
        scaffoldMessengerKey: s.messengerKey,
        home: const RoleHome(),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tapNotification(WidgetTester t, String id) async {
  await t.tap(find.byKey(const Key('bell')).first);
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key('notification-$id')));
  await t.pumpAndSettle();
}

/// Every kind the server sends (send-push templates).
const _kinds = [
  'quote_new', 'quote_accepted', 'lot_sold_price', 'lot_new', //
  'lot_new_pepper', 'booking_new', 'booking_closed', 'task_new',
  'worker_reply', 'advisor_reply', 'case_new', 'store_new',
  'store_approved', 'group_ready', 'group_placed', 'labour_offer',
  'labour_counter', 'labour_accepted', 'labour_declined', 'labour_paid',
  'dryer_received', 'dryer_delivered', 'dryer_slot_new', 'dryer_slot_reply',
  'dryer_new', 'lot_closing', 'lot_auto_closed', 'gst_new', 'gst_verified',
  'gst_rejected', 'referral_joined', 'support_new', 'support_reply',
  'post_new', 'todo_today', 'history_photo',
  'history_request', 'history_shared', 'history_advice',
  'my_advisor_new', 'my_advisor_ok', 'my_advisor_no', 'my_advisor_end',
  'my_advisor_still', 'suggestion_new', 'suggestion_done', 'suggestion_no',
  'suggestion_msg', 'suggestion_off', 'suggestion_result',
  'price_alert', 'weather_alert', 'report_new',
  'staff_in', 'staff_late', 'staff_out', 'staff_leave_new',
  'staff_leave_ok', 'staff_leave_no', 'staff_notice', 'staff_payslip',
  'staff_paid',
];

/// Kinds that are only a message: nothing to open.
const _messageOnly = {'announcement', 'report_closed'};

void main() {
  test('every notification kind leads somewhere, for every role', () async {
    for (final role in UserRole.values) {
      final s = _state(_p('u-${role.name}', role));
      for (final k in _kinds) {
        final target = await notificationTarget(s, k, const {});
        expect(target, isNotNull, reason: '$k for ${role.name}');
      }
      for (final k in _messageOnly) {
        expect(await notificationTarget(s, k, const {}), isNull);
      }
    }
  });

  testWidgets('dealer taps "new lot" and sees the lots', (t) async {
    _phone(t);
    await _home(t, _state(_p('buyer-1', UserRole.buyer)));
    await _tapNotification(t, 'buyer-1-2');
    expect(find.byType(BuyerLotsScreen), findsOneWidget);
  });

  testWidgets('dealer taps "quote accepted" and sees the quotes', (t) async {
    _phone(t);
    await _home(t, _state(_p('buyer-1', UserRole.buyer)));
    await _tapNotification(t, 'buyer-1-1');
    expect(find.byType(MyQuotesScreen), findsOneWidget);
  });

  testWidgets('planter: worker reply and store booking open', (t) async {
    _phone(t);
    final s = _state(_p('planter-1', UserRole.planter));
    await _home(t, s);
    await _tapNotification(t, 'planter-1-2');
    expect(find.byType(WorkersScreen), findsOneWidget);
    s.navigatorKey.currentState!.popUntil((r) => r.isFirst);
    await t.pumpAndSettle();
    await _tapNotification(t, 'planter-1-4');
    expect(find.byType(MyBookingsScreen), findsOneWidget);
  });

  testWidgets('store: a new booking goes back to the store home', (t) async {
    _phone(t);
    await _home(t, _state(_p('store-1', UserRole.storeOwner)));
    await _tapNotification(t, 'store-1-1');
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.byType(StorePortalScreen), findsOneWidget);
  });

  testWidgets('a new quote opens that lot\'s quotes', (t) async {
    _phone(t);
    final market = DemoMarketRepository(seed: false);
    final planter = _p('planter-9', UserRole.planter);
    final lot = await market.createLot(
      const LotDraft(
        quantityKg: 100,
        sizeGrade: 'Cardamom bulk',
        colour: 'green',
        place: 'Kumily',
      ),
      planter,
    );
    final s = _state(planter, market: market);
    final target = await notificationTarget(s, 'quote_new', {'lot': lot.code});
    expect(target!.screen, isA<LotQuotesScreen>());
    expect((target.screen! as LotQuotesScreen).lot.id, lot.id);
  });

  testWidgets('tapping a phone push opens its screen', (t) async {
    _phone(t);
    final s = _state(_p('planter-1', UserRole.planter));
    await _home(t, s);
    s.pushOpened.value = const PushTap('support_reply');
    await t.pumpAndSettle();
    expect(find.byType(SupportChatScreen), findsOneWidget);
    expect(s.pushOpened.value, isNull);
  });

  testWidgets('a push that opened the app before home is shown', (t) async {
    _phone(t);
    final s = _state(_p('planter-1', UserRole.planter));
    s.pushOpened.value = const PushTap('price_alert');
    await _home(t, s);
    expect(find.byType(AuctionScreen), findsOneWidget);
  });

  testWidgets('push while the app is open: snack bar with Open', (t) async {
    _phone(t);
    final s = _state(_p('planter-1', UserRole.planter));
    await _home(t, s);
    s.pushArrived.value = const PushTap(
      'price_alert',
      text: 'Cardamom price crossed ₹2,500',
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Cardamom price crossed ₹2,500'), findsOneWidget);
    await t.tap(find.byKey(const Key('push-snack-open')));
    await t.pumpAndSettle();
    expect(find.byType(AuctionScreen), findsOneWidget);
  });
}
