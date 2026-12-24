import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/inputs/inputs_repository.dart';
import 'package:highrange_agri/inputs/models.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/worksheet/worksheet_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/worksheet/worksheet.dart';
import 'package:material_ui/material_ui.dart';

const _planter = Profile(
  id: 'p',
  name: 'Joseph',
  phone: '+91',
  role: UserRole.planter,
  lang: 'en',
);

WorkDay _w(
  DateTime d,
  WorkType t,
  List<String> who, {
  double wage = 700,
  double? kg,
  int? remind,
}) => WorkDay(
  id: '$d$t',
  day: d,
  type: t,
  workers: who,
  wage: wage,
  greenKg: kg,
  remindDays: remind,
);

void main() {
  test('picking average per worker: 200 kg by 20 workers is 10 kg', () {
    final e = _w(DateTime(2026, 12, 14), WorkType.picking, [
      for (var i = 0; i < 20; i++) 'w$i',
    ], kg: 200);
    expect(e.kgPerWorker, 10);
    expect(e.labourCost, 14000);
  });

  test('week counts days per worker and pays one wage per day', () {
    final mon = DateTime(2026, 12, 14); // Monday
    expect(weekStart(DateTime(2026, 12, 18)), mon);
    final all = [
      for (var i = 0; i < 5; i++)
        _w(mon.add(Duration(days: i)), WorkType.picking, ['Raju', 'Selvi']),
      // Raju also sprayed on Monday: still one day, higher wage.
      _w(mon, WorkType.spraying, ['Raju'], wage: 900),
      // Next week does not count.
      _w(mon.add(const Duration(days: 7)), WorkType.picking, ['Raju']),
    ];
    final week = {for (final r in weekSummary(all, mon)) r.name: r};
    expect(week['Raju']!.days, 5);
    expect(week['Raju']!.wages, 900 + 4 * 700);
    expect(week['Selvi']!.days, 5);
    expect(week['Selvi']!.wages, 3500);
  });

  test('spray reminder counts 20 days from the spray date', () {
    final sprayed = DateTime(2026, 12, 1);
    final all = [
      _w(DateTime(2026, 11, 1), WorkType.spraying, ['A'], remind: 20),
      _w(sprayed, WorkType.spraying, ['A'], remind: 20),
      _w(DateTime(2026, 12, 5), WorkType.soilWork, ['B'], remind: 30),
      _w(DateTime(2026, 12, 6), WorkType.picking, ['C'], kg: 10),
    ];
    final r = reminders(all, DateTime(2026, 12, 15));
    expect(r.length, 2);
    expect(r.first.from.type, WorkType.spraying);
    expect(r.first.due, DateTime(2026, 12, 21));
    expect(r.first.daysLeft, 6);
    expect(r.last.due, DateTime(2027, 1, 4));
    expect(defaultRemindDays(WorkType.spraying), 20);
  });

  test('recent purchases skip cancelled and old bookings', () async {
    final inputs = DemoInputsRepository();
    final offers = await inputs.search('', 9.6, 77.1);
    final b = await inputs.book(
      offers.first.product,
      1,
      BookingMode.pickup,
      _planter,
    );
    final list = recentPurchases([b], DateTime.now());
    expect(list, ['${b.product.chemical.name} (${b.product.brand})']);
    expect(
      recentPurchases([b], DateTime.now().add(const Duration(days: 40))),
      isEmpty,
    );
  });

  test('sheet strings exist in all languages', () {
    for (final k in [
      'sheet.title',
      'sheet.private',
      'diary.private',
      for (final t in WorkType.values) 'work.${t.name}',
    ]) {
      for (final l in AppLang.values) {
        expect(tr(k, l), isNot(k));
      }
    }
  });

  testWidgets('planter writes picking and spraying days', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final inputs = DemoInputsRepository();
    final offers = await inputs.search('', 9.6, 77.1);
    final bought = await inputs.book(
      offers.first.product,
      2,
      BookingMode.pickup,
      _planter,
    );
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            inputs: inputs,
            worksheet: DemoWorksheetRepository(seed: false),
            isDemo: true,
          )
          ..setLanguage(AppLang.en)
          ..setProfile(_planter);
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    final tile = find.byKey(const Key('feature-sheet'));
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sheet-private')), findsOneWidget);

    // Picking: Raju comes from the farm's worker list, add one more.
    await tester.tap(find.byKey(const Key('sheet-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('worker-Raju')));
    await tester.enterText(find.byKey(const Key('new-worker')), 'Selvi');
    await tester.tap(find.byKey(const Key('add-worker')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('sheet-green')), '25');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('form-avg'))).data,
      contains('12.5 kg'),
    );
    final save = find.byKey(const Key('sheet-save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('week-days-Raju')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('week-total'))).data,
      contains('1,400'),
    );

    // Spraying: the medicine bought in the app is already ticked.
    await tester.tap(find.byKey(const Key('sheet-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('type-spraying')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('worker-Raju')));
    await tester.pump();
    expect(
      find.text('${bought.product.chemical.name} (${bought.product.brand})'),
      findsOneWidget,
    );
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final sheet = await state.worksheet.list('p');
    final spray = sheet.firstWhere((e) => e.type == WorkType.spraying);
    expect(spray.products, [
      '${bought.product.chemical.name} (${bought.product.brand})',
    ]);
    expect(spray.remindDays, 20);
    expect(
      tester.widget<Text>(find.byKey(const Key('reminder-spraying-left'))).data,
      'in 20 days',
    );
    // Raju worked twice today: still one day this week.
    expect(
      tester.widget<Text>(find.byKey(const Key('week-days-Raju'))).data,
      '1 days',
    );
  });

  testWidgets('text typed last is saved', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            worksheet: DemoWorksheetRepository(seed: false),
            isDemo: true,
          )
          ..setLanguage(AppLang.en)
          ..setProfile(_planter);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: const MaterialApp(home: WorksheetScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('type-spraying')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('worker-Raju')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('sheet-other-product')),
      'Neem oil',
    );
    await tester.enterText(find.byKey(const Key('sheet-note')), 'Lower plot');
    final save = find.byKey(const Key('sheet-save'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    final day = (await state.worksheet.list('p')).single;
    expect(day.products, contains('Neem oil'));
    expect(day.note, 'Lower plot');
  });
}
