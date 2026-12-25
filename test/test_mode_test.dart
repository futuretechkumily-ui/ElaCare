import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/admin/test_mode.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const _admin = Profile(
  id: 'admin-1',
  name: 'Jinu',
  phone: '+919000000001',
  role: UserRole.admin,
  lang: 'en',
);

Future<void> _scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(
    f,
    200,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

void main() {
  test('plan state from the subscription dates', () {
    final now = DateTime(2026, 12, 25);
    expect(TestAccount.planOf(null, null, now), TestPlan.none);
    expect(
      TestAccount.planOf(DateTime(2027, 1, 20), null, now),
      TestPlan.trial,
    );
    expect(
      TestAccount.planOf(DateTime(2026, 12, 1), null, now),
      TestPlan.expired,
    );
    expect(
      TestAccount.planOf(DateTime(2026, 12, 1), DateTime(2027, 12, 1), now),
      TestPlan.paid,
    );
  });

  test('every role in the checklist has its labels', () {
    for (final items in testItems.values) {
      for (final i in items) {
        expect(tr('tm.item.$i', AppLang.ml), isNot('tm.item.$i'));
      }
    }
  });

  testWidgets('admin opens a test planter, sets a plan, comes back', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final tests = DemoTestModeRepository();
    final s =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
            testMode: tests,
          )
          ..setLanguage(AppLang.en)
          ..setProfile(_admin);
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();

    await _scrollTo(t, find.byKey(const Key('admin-testmode')));
    await t.tap(find.byKey(const Key('admin-testmode')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tm-create')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('tm-create')), findsNothing);
    expect(await tests.accounts(), hasLength(8));

    await t.tap(find.byKey(const Key('tm-setplan-planter')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tm-plan-planter-paid')).last);
    await t.pumpAndSettle();
    expect(
      (await tests.accounts())
          .firstWhere((a) => a.role == UserRole.planter)
          .plan,
      TestPlan.paid,
    );

    // Checklist: tick one item.
    await t.tap(find.byKey(const Key('tm-checks-planter')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tm-price-ok')));
    await t.pumpAndSettle();
    expect(find.text('Working: 1 of 11'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('tm-open-planter')));
    await t.pumpAndSettle();
    expect(s.acting, isTrue);
    expect(s.testMode, isTrue);
    expect(s.profile!.role, UserRole.planter);
    expect(tests.opened, ['test-planter']);
    expect(find.text('TEST MODE: Planter'), findsOneWidget);

    await t.tap(find.byKey(const Key('acting-back')));
    await t.pumpAndSettle();
    expect(s.acting, isFalse);
    expect(s.testMode, isFalse);
    expect(s.profile!.role, UserRole.admin);
    expect(find.byKey(const Key('stat-users')), findsOneWidget);
  });
}
