import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/billing/billing.dart';
import 'package:highrange_agri/billing/play_store.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

Profile _p(UserRole r, {String id = 'me', String phone = '+919000000099'}) =>
    Profile(id: id, name: 'Test', phone: phone, role: r, lang: 'en');

void main() {
  final now = DateTime(2027, 3, 1, 9);
  DateTime clock() => now;

  Future<AppState> start(
    WidgetTester t,
    Profile p,
    DemoBillingRepository b,
    FakePlayStore play,
  ) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
      billing: b,
      play: play,
      clock: clock,
    )..setLanguage(AppLang.en);
    await t.pumpWidget(HighRangeApp(state: s));
    s.setProfile(p);
    await t.pumpAndSettle();
    return s;
  }

  test('each paying role has its own Play subscription id', () {
    expect(playProductId(UserRole.planter), 'elacare_planter_yearly');
    expect(playProductId(UserRole.storeOwner), 'elacare_store_yearly');
    expect(playProductId(UserRole.buyer), 'elacare_buyer_yearly');
    expect(playProductId(UserRole.dryer), 'elacare_dryer_yearly');
    expect(playProductId(UserRole.b2b), 'elacare_b2b_yearly');
    for (final r in [UserRole.worker, UserRole.advisor, UserRole.admin]) {
      expect(playProductId(r), isNull);
    }
  });

  test('the Play Store bundle is always built without the UPI form', () {
    final yml = File('.github/workflows/build-release.yml').readAsStringSync();
    final bundles = RegExp(r'flutter build appbundle.*').allMatches(yml);
    expect(bundles, isNotEmpty);
    for (final m in bundles) {
      expect(m[0], contains('--dart-define=PLAY_BILLING=true'));
    }
  });

  for (final role in [UserRole.planter, UserRole.storeOwner, UserRole.buyer]) {
    testWidgets('${role.name} pays on Google Play, no UPI shown', (t) async {
      final b = DemoBillingRepository(clock: clock);
      final play = FakePlayStore();
      final s = await start(t, _p(role), b, play);
      expect(find.byKey(const Key('plan-locked')), findsOneWidget);
      expect(find.byKey(const Key('pay-upi')), findsNothing);
      expect(find.byKey(const Key('upi-ref')), findsNothing);
      final price = play.prices[playProductId(role)]!;
      expect(
        find.text('Subscribe on Google Play, $price/year'),
        findsOneWidget,
      );

      await t.tap(find.byKey(const Key('pay-play')));
      await t.pumpAndSettle();
      expect(s.access, Access.paid);
      expect(s.subscription!.paidUntil!.year, now.year + 1);
      expect(find.byKey(const Key('plan-locked')), findsNothing);
      expect(play.completed, hasLength(1), reason: 'purchase confirmed');
    });
  }

  testWidgets('a canceled payment leaves the plan locked', (t) async {
    final b = DemoBillingRepository(clock: clock);
    final play = FakePlayStore()..approveNext = false;
    final s = await start(t, _p(UserRole.planter), b, play);
    await t.tap(find.byKey(const Key('pay-play')));
    await t.pumpAndSettle();
    expect(s.access, Access.expired);
    expect(find.byKey(const Key('plan-locked')), findsOneWidget);
    expect(play.completed, isEmpty);
  });

  testWidgets('a plan missing in Play Console shows a note', (t) async {
    final play = FakePlayStore()..prices = {};
    await start(
      t,
      _p(UserRole.buyer),
      DemoBillingRepository(clock: clock),
      play,
    );
    expect(find.byKey(const Key('play-missing')), findsOneWidget);
    expect(find.byKey(const Key('pay-play')), findsNothing);
  });

  test('a purchase token works for one account only', () async {
    final b = DemoBillingRepository(clock: clock);
    final a = _p(UserRole.planter, id: 'a');
    final other = _p(UserRole.planter, id: 'b');
    await b.verifyPlay(a, 'elacare_planter_yearly', 'tok');
    expect(
      () => b.verifyPlay(other, 'elacare_planter_yearly', 'tok'),
      throwsA(isA<PaymentException>()),
    );
    expect((await b.mine(a)).accessAt(now), Access.paid);
  });
}
