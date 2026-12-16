import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/groups/group_orders.dart';
import 'package:highrange_agri/inputs/inputs_repository.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const _joseph = Profile(
  id: 'p',
  name: 'Joseph',
  phone: '+91',
  role: UserRole.planter,
  lang: 'en',
);
const _lat = 9.60, _lon = 77.16;

void main() {
  test('discount tiers', () {
    expect(discountFor(9), 0);
    expect(discountFor(10), 5);
    expect(discountFor(30), 8);
    expect(discountFor(60), 10);
    expect(nextTier(14), (11, 8.0));
    expect(nextTier(50), isNull);
  });

  test('create, join, leave, place and ready', () async {
    final inputs = DemoInputsRepository();
    final repo = DemoGroupOrderRepository(inputs);
    final product = (await inputs.search('Mancozeb', _lat, _lon)).first.product;
    final g = await repo.create(product, _joseph, 6, DateTime(2026, 12, 20));
    const mani = Profile(
      id: 'm',
      name: 'Mani',
      phone: '+91',
      role: UserRole.planter,
      lang: 'ml',
    );
    await repo.join(g.id, mani, 5);
    var now = (await repo.near(
      'm',
      _lat,
      _lon,
    )).firstWhere((x) => x.id == g.id);
    expect(now.totalUnits, 11);
    expect(now.unitPrice, closeTo(product.price * 0.95, 0.001));
    await repo.join(g.id, mani, 0);
    now = (await repo.near('p', _lat, _lon)).firstWhere((x) => x.id == g.id);
    expect(now.members.single.name, 'Joseph');
    expect(await repo.forStore(product.store.id), isEmpty);
    await repo.setStatus(g.id, GroupStatus.placed);
    expect((await repo.forStore(product.store.id)).single.id, g.id);
    await repo.setStatus(g.id, GroupStatus.ready);
    expect(
      (await repo.forStore(product.store.id)).single.status,
      GroupStatus.ready,
    );
  });

  testWidgets('planter joins a nearby group and the discount goes up', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
          )
          ..setLanguage(AppLang.en)
          ..setProfile(_joseph);
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('feature-groups')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('feature-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feature-groups')));
    await tester.pumpAndSettle();

    expect(find.text('14 units · 2 planters'), findsOneWidget);
    expect(find.text('5% off'), findsOneWidget);
    expect(find.text('11 more units for 8% off'), findsOneWidget);

    await tester.tap(find.byKey(const Key('join-g-seed')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 11; i++) {
      await tester.tap(find.byKey(const Key('qty-plus')));
    }
    await tester.pump();
    expect(find.text('12'), findsOneWidget);
    await tester.tap(find.byKey(const Key('qty-ok')));
    await tester.pumpAndSettle();
    expect(find.text('26 units · 3 planters'), findsOneWidget);
    expect(find.text('8% off'), findsOneWidget);
    expect(find.text('You: 12'), findsOneWidget);
  });

  testWidgets('planter starts a group from the price comparison', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
          )
          ..setLanguage(AppLang.en)
          ..setProfile(_joseph);
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feature-inputs')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chem-pick')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('chem-search')), 'Mancozeb');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chem-typed')));
    await tester.pumpAndSettle();
    final start = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('group-start-'),
    );
    await tester.scrollUntilVisible(
      start.first,
      200,
      scrollable: find
          .ancestor(
            of: find.byKey(const Key('chem-pick')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(start.first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qty-plus')));
    await tester.tap(find.byKey(const Key('qty-ok')));
    await tester.pumpAndSettle();
    expect(find.text('You: 2'), findsOneWidget);
    final mine = (await state.groups.near(
      'p',
      _lat,
      _lon,
    )).where((g) => g.creatorId == 'p');
    expect(mine.single.totalUnits, 2);
  });
}
