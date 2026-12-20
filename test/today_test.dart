import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/doctor/photo_diagnosis.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/market/models.dart';
import 'package:highrange_agri/offline/offline.dart';
import 'package:highrange_agri/security/app_lock.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/session.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const _planter = Profile(
  id: 'p1',
  name: 'Joseph',
  phone: '+919447012345',
  role: UserRole.planter,
  lang: 'ml',
);
const _buyer = Profile(
  id: 'b1',
  name: 'Malanadu Spices',
  phone: '+919447000000',
  role: UserRole.buyer,
  lang: 'en',
);

/// A saved login (like Supabase keeps on the phone).
class _SavedLogin extends DemoAuthService {
  _SavedLogin(this.profile, {this.offline = false});
  final Profile profile;
  final bool offline;
  @override
  bool get hasSession => true;
  @override
  Future<Profile?> loadProfile() async =>
      offline ? throw Exception('no network') : profile;
}

/// 1x1 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

Future<AppState> _pump(
  WidgetTester tester,
  Profile p, {
  MarketRepository? market,
  AppLock? lock,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  final state =
      AppState(
          auth: DemoAuthService(),
          market: market ?? DemoMarketRepository(),
          lock: lock,
          isDemo: true,
        )
        ..setLanguage(AppLang.en)
        ..setProfile(p);
  await tester.pumpWidget(HighRangeApp(state: state));
  await tester.pumpAndSettle();
  return state;
}

void main() {
  group('stay signed in', () {
    test('a saved login opens the app without OTP', () async {
      final store = MemoryStore();
      final state = AppState(
        auth: _SavedLogin(_planter),
        market: DemoMarketRepository(),
        isDemo: true,
      );
      await restoreSession(state, store);
      expect(state.profile?.id, 'p1');
      expect(state.lang, AppLang.ml);
      // Saved for an offline start next time.
      await Future<void>.delayed(Duration.zero);
      expect(await store.read('profile'), contains('Joseph'));
    });

    test('offline start uses the last saved profile', () async {
      final store = MemoryStore()
        ..data['profile'] = jsonEncode(_planter.toJson())
        ..data['lang'] = 'en';
      final state = AppState(
        auth: _SavedLogin(_planter, offline: true),
        market: DemoMarketRepository(),
        isDemo: true,
      );
      await restoreSession(state, store);
      expect(state.profile?.name, 'Joseph');
      expect(state.lang, AppLang.en);
    });

    test('no saved login: login screen as before', () async {
      final state = AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        isDemo: true,
      );
      await restoreSession(state, MemoryStore());
      expect(state.profile, isNull);
    });
  });

  testWidgets('OTP screen: change number and resend timer', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
    )..setLanguage(AppLang.en);
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phone')), '9447012345');
    await tester.tap(find.byKey(const Key('get-otp')));
    await tester.pump();
    expect(find.byKey(const Key('resend-wait')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('otp')), '111111');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pump();
    expect(find.text('Wrong OTP'), findsOneWidget);
    await tester.pump(const Duration(seconds: 31));
    expect(find.byKey(const Key('resend-otp')), findsOneWidget);
    await tester.tap(find.byKey(const Key('change-number')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('phone')), findsOneWidget);
    expect(find.byKey(const Key('otp')), findsNothing);
  });

  testWidgets('buyer opens a lot photo full screen', (tester) async {
    final market = DemoMarketRepository(seed: false);
    final lot = await market.createLot(
      LotDraft(
        quantityKg: 100,
        sizeGrade: 'Cardamom bulk',
        colour: 'dark_green',
        place: 'Kumily',
        photos: [_png, _png],
      ),
      _planter,
    );
    await _pump(tester, _buyer, market: market);
    await tester.tap(find.byKey(const Key('feature-buyerLots')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('lot-photo-${lot.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photo-viewer')), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('buyer history shows the price a lot sold for, no names', (
    tester,
  ) async {
    final market = DemoMarketRepository(seed: false);
    final lot = await market.createLot(
      const LotDraft(
        quantityKg: 250,
        sizeGrade: 'Cardamom bulk',
        colour: 'dark_green',
        place: 'Kumily',
        askingPrice: 2400,
      ),
      _planter,
    );
    final mine = await market.submitQuote(
      QuoteDraft(
        lotId: lot.id,
        pricePerKg: 2400,
        quantityKg: 250,
        pickupDate: DateTime.now(),
        validUntil: DateTime.now().add(const Duration(days: 1)),
      ),
      _buyer,
    );
    final best = (await market.quotesForLot(lot.id))
        .reduce((a, b) => a.pricePerKg > b.pricePerKg ? a : b);
    await market.acceptQuote(best);

    await _pump(tester, _buyer, market: market);
    await tester.tap(find.byKey(const Key('feature-myQuotes')));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('sold-price-${mine.id}')), findsOneWidget);
    expect(find.textContaining('₹2,410/kg'), findsWidgets); // sold price
    expect(find.textContaining(best.buyerName), findsNothing);
    expect(find.textContaining('Joseph'), findsNothing);
  });

  test('AI photo check stops at the daily limit', () async {
    final ai = DemoDiagnosisService(dailyLimit: 1);
    Future<void> scan({bool follow = false}) => ai.diagnose(
      crop: Crop.cardamom,
      photos: DiagnosisPhotos([_png], follow ? {PhotoView.leafTop: _png} : {}),
      lang: AppLang.en,
    );
    expect((await ai.quota())!.left, 1);
    await scan();
    expect((await ai.quota())!.left, 0);
    await scan(follow: true); // the re-check with extra photos is free
    expect(() => scan(), throwsA(isA<ScanLimitException>()));
  });

  testWidgets('app lock: PIN unlocks, wrong PIN does not', (tester) async {
    final lock = AppLock();
    await lock.enable('1234');
    final state = await _pump(tester, _planter, lock: lock);
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    lock.lock();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lock-screen')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('lock-pin')), '9999');
    await tester.pump();
    expect(find.text('Wrong PIN'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('lock-pin')), '1234');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lock-screen')), findsNothing);
    expect(state.profile, isNotNull);

    // Forgot PIN: log out, lock off.
    lock.lock();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lock-forgot')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lock-forgot-yes')));
    await tester.pumpAndSettle();
    expect(state.profile, isNull);
    expect(lock.enabled, isFalse);
  });

  test('app lock relocks only after 5 minutes away', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    var now = DateTime(2026, 12, 17, 10);
    final lock = AppLock(clock: () => now);
    await lock.enable('1234');
    lock.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 2));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.locked, isFalse);
    lock.didChangeAppLifecycleState(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 6));
    lock.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(lock.locked, isTrue);
  });

  testWidgets('account screen turns the lock on with a PIN', (tester) async {
    final lock = AppLock();
    await _pump(tester, _planter, lock: lock);
    await tester.tap(find.byKey(const Key('account')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('app-lock')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app-lock')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('lock-new-pin')), '4321');
    await tester.enterText(find.byKey(const Key('lock-repeat-pin')), '4320');
    await tester.tap(find.byKey(const Key('lock-save')));
    await tester.pumpAndSettle();
    expect(find.text('The PINs do not match'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('lock-repeat-pin')), '4321');
    await tester.tap(find.byKey(const Key('lock-save')));
    await tester.pumpAndSettle();
    expect(lock.enabled, isTrue);
    expect(lock.unlockWithPin('4321'), isTrue);
  });
}
