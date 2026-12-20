import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/account/extras.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/auction/auction.dart';
import 'package:highrange_agri/guide/articles.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/market/models.dart';
import 'package:highrange_agri/screens/account/extras_screens.dart';
import 'package:highrange_agri/screens/auction/auction_screen.dart';
import 'package:highrange_agri/screens/guide/articles_screen.dart';
import 'package:highrange_agri/screens/support/support_screens.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/support/support.dart';
import 'package:highrange_agri/util/wa_format.dart';
import 'package:highrange_agri/workforce/speaker.dart';
import 'package:material_ui/material_ui.dart';

const _planter = Profile(
  id: 'aaaa1111-2222-3333-4444-555555555555',
  name: 'Mathew',
  phone: '+919000000011',
  role: UserRole.planter,
  lang: 'en',
);
const _dealer = Profile(
  id: 'bbbb1111-2222-3333-4444-555555555555',
  name: 'Spice Traders',
  phone: '+919000000022',
  role: UserRole.buyer,
  lang: 'en',
);
const _admin = Profile(
  id: 'cccc1111-2222-3333-4444-555555555555',
  name: 'Jinu',
  phone: '+919000000002',
  role: UserRole.admin,
  lang: 'en',
);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

AppState _state(
  Profile p, {
  ExtrasRepository? extras,
  SupportRepository? support,
  Speaker? speaker,
  AuctionRepository? auction,
  DateTime Function()? clock,
}) =>
    AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        isDemo: true,
        extras: extras,
        support: support,
        speaker: speaker,
        auction: auction,
        clock: clock,
      )
      ..setLanguage(AppLang.en)
      ..setProfile(p);

Future<void> _open(WidgetTester t, AppState s, Widget screen) async {
  // A fresh tree, so no screen state is carried over between users.
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(
    AppScope(
      state: s,
      child: MaterialApp(home: screen),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('GST', () {
    test('GSTIN check digit, state code and shape', () {
      expect(gstinValid('27AAPFU0939F1ZV'), isTrue);
      expect(gstinValid('27aapfu0939f1zv'), isTrue); // lower case is fine
      expect(gstinValid('27AAPFU0939F1ZX'), isFalse); // wrong check digit
      expect(gstinValid('40AAPFU0939F1ZV'), isFalse); // no state 40
      expect(gstinValid('27AAPFU0939F1Z'), isFalse); // too short
      expect(needsGst(UserRole.buyer), isTrue);
      expect(needsGst(UserRole.planter), isFalse);
    });

    testWidgets('dealer adds GST, admin approves it', (t) async {
      _phone(t);
      final extras = DemoExtrasRepository();
      final s = _state(_dealer, extras: extras);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      // The dealer home asks for the GST number.
      expect(find.byKey(const Key('gst-banner')), findsOneWidget);
      await t.tap(find.byKey(const Key('gst-banner')));
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('gst-number')), '27AAPFU0939F1ZX');
      await t.tap(find.byKey(const Key('gst-submit')));
      await t.pumpAndSettle();
      expect(find.text(tr('gst.err.gst_invalid', AppLang.en)), findsOneWidget);
      ScaffoldMessenger.of(t.element(find.byType(Scaffold).last))
          .hideCurrentSnackBar();
      await t.pumpAndSettle();

      await t.enterText(find.byKey(const Key('gst-number')), '27AAPFU0939F1ZV');
      await t.enterText(find.byKey(const Key('gst-name')), 'Spice Traders');
      await t.tap(find.byKey(const Key('gst-submit')));
      await t.pumpAndSettle();
      expect(find.text(tr('gst.status.pending', AppLang.en)), findsOneWidget);
      expect((await extras.myGst(_dealer)).canTrade, isTrue);

      // A second account cannot use the same number.
      expect(
        () => extras.submitGst(_planter, '27AAPFU0939F1ZV', ''),
        throwsA(isA<ExtrasException>()),
      );

      // Admin approves on the GST check screen.
      final a = _state(_admin, extras: extras);
      await _open(t, a, const AdminGstScreen());
      expect(find.byKey(Key('gst-row-${_dealer.id}')), findsOneWidget);
      await t.tap(find.byKey(Key('gst-ok-${_dealer.id}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('gst-decide-yes')));
      await t.pumpAndSettle();
      expect(find.byKey(Key('gst-row-${_dealer.id}')), findsNothing);
      expect((await extras.myGst(_dealer)).status, GstStatus.verified);
    });
  });

  group('planter view', () {
    testWidgets('a dealer opens the planter screens and comes back', (t) async {
      _phone(t);
      final s = _state(_dealer);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('feature-buyerLots')), findsOneWidget);
      await t.tap(find.byKey(const Key('planter-view-open')));
      await t.pumpAndSettle();
      expect(s.planterView, isTrue);
      expect(find.byKey(const Key('planter-view-back')), findsOneWidget);
      expect(find.byKey(const Key('feature-buyerLots')), findsNothing);
      await t.tap(find.byKey(const Key('planter-view-back')));
      await t.pumpAndSettle();
      expect(s.planterView, isFalse);
      expect(find.byKey(const Key('feature-buyerLots')), findsOneWidget);
    });

    test('planters and workers cannot switch', () {
      final s = _state(_planter)..setPlanterView(true);
      expect(s.canUsePlanterView, isFalse);
      expect(s.planterView, isFalse);
    });

    test('a dealer cannot quote on a lot they posted themselves', () async {
      final m = DemoMarketRepository();
      final lots = await m.openLots();
      final mine = lots.first;
      final own = Profile(
        id: mine.planterId,
        name: 'x',
        phone: '+91',
        role: UserRole.buyer,
        lang: 'en',
      );
      expect(
        () => m.submitQuote(
          QuoteDraft(
            lotId: mine.id,
            pricePerKg: 2500,
            quantityKg: 10,
            pickupDate: DateTime(2026, 12, 21),
            validUntil: DateTime(2026, 12, 22),
          ),
          own,
        ),
        throwsA(predicate((Object e) => mapDbError(e) is ExtrasException)),
      );
    });
  });

  group('notification settings', () {
    testWidgets('planter turns off store messages', (t) async {
      _phone(t);
      final extras = DemoExtrasRepository();
      final s = _state(_planter, extras: extras);
      await _open(t, s, const NotifySettingsScreen());
      // Planters do not see the dealer-only "new lots" switch.
      expect(find.byKey(const Key('ns-lots')), findsNothing);
      await t.tap(find.byKey(const Key('ns-store')));
      await t.pumpAndSettle();
      expect((await extras.notifySettings(_planter)).muted, {'store'});
    });

    testWidgets('dealer sets a km limit for new-lot alerts', (t) async {
      _phone(t);
      final extras = DemoExtrasRepository();
      final s = _state(_dealer, extras: extras);
      await _open(t, s, const NotifySettingsScreen());
      await t.scrollUntilVisible(
        find.byKey(const Key('ns-km-50')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('ns-km-50')));
      await t.pumpAndSettle();
      expect((await extras.notifySettings(_dealer)).lotAlertKm, 50);
      await t.tap(find.byKey(const Key('ns-km-any')));
      await t.pumpAndSettle();
      expect((await extras.notifySettings(_dealer)).lotAlertKm, isNull);
    });
  });

  group('refer a friend', () {
    testWidgets('share the code; a friend claims it once', (t) async {
      _phone(t);
      final extras = DemoExtrasRepository();
      final shared = <String>[];
      final old = shareText;
      shareText = (text) async => shared.add(text);
      addTearDown(() => shareText = old);

      final s = _state(_planter, extras: extras);
      await _open(t, s, const ReferScreen());
      expect(find.text('AAAA1111'), findsOneWidget);
      await t.tap(find.byKey(const Key('ref-share')));
      await t.pumpAndSettle();
      expect(shared.single, contains('AAAA1111'));

      final friend = _state(_dealer, extras: extras);
      await _open(t, friend, const ReferScreen());
      await t.enterText(find.byKey(const Key('ref-friend-code')), 'aaaa1111');
      await t.tap(find.byKey(const Key('ref-claim')));
      await t.pumpAndSettle();
      expect(find.textContaining('Mathew got 30 free days'), findsOneWidget);
      // The box is gone once a code is used.
      expect(find.byKey(const Key('ref-friend-code')), findsNothing);
      expect(
        () => extras.claimReferral(_dealer, 'AAAA1111'),
        throwsA(isA<ExtrasException>()),
      );
      final mine = await extras.myReferrals(_planter);
      expect((mine.count, mine.days), (1, 30));
    });
  });

  group('support chat', () {
    testWidgets('user writes, admin answers, user reads it', (t) async {
      _phone(t);
      final support = DemoSupportRepository();
      final u = _state(_planter, support: support);
      await _open(t, u, const SupportChatScreen());
      expect(find.byKey(const Key('sup-empty')), findsOneWidget);
      await t.enterText(find.byKey(const Key('sup-text')), 'OTP not coming');
      await t.tap(find.byKey(const Key('sup-send')));
      await t.pumpAndSettle();
      expect(find.text('OTP not coming'), findsOneWidget);

      final a = _state(_admin, support: support);
      await _open(t, a, const AdminSupportScreen());
      expect(find.byKey(Key('sup-thread-${_planter.id}')), findsOneWidget);
      expect(find.text('1'), findsOneWidget); // unread badge
      await t.tap(find.byKey(Key('sup-thread-${_planter.id}')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('sup-text')), 'Try again now');
      await t.tap(find.byKey(const Key('sup-send')));
      await t.pumpAndSettle();
      expect(await support.unread(_planter), 1);

      await _open(t, u, const SupportChatScreen());
      expect(find.text('Try again now'), findsOneWidget);
      expect(find.text(tr('sup.team', AppLang.en)), findsOneWidget);
      expect(await support.unread(_planter), 0);
    });

    test('only admins can answer someone else', () async {
      final support = DemoSupportRepository();
      expect(
        () => support.send(_dealer, 'hi', userId: _planter.id),
        throwsStateError,
      );
    });
  });

  group('dealers near me', () {
    testWidgets('the km chips filter the list', (t) async {
      _phone(t);
      final s = _state(_planter);
      await _open(t, s, const NearbyDealersScreen());
      expect(find.byKey(const Key('dealer-d3')), findsOneWidget);
      await t.tap(find.byKey(const Key('km-10')));
      await t.pumpAndSettle();
      expect(s.radiusKm, 10);
      expect(find.byKey(const Key('dealer-d1')), findsOneWidget);
      expect(find.byKey(const Key('dealer-d2')), findsNothing);
      expect(find.byKey(const Key('dealer-d3')), findsNothing);
    });
  });

  group('price date and read aloud', () {
    testWidgets('an old auction result is marked', (t) async {
      _phone(t);
      final today = DateTime(2026, 12, 20, 10);
      final s = _state(_planter, clock: () => today);
      await _open(
        t,
        s,
        Scaffold(
          body: Column(
            children: [
              AuctionDayLine(day: DateTime(2026, 12, 17)),
              AuctionDayLine(day: DateTime(2026, 12, 19)),
            ],
          ),
        ),
      );
      expect(find.textContaining('no newer result yet'), findsOneWidget);
      expect(find.textContaining('Auction of'), findsNWidgets(2));
    });

    testWidgets('expert articles can be read aloud', (t) async {
      _phone(t);
      final speaker = SilentSpeaker();
      final s = _state(_planter, speaker: speaker);
      await _open(t, s, ArticleScreen(article: expertArticles.first));
      await t.tap(find.byKey(const Key('speak-article')));
      await t.pumpAndSettle();
      expect(speaker.spoken, hasLength(1));
      expect(speaker.spoken.single.$1, isNot(contains('## ')));
    });
  });

  test('WhatsApp messages share one look', () {
    final text = waCard(
      title: 'Kumily Dryer',
      subtitle: 'Receipt #3',
      rows: ['Green kg: 400'],
      total: 'Labour: ₹4,800',
    );
    expect(text, startsWith('🌿 *Kumily Dryer*'));
    expect(text, contains('▪️ Green kg: 400'));
    expect(text, contains('*Labour: ₹4,800*'));
    expect(text, endsWith('_Ela-Care · Farm Manager_'));
    expect(text, isNot(contains('http')));
  });
}
