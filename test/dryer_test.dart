import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/dryer/book.dart';
import 'package:highrange_agri/dryer/models.dart';
import 'package:highrange_agri/dryer/repository.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/common/call_buttons.dart';
import 'package:highrange_agri/screens/dryer/dryer_widgets.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

DateTime _clock() => DateTime(2027, 1, 10, 9);

const _owner = Profile(
  id: 'owner',
  name: 'Suresh',
  phone: '+919000000070',
  role: UserRole.dryer,
  lang: 'en',
);
const _planter = Profile(
  id: 'p',
  name: 'Joseph',
  phone: '+919000000011',
  role: UserRole.planter,
  lang: 'en',
);

String _t(String k) => tr(k, AppLang.en);

Future<(DemoDryerRepository, String)> _unit() async {
  final repo = DemoDryerRepository(clock: _clock, seed: false);
  final d = await repo.saveDryer(
    _owner,
    const Dryer(
      id: '',
      ownerId: 'owner',
      name: 'Test Dryer',
      place: 'Kumily',
      lat: 9.6,
      lon: 77.16,
      capacityKg: 1000,
    ),
  );
  return (repo, d.id);
}

void main() {
  group('rules', () {
    test('scenario A/B: labour on full green kg, expected dry by ratio', () {
      expect(labourCharge(600, 12), 7200);
      expect(expectedDry(600, 6), 100);
      expect(expectedDry(600, 5), 120);
      expect(ratioLabel(5.5), '5.5:1');
      expect(yieldPct(600, 101), closeTo(16.83, 0.01));
    });

    testWidgets('weighing photos stay with the receipt and open on tap', (
      tester,
    ) async {
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      );
      final (repo, id) = await _unit();
      final p = await repo.addPlanter(id, name: 'Vishnu', phone: '9100000001');
      await repo.addReceipt(
        id,
        planterRef: p.id,
        receivedAt: _clock(),
        greenKg: 120,
        bags: 3,
        photos: [png, png, png],
      );
      final book = await repo.book(id);
      final r = book.receipts.single;
      expect(r.photos.length, 3);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ReceiptPhotos(receipt: r)),
        ),
      );
      expect(find.byKey(const Key('receipt-photo-1-2')), findsOneWidget);
      // Bytes-only (demo) photos add no links to the WhatsApp text.
      expect(receiptText(book, r, _t), isNot(contains('http')));
    });

    test('receive, batch, over-batch blocked, deliver, ledger', () async {
      final (repo, id) = await _unit();
      final p = await repo.addPlanter(id, name: 'Vishnu', phone: '9100000001');
      final r = await repo.addReceipt(
        id,
        planterRef: p.id,
        receivedAt: _clock(),
        greenKg: 600,
        bags: 12,
      );
      expect(r.labour, 7200);
      await expectLater(
        repo.addBatch(id, receipt: r, greenKg: 601, ratio: 6),
        throwsA(isA<DryerRuleException>()),
      );
      final b = await repo.addBatch(id, receipt: r, greenKg: 600, ratio: 6);
      expect(b.expected, 100);
      await repo.updateBatch(
        b.copyWith(
          status: BatchStatus.completed,
          dryKg: 101,
          startedOn: _clock(),
          completedOn: _clock(),
        ),
      );
      var book = await repo.book(id);
      expect(book.dryStock(planterRef: p.id), 101);
      final done = book.batch(b.id)!;
      await expectLater(
        repo.addDelivery(id, batch: done, dryKg: 102, day: _clock()),
        throwsA(isA<DryerRuleException>()),
      );
      await repo.addDelivery(id, batch: done, dryKg: 60, day: _clock());
      book = await repo.book(id);
      expect(book.dryStock(planterRef: p.id), 41);
      await repo.addDelivery(
        id,
        batch: book.batch(b.id)!,
        dryKg: 41,
        day: _clock(),
      );
      book = await repo.book(id);
      expect(book.batch(b.id)!.status, BatchStatus.delivered);
      await repo.addPayment(
        id,
        DryerPayment(id: '', planterRef: p.id, paidOn: _clock(), amount: 5000),
      );
      book = await repo.book(id);
      expect(book.balance(p.id), 2200);
      final csv = book
          .report('ledger', DayRange.day(_clock()), planterRef: p.id, t: _t)
          .toCsv();
      expect(csv, contains('7200'));
    });

    test('scenario C/D: day close splits expenses and locks the day', () async {
      final (repo, id) = await _unit();
      final a = await repo.addPlanter(id, name: 'A');
      final b = await repo.addPlanter(id, name: 'B');
      for (final p in [a, b]) {
        final r = await repo.addReceipt(
          id,
          planterRef: p.id,
          receivedAt: _clock(),
          greenKg: 500,
          bags: 10,
        );
        final x = await repo.addBatch(id, receipt: r, greenKg: 500, ratio: 6);
        await repo.updateBatch(
          x.copyWith(status: BatchStatus.drying, startedOn: _clock()),
        );
      }
      await repo.addExpense(
        id,
        DryerExpense(id: '', day: _clock(), category: 'firewood', amount: 6000),
      );
      await repo.closeDay(id, _clock(), AllocationMethod.greenKg);
      final book = await repo.book(id);
      final al = book.allocations;
      expect(al.map((x) => x.amount), [3000, 3000]);
      // Expenses stay the unit's own cost (not on the planter's ledger).
      expect(book.balance(a.id), 6000);
      await expectLater(
        repo.closeDay(id, _clock(), AllocationMethod.greenKg),
        throwsA(isA<DryerRuleException>()),
      );
      await expectLater(
        repo.addExpense(
          id,
          DryerExpense(id: '', day: _clock(), category: 'fuel', amount: 10),
        ),
        throwsA(isA<DryerRuleException>()),
      );
      expect(DryerBook.reportIds.length, 15);
      for (final r in DryerBook.reportIds) {
        book.report(r, DayRange.month(_clock()), planterRef: a.id, t: _t);
      }
    });
  });

  group('screens', () {
    late List<Uri> opened;
    late List<String> shared;
    setUp(() {
      opened = [];
      shared = [];
      openLink = (u) async {
        opened.add(u);
        return true;
      };
      shareCsvFile = (name, csv) async => shared.add(name);
    });

    Future<AppState> pump(
      WidgetTester t,
      Profile me, {
      DryerRepository? repo,
    }) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      final s =
          AppState(
              auth: DemoAuthService(),
              market: DemoMarketRepository(),
              isDemo: true,
              clock: _clock,
              dryer: repo,
            )
            ..setLanguage(AppLang.en)
            ..setProfile(me);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      return s;
    }

    testWidgets('dryer sets up the unit, receives, batches and reports', (
      t,
    ) async {
      await pump(t, _owner);
      await t.enterText(find.byKey(const Key('dry-name')), 'Hill Dryer');
      await t.enterText(find.byKey(const Key('dry-capacity')), '1500');
      await t.ensureVisible(find.byKey(const Key('dry-save')));
      await t.tap(find.byKey(const Key('dry-save')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('dry-dashboard')), findsOneWidget);

      // Free space for today.
      await t.tap(find.byKey(const Key('dry-free-set')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('dry-free-kg')), '700');
      await t.tap(find.byKey(const Key('dry-free-ok')));
      await t.pumpAndSettle();
      expect(find.textContaining('700 kg'), findsOneWidget);

      // Receive 600 kg from a new planter.
      await t.tap(find.byKey(const Key('dry-tab-receive')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('rcv-new-planter')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('np-name')), 'Vishnu');
      await t.enterText(find.byKey(const Key('np-phone')), '9100000001');
      await t.tap(find.byKey(const Key('np-save')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('rcv-kg')), '600');
      await t.enterText(find.byKey(const Key('rcv-bags')), '12');
      await t.pumpAndSettle();
      expect(find.text('Labour: 600 kg × ₹12 = ₹7,200'), findsOneWidget);
      t
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .clearSnackBars();
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const Key('rcv-save')),
        200,
        scrollable: find
            .ancestor(
              of: find.byKey(const Key('rcv-kg')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.ensureVisible(find.byKey(const Key('rcv-save')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('rcv-save')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('receipt-card-1')), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('share-wa-receipt')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('share-wa-receipt')));
      expect(
        opened.single.toString(),
        startsWith('https://wa.me/919100000001?text='),
      );

      // Start drying (the unit's 6:1 ratio is kept for reports).
      await t.ensureVisible(find.byKey(const Key('start-batch')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('start-batch')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('batch-msg')), findsOneWidget);
      expect(find.byKey(const Key('ratio-6')), findsNothing);
      await t.tap(find.byKey(const Key('batch-ok')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('batch-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('batch-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('status-drying')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('batch-dry')), '101');
      await t.tap(find.byKey(const Key('status-completed')));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const Key('batch-deliver')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.byKey(const Key('batch-deliver')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('del-kg')), '60');
      await t.tap(find.byKey(const Key('del-ok')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('share-wa-delivery')), findsOneWidget);
      Navigator.of(t.element(find.byKey(const Key('share-wa-delivery')))).pop();
      await t.pumpAndSettle();
      Navigator.of(t.element(find.byKey(const Key('batch-dry')))).pop();
      await t.pumpAndSettle();
      Navigator.of(t.element(find.byKey(const Key('receipt-card-1')))).pop();
      await t.pumpAndSettle();

      // Planter account shows stock and balance.
      await t.tap(find.byKey(const Key('dry-tab-planters')));
      await t.pumpAndSettle();
      expect(find.textContaining('Balance: ₹7,200'), findsOneWidget);

      // Expenses + day close, then a report shared as CSV.
      await t.tap(find.byKey(const Key('dry-tab-more')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('more-expenses')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('exp-add')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('exp-amount')), '1500');
      await t.tap(find.byKey(const Key('exp-ok')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const Key('exp-total'))).data, '₹1,500');
      await t.scrollUntilVisible(
        find.byKey(const Key('day-close')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.byKey(const Key('day-close')));
      await t.pumpAndSettle();
      expect(find.text('Day closed'), findsOneWidget);
      Navigator.of(t.element(find.text('Day closed'))).pop();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('more-reports')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('report-table')), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const Key('share-csv-report')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.byKey(const Key('share-csv-report')));
      expect(shared.single, startsWith('receiving-'));
    });

    testWidgets('planter finds dryers, asks a slot, sees own drying', (
      t,
    ) async {
      final repo = DemoDryerRepository(clock: _clock);
      await pump(t, _planter, repo: repo);
      final tile = find.byKey(const Key('feature-dryer'));
      await t.scrollUntilVisible(
        tile,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(tile);
      await t.pumpAndSettle();
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.text('600 kg free today'), findsOneWidget);
      expect(find.text('Full today'), findsOneWidget);
      await t.tap(find.byKey(const Key('ask-demo-dryer-0')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('slot-kg')), '400');
      await t.tap(find.byKey(const Key('slot-send')));
      await t.pumpAndSettle();
      expect(find.text('My slot requests'), findsOneWidget);
      expect((await repo.mySlots(_planter)).single.approxKg, 400);
      await t.pageBack();
      await t.pumpAndSettle();

      final mine = find.byKey(const Key('feature-mydrying'));
      await t.scrollUntilVisible(
        mine,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(mine);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('my-receipt-1')), findsOneWidget);
      expect(find.text('Kumily Cardamom Dryers (sample)'), findsOneWidget);
    });
  });
}
