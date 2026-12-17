import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/billing/billing.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

Profile _p(UserRole r, {String id = 'me', String phone = '+919000000009'}) =>
    Profile(id: id, name: 'Test ${r.name}', phone: phone, role: r, lang: 'en');

void main() {
  var now = DateTime(2027, 1, 1, 9);
  DateTime clock() => now;
  setUp(() => now = DateTime(2027, 1, 1, 9));

  test('prices and trials match the plan Jinu chose', () {
    expect(yearlyPrice(UserRole.planter), 399);
    expect(yearlyPrice(UserRole.storeOwner), 1999);
    expect(yearlyPrice(UserRole.buyer), 2999);
    expect(trialDays(UserRole.planter), 60);
    expect(trialDays(UserRole.storeOwner), 30);
    expect(trialDays(UserRole.buyer), 30);
    for (final r in [UserRole.worker, UserRole.advisor, UserRole.admin]) {
      expect(yearlyPrice(r), isNull);
      expect(trialDays(r), isNull);
    }
  });

  test('trial, expiry, pending payment and approval', () async {
    final b = DemoBillingRepository(clock: clock);
    final me = _p(UserRole.planter);
    var s = await b.mine(me);
    expect(s.accessAt(now), Access.trial);
    expect(s.trialDaysLeft(now), 60);

    now = now.add(const Duration(days: 61));
    s = await b.mine(me);
    expect(s.accessAt(now), Access.expired);

    expect(() => b.submitPayment(me, '12'), throwsA(isA<PaymentException>()));
    await b.submitPayment(me, '412345678901');
    expect(
      () => b.submitPayment(me, '412345678901'),
      throwsA(isA<PaymentException>()),
      reason: 'a reference can be used once',
    );
    s = await b.mine(me);
    expect(s.pending, isTrue);
    expect(s.accessAt(now), Access.paid, reason: 'full use while checked');

    final list = await b.pending();
    expect(list.single.amount, 399);
    await b.decide(list.single.id, approve: true);
    s = await b.mine(me);
    expect(s.pending, isFalse);
    expect(s.accessAt(now), Access.paid);
    expect(s.paidUntil!.year, now.year + 1);
  });

  test('paying during the trial adds the year after the trial', () async {
    final b = DemoBillingRepository(clock: clock);
    final me = _p(UserRole.buyer);
    final trialEnd = (await b.mine(me)).trialEndsAt!;
    await b.submitPayment(me, 'ABC123456789');
    await b.decide((await b.pending()).single.id, approve: true);
    final s = await b.mine(me);
    expect(
      s.paidUntil,
      DateTime(trialEnd.year + 1, trialEnd.month, trialEnd.day, trialEnd.hour),
    );
  });

  test('a rejected reference can be sent again', () async {
    final b = DemoBillingRepository(clock: clock);
    final me = _p(UserRole.storeOwner);
    await b.mine(me);
    await b.submitPayment(me, '999988887777');
    await b.decide((await b.pending()).single.id, approve: false);
    expect((await b.mine(me)).pending, isFalse);
    await b.submitPayment(me, '999988887777');
    expect((await b.pending()).length, 1);
  });

  test('workers, advisors and admins never pay', () async {
    final b = DemoBillingRepository(clock: clock);
    for (final r in [UserRole.worker, UserRole.advisor, UserRole.admin]) {
      expect((await b.mine(_p(r))).accessAt(now), Access.free);
    }
  });

  Future<AppState> start(WidgetTester t, Profile p, BillingRepository b) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
      billing: b,
      clock: clock,
    )..setLanguage(AppLang.en);
    await t.pumpWidget(HighRangeApp(state: s));
    s.setProfile(p);
    await t.pumpAndSettle();
    return s;
  }

  for (final role in [UserRole.planter, UserRole.storeOwner, UserRole.buyer]) {
    testWidgets('${role.name} sees the trial strip, then the plan screen', (
      t,
    ) async {
      final b = DemoBillingRepository(clock: clock);
      final s = await start(t, _p(role), b);
      expect(find.byKey(const Key('trial-banner')), findsOneWidget);
      expect(
        find.text('Free trial: ${trialDays(role)} days left'),
        findsOneWidget,
      );

      b.endTrial('me');
      await s.refreshSubscription();
      await t.pumpAndSettle();
      expect(find.byKey(const Key('plan-locked')), findsOneWidget);
      expect(find.byKey(const Key('trial-banner')), findsNothing);
      expect(find.byKey(const Key('plan-price')), findsOneWidget);
      expect(find.byKey(const Key('pay-upi')), findsOneWidget);
      expect(find.text('UPI ID: bhqr.3419482A@sib'), findsOneWidget);
      // Auction prices stay free.
      await t.scrollUntilVisible(
        find.byKey(const Key('locked-auction')),
        200,
        scrollable: find
            .ancestor(
              of: find.byKey(const Key('pay-upi')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const Key('locked-auction')), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('upi-ref')));

      await t.enterText(find.byKey(const Key('upi-ref')), '512345678901');
      await t.tap(find.byKey(const Key('send-ref')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('plan-locked')), findsNothing);
      expect(s.access, Access.paid);
    });
  }

  testWidgets('worker home has no trial strip', (t) async {
    await start(t, _p(UserRole.worker), DemoBillingRepository(clock: clock));
    expect(find.byKey(const Key('trial-banner')), findsNothing);
    expect(find.byKey(const Key('plan-locked')), findsNothing);
  });

  testWidgets('demo phone 9000000099 shows the trial-over screen', (t) async {
    await start(
      t,
      _p(UserRole.planter, phone: '+919000000099'),
      DemoBillingRepository(clock: clock),
    );
    expect(find.byKey(const Key('plan-locked')), findsOneWidget);
  });

  testWidgets('admin approves a payment from the payments tile', (t) async {
    final b = DemoBillingRepository(clock: clock);
    final farmer = _p(UserRole.planter, id: 'f1', phone: '+919000000123');
    await b.mine(farmer);
    await b.submitPayment(farmer, '612345678901');
    await start(t, _p(UserRole.admin, id: 'a1'), b);
    await t.scrollUntilVisible(find.byKey(const Key('admin-payments')), 200);
    await t.ensureVisible(find.byKey(const Key('admin-payments')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('admin-payments')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('payment-pay-1')), findsOneWidget);
    expect(find.text('Ref. 612345678901'), findsOneWidget);
    await t.tap(find.byKey(const Key('approve-pay-1')));
    await t.pumpAndSettle();
    expect(find.text('No payments to check'), findsOneWidget);
    expect((await b.mine(farmer)).paidUntil, isNotNull);
  });

  testWidgets('account screen shows the plan line', (t) async {
    await start(t, _p(UserRole.planter), DemoBillingRepository(clock: clock));
    await t.tap(find.byKey(const Key('account')).first);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('account-plan')), findsOneWidget);
    expect(find.text('Free trial until 02-03-2027'), findsOneWidget);
  });
}
