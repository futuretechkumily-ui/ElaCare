import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/admin/admin.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/auction/auction.dart';
import 'package:highrange_agri/auction/price_tools.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/market/models.dart';
import 'package:highrange_agri/posts/posts.dart';
import 'package:highrange_agri/screens/account/extras_screens.dart';
import 'package:highrange_agri/screens/auction/auction_screen.dart';
import 'package:highrange_agri/screens/auction/price_tools_screens.dart';
import 'package:highrange_agri/screens/officer/officer_home.dart';
import 'package:highrange_agri/screens/posts/posts_screens.dart';
import 'package:highrange_agri/screens/todo/todo_screens.dart';
import 'package:highrange_agri/screens/trust/admin_reports_screen.dart';
import 'package:highrange_agri/screens/trust/trust_widgets.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/todo/todo.dart';
import 'package:highrange_agri/trust/trust.dart';
import 'package:material_ui/material_ui.dart';

Profile _p(String id, UserRole role) => Profile(
  id: id,
  name: 'User $id',
  phone: '+9190000000${id.length}',
  role: role,
  lang: 'en',
);

final _planter = _p('planter-1', UserRole.planter);
final _dealer = _p('dealer-1', UserRole.buyer);
final _b2b = _p('b2b-1', UserRole.b2b);
final _officer = _p('officer-1', UserRole.officer);
final _admin = _p('admin-1', UserRole.admin);

final _today = DateTime(2026, 12, 21, 9);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

AppState _state(
  Profile p, {
  MarketRepository? market,
  PostsRepository? posts,
  TodoRepository? todo,
  PriceToolsRepository? priceTools,
  TrustRepository? trust,
  AuctionRepository? auction,
}) =>
    AppState(
        auth: DemoAuthService(),
        market: market ?? DemoMarketRepository(),
        isDemo: true,
        posts: posts,
        todo: todo,
        priceTools: priceTools,
        trust: trust,
        auction: auction,
        clock: () => _today,
      )
      ..setLanguage(AppLang.en)
      ..setProfile(p);

Future<void> _open(WidgetTester t, AppState s, Widget screen) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(
    AppScope(
      state: s,
      child: MaterialApp(home: screen),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tapIn(WidgetTester t, Key key) async {
  final f = find.byKey(key);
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
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  group('work plan', () {
    final d1 = DateTime(2026, 12, 21);

    test('chained tasks start after the one before, and move with it', () {
      final spray = FarmTask(id: 'a', title: 'Spray', startDay: d1, days: 2);
      final mulch = FarmTask(
        id: 'b',
        title: 'Mulch',
        startDay: DateTime(2026, 1, 1), // ignored: it follows Spray
        afterId: 'a',
        days: 3,
      );
      var plan = planTasks([mulch, spray]);
      expect(plan.map((p) => p.task.id), ['a', 'b']);
      expect(plan[1].start, DateTime(2026, 12, 23));
      expect(plan[1].end, DateTime(2026, 12, 25));

      // Spray takes 2 more days: Mulch moves 2 days too.
      plan = planTasks([spray.copyWith(days: 4), mulch]);
      expect(
        plan.firstWhere((p) => p.task.id == 'b').start,
        DateTime(2026, 12, 25),
      );
    });

    test('a loop falls back to the typed start day', () {
      final a = FarmTask(id: 'a', title: 'A', startDay: d1, afterId: 'b');
      final b = FarmTask(id: 'b', title: 'B', startDay: d1, afterId: 'a');
      final plan = planTasks([a, b]);
      expect(plan.length, 2);
    });

    test('weekly tasks are due once a week; daily ticks are per day', () {
      final water = FarmTask(
        id: 'w',
        title: 'Water',
        startDay: d1,
        days: 21,
        repeat: TaskRepeat.weekly,
      );
      final p = planTasks([water]).single;
      expect(p.dueOn(d1), isTrue);
      expect(p.dueOn(DateTime(2026, 12, 22)), isFalse);
      expect(p.dueOn(DateTime(2026, 12, 28)), isTrue);
      expect(p.dueOn(DateTime(2027, 1, 11)), isFalse); // after 21 days

      final daily = water.copyWith(repeat: TaskRepeat.daily);
      final done = nextDoneDays(daily, d1, true);
      expect(done, {d1});
      expect(nextDoneDays(daily.copyWith(doneDays: done), d1, false), isEmpty);
      // One-off jobs keep just one day.
      final once = water.copyWith(repeat: TaskRepeat.once);
      expect(nextDoneDays(once, DateTime(2026, 12, 23), true), {
        DateTime(2026, 12, 23),
      });
    });

    test('demo store blocks loops; deleting keeps followers', () async {
      final repo = DemoTodoRepository();
      final a = await repo.save(
        _planter,
        FarmTask(id: '', title: 'A', startDay: d1),
      );
      final b = await repo.save(
        _planter,
        FarmTask(id: '', title: 'B', startDay: d1, afterId: a.id),
      );
      expect(
        () => repo.save(_planter, a.copyWith(afterId: b.id)),
        throwsA(isA<StateError>()),
      );
      await repo.delete(_planter, a);
      final left = await repo.list(_planter);
      expect(left.single.id, b.id);
      expect(left.single.afterId, isNull);
    });

    testWidgets('planter adds a job and ticks it on today\'s list', (t) async {
      _phone(t);
      final todo = DemoTodoRepository();
      final s = _state(_planter, todo: todo);
      await _open(t, s, const WorkPlanScreen());
      expect(find.byKey(const Key('todo-none')), findsOneWidget);
      await t.tap(find.byKey(const Key('todo-add')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('todo-title')), 'Weeding');
      await t.enterText(find.byKey(const Key('todo-days')), '3');
      await _tapIn(t, const Key('todo-save'));
      final saved = (await todo.list(_planter)).single;
      expect(saved.title, 'Weeding');
      expect(saved.days, 3);
      expect(saved.startDay, DateTime(2026, 12, 21));
      expect(find.byKey(Key('todo-${saved.id}')), findsOneWidget);
      await t.tap(find.byKey(Key('todo-tick-${saved.id}')));
      await t.pumpAndSettle();
      expect((await todo.list(_planter)).single.doneDays, {
        DateTime(2026, 12, 21),
      });
    });
  });

  group('posts', () {
    test('who may post', () {
      expect(canPost(UserRole.planter), isFalse);
      expect(canPost(UserRole.advisor), isTrue);
      expect(canPostOfficial(UserRole.advisor), isFalse);
      expect(canPostOfficial(UserRole.officer), isTrue);
      expect(cleanLink('spicesboard.in/x'), 'https://spicesboard.in/x');
      expect(cleanLink('  '), isNull);
    });

    testWidgets('officer posts an official notice for one area', (t) async {
      _phone(t);
      final posts = DemoPostsRepository(seed: false);
      final s = _state(_officer, posts: posts);
      await _open(t, s, const PostEditorScreen());
      await t.enterText(find.byKey(const Key('post-title')), 'Soil test camp');
      await t.enterText(
        find.byKey(const Key('post-body')),
        'Free soil test at Krishi Bhavan on Friday.',
      );
      await t.enterText(find.byKey(const Key('post-area')), 'Kumily');
      await _tapIn(t, const Key('post-send'));
      final list = await posts.list();
      expect(list.single.title, 'Soil test camp');
      expect(list.single.official, isTrue);
      expect(list.single.area, 'Kumily');

      await _open(t, s, const PostsScreen(initialOfficial: true));
      expect(find.text('Soil test camp'), findsOneWidget);
      expect(find.byType(PostBadge), findsOneWidget);
    });

    testWidgets('planter sees posts but cannot write', (t) async {
      _phone(t);
      final s = _state(_planter, posts: DemoPostsRepository());
      await _open(t, s, const PostsScreen());
      expect(find.byKey(const Key('post-new')), findsNothing);
      expect(find.byType(PostCard), findsWidgets);
    });
  });

  group('prices', () {
    test('range keeps only the last days', () {
      final prices = [
        for (var i = 0; i < 40; i++)
          AuctionPrice(
            day: DateTime(2026, 12, 20).subtract(Duration(days: i)),
            crop: Crop.cardamom,
            avgPrice: 2500.0 + i,
          ),
      ];
      expect(pricesInRange(prices, PriceRange.d7).length, 7);
      expect(pricesInRange(prices, PriceRange.m1).length, 30);
      expect(pricesInRange(prices, PriceRange.all).length, 40);
    });

    testWidgets('dealer sets a price alert', (t) async {
      _phone(t);
      final tools = DemoPriceToolsRepository();
      final s = _state(_dealer, priceTools: tools);
      await _open(t, s, const PriceAlertsScreen());
      await t.enterText(find.byKey(const Key('pa-price')), '3000');
      await t.tap(find.byKey(const Key('pa-add')));
      await t.pumpAndSettle();
      final a = (await tools.alerts(_dealer)).single;
      expect(a.above, 3000);
      expect(a.crop, Crop.cardamom);
      expect(find.byKey(Key('pa-${a.id}')), findsOneWidget);
    });

    testWidgets('auction screen has range chips and the schedule', (t) async {
      _phone(t);
      final s = _state(_planter);
      await _open(t, s, const AuctionScreen());
      expect(find.byKey(const Key('auction-disclaimer')), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const Key('auction-schedule')),
        200,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      expect(find.byKey(const Key('auction-schedule')), findsOneWidget);
      await _tapIn(t, const Key('range-7D'));
      expect(find.byKey(const Key('range-1M')), findsOneWidget);
      expect(find.byKey(const Key('range-summary')), findsOneWidget);
    });
  });

  group('B2B', () {
    testWidgets('B2B buyer home shows the dealers\' B2B lots', (t) async {
      _phone(t);
      final s = _state(_b2b);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      expect(find.byType(GstBanner), findsOneWidget);
      await t.tap(find.byKey(const Key('feature-b2bLots')));
      await t.pumpAndSettle();
      expect(find.textContaining('EC-2001'), findsWidgets);
    });

    test(
      'planter lots stay for local dealers; B2B lots only for B2B',
      () async {
        final m = DemoMarketRepository();
        final local = await m.openLots();
        final b2b = await m.openLots(kind: lotKindB2b);
        expect(local.any((l) => l.isB2b), isFalse);
        expect(b2b, isNotEmpty);
        expect(b2b.every((l) => l.isB2b), isTrue);
        // A local dealer cannot quote on another dealer's B2B lot.
        expect(
          () => m.submitQuote(
            QuoteDraft(
              lotId: b2b.first.id,
              pricePerKg: 2600,
              quantityKg: 100,
              pickupDate: DateTime(2026, 12, 23),
              validUntil: DateTime(2026, 12, 22),
            ),
            _dealer,
          ),
          throwsA(anything),
        );
      },
    );

    testWidgets('GST form asks B2B buyers for the Spices Board licence', (
      t,
    ) async {
      _phone(t);
      await _open(t, _state(_b2b), const GstScreen());
      expect(find.byKey(const Key('gst-licence')), findsOneWidget);
      await _open(t, _state(_dealer), const GstScreen());
      expect(find.byKey(const Key('gst-licence')), findsNothing);
    });
  });

  group('ratings, complaints, invoice', () {
    test('invoice: CGST + SGST inside Kerala, IGST to another state', () {
      DealInvoice inv(String buyerGstin) => DealInvoice.compute(
        number: 'EC/26-27/0001',
        date: DateTime(2026, 12, 21),
        lot: 'EC-1',
        grade: '8 mm bold',
        kg: 100,
        rate: 2500,
        sellerName: 'Kumily Spices',
        sellerGstin: '32AAAAA0000A1Z5',
        sellerPlace: 'Kumily',
        buyerName: 'B',
        buyerGstin: buyerGstin,
      );
      final kerala = inv('32BBBBB0000B1Z5');
      expect(kerala.taxable, 250000);
      expect(kerala.cgst, 6250);
      expect(kerala.sgst, 6250);
      expect(kerala.igst, 0);
      expect(kerala.total, 262500);
      final delhi = inv('07CCCCC0000C1Z5');
      expect(delhi.interState, isTrue);
      expect(delhi.igst, 12500);
      expect(delhi.total, 262500);
    });

    testWidgets('rate 4 stars, complain, admin closes the complaint', (
      t,
    ) async {
      _phone(t);
      final trust = DemoTrustRepository();
      final s = _state(_planter, trust: trust);
      await _open(
        t,
        s,
        const Scaffold(
          body: TrustActions(
            context_: TrustContext.deal,
            ref: 'q1',
            targetId: 'dealer-1',
          ),
        ),
      );
      await t.tap(find.byKey(const Key('rate-deal-q1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('rate-star-4')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('rate-save')));
      await t.pumpAndSettle();
      expect(await trust.myRating(_planter, TrustContext.deal, 'q1'), 4);

      await t.tap(find.byKey(const Key('report-deal-q1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('report-payment')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('report-note')), 'Not paid');
      await t.ensureVisible(find.byKey(const Key('report-send')));
      await t.tap(find.byKey(const Key('report-send')));
      await t.pumpAndSettle();
      final open = await trust.adminReports();
      expect(open.single.reason, 'payment');

      await _open(t, _state(_admin, trust: trust), const AdminReportsScreen());
      await t.tap(find.byKey(Key('rep-close-${open.single.id}')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('report-admin-note')), 'Called');
      await t.tap(find.byKey(const Key('report-close-yes')));
      await t.pumpAndSettle();
      expect(await trust.adminReports(), isEmpty);
      expect(
        (await trust.adminReports(open: false)).single.adminNote,
        'Called',
      );
    });
  });

  group('officer and admin', () {
    testWidgets('officer sees area counts without names', (t) async {
      _phone(t);
      final s = _state(_officer);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      expect(find.byType(OfficerHome), findsOneWidget);
      await t.tap(find.byKey(const Key('officer-office')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('officer-office-field')),
        'Krishi Bhavan, Kumily',
      );
      await t.tap(find.byKey(const Key('officer-office-save')));
      await t.pumpAndSettle();
      expect(find.text('Krishi Bhavan, Kumily'), findsOneWidget);
      await t.tap(find.byKey(const Key('officer-areas')));
      await t.pumpAndSettle();
      expect(find.text('Kumily'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      await t.tap(find.byKey(const Key('area-days-7')));
      await t.pumpAndSettle();
      expect(find.text('Kumily'), findsOneWidget);
    });

    testWidgets('admin home shows activity numbers', (t) async {
      _phone(t);
      final s = _state(_admin);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('admin-activity')), findsOneWidget);
      expect(find.byKey(const Key('act-new_today')), findsOneWidget);
      expect(adminExtraStats.length, 15);
    });

    test('AdminStats reads the new numbers', () {
      final st = AdminStats.fromJson({
        'roles': {'planter': 3, 'b2b': 1, 'officer': 1},
        'new_today': 2,
        'deal_value_30d': 125000.5,
      });
      expect(st.byRole[UserRole.b2b], 1);
      expect(st.byRole[UserRole.officer], 1);
      expect(st.extra['new_today'], 2);
      expect(st.extra['deal_value_30d'], 125000.5);
      expect(st.extra.containsKey('paid'), isFalse);
    });
  });
}
