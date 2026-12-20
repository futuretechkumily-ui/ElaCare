import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/market/models.dart';
import 'package:highrange_agri/offline/offline.dart';
import 'package:highrange_agri/screens/account/account_screen.dart';
import 'package:highrange_agri/screens/home/role_home.dart';
import 'package:highrange_agri/screens/home/walkthrough_screen.dart';
import 'package:highrange_agri/screens/market/lot_widgets.dart';
import 'package:highrange_agri/screens/market/sell_lot_screen.dart';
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

final _today = DateTime(2026, 12, 21, 9);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

AppState _state(Profile p, {MarketRepository? market, KeyValueStore? prefs}) =>
    AppState(
        auth: DemoAuthService(),
        market: market ?? DemoMarketRepository(),
        isDemo: true,
        prefs: prefs,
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

void main() {
  group('first-run tour', () {
    test('every role has 3 pages in all 4 languages', () {
      for (final role in UserRole.values) {
        expect(walkIcons[role], hasLength(3), reason: role.name);
        for (var i = 1; i <= 3; i++) {
          for (final part in ['t', 'b']) {
            final e = stringEntry(walkKey(role, i, part));
            expect(e, isNotNull, reason: walkKey(role, i, part));
            for (final l in coreLangs) {
              expect(e![l], isNotEmpty, reason: '${walkKey(role, i, part)} $l');
            }
          }
        }
      }
    });

    test('tests and phones without saved settings never show it', () {
      final s = _state(_p('b-1', UserRole.buyer));
      expect(s.needsWalkthrough(UserRole.buyer), isFalse);
    });

    testWidgets('shows once, Next through 3 pages, then the home', (t) async {
      _phone(t);
      final prefs = MemoryStore();
      final s = _state(_p('b-1', UserRole.buyer), prefs: prefs);
      await s.loadPrefs();
      expect(s.needsWalkthrough(UserRole.buyer), isTrue);
      await _open(t, s, const RoleHome());

      expect(find.byType(WalkthroughScreen), findsOneWidget);
      expect(find.text('Lots near you'), findsWidgets);
      await t.tap(find.byKey(const Key('walk-next')));
      await t.pumpAndSettle();
      expect(find.text('Send a quote'), findsOneWidget);
      await t.tap(find.byKey(const Key('walk-next')));
      await t.pumpAndSettle();
      expect(find.text('GST check'), findsOneWidget);
      expect(find.text("Let's start"), findsOneWidget);
      await t.tap(find.byKey(const Key('walk-next')));
      await t.pumpAndSettle();

      expect(find.byType(WalkthroughScreen), findsNothing);
      expect(find.byKey(const Key('feature-buyerLots')), findsOneWidget);
      expect(
        prefs.data['elacare.walk_seen'] ?? prefs.data['walk_seen'],
        'buyer',
      );

      // A new app start reads it back and skips the tour.
      final again = _state(_p('b-1', UserRole.buyer), prefs: prefs);
      await again.loadPrefs();
      expect(again.needsWalkthrough(UserRole.buyer), isFalse);
      // Another role on the same phone still gets its own tour.
      expect(again.needsWalkthrough(UserRole.planter), isTrue);
    });

    testWidgets('Skip closes it; My account shows it again', (t) async {
      _phone(t);
      final prefs = MemoryStore();
      final s = _state(_p('w-1', UserRole.worker), prefs: prefs);
      await s.loadPrefs();
      await _open(t, s, const RoleHome());
      expect(find.text('Find work'), findsOneWidget);
      await t.tap(find.byKey(const Key('walk-skip')));
      await t.pumpAndSettle();
      expect(find.byType(WalkthroughScreen), findsNothing);
      expect(s.needsWalkthrough(UserRole.worker), isFalse);

      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        AppScope(
          state: s,
          child: MaterialApp(
            home: const RoleHome(),
            routes: {'/account': (_) => const AccountScreen()},
          ),
        ),
      );
      await t.pumpAndSettle();
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      nav.pushNamed('/account');
      await t.pumpAndSettle();
      final tile = find.byKey(const Key('account-tour'));
      await t.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(tile);
      await t.pumpAndSettle();
      expect(find.byType(AccountScreen), findsNothing);
      expect(find.byType(WalkthroughScreen), findsOneWidget);
      expect(find.text('Find work'), findsOneWidget);
    });
  });

  group('pepper lots', () {
    test('grades, litre weight and moisture follow the crop', () {
      expect(gradesFor(lotCropPepper).first, 'Pepper ungarbled');
      expect(gradesFor(lotCropCardamom), sizeGrades);
      expect(literWeightFor(lotCropPepper, 'Pepper ungarbled'), 550);
      expect(moistureFor(lotCropPepper), 11);
      expect(moistureFor(lotCropCardamom), 10);
    });

    testWidgets('planter posts a pepper lot', (t) async {
      _phone(t);
      final market = DemoMarketRepository(seed: false);
      final planter = _p('planter-1', UserRole.planter);
      final s = _state(planter, market: market);
      await _open(t, s, const SellLotScreen());

      String field(String k) =>
          t.widget<TextFormField>(find.byKey(Key(k))).controller!.text;
      expect(field('lw'), '410');
      await t.tap(find.byKey(const Key('sell-crop-pepper')));
      await t.pumpAndSettle();
      expect(field('lw'), '550');
      expect(field('moisture'), '11');
      expect(find.text('Pepper ungarbled'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing); // no colour for pepper

      await t.enterText(find.byKey(const Key('qty')), '300');
      await t.enterText(find.byKey(const Key('asking')), '650');
      await t.enterText(find.byKey(const Key('place')), 'Pampadumpara');
      final post = find.byKey(const Key('post-lot'));
      await t.ensureVisible(post);
      await t.tap(post);
      await t.pumpAndSettle();

      final lot = (await market.myLots(planter.id)).single;
      expect(lot.crop, lotCropPepper);
      expect(lot.isPepper, isTrue);
      expect(lot.sizeGrade, 'Pepper ungarbled');
      expect(lot.literWeight, 550);
      expect(
        lotQuality(lot, s),
        'Black pepper · Pepper ungarbled · 550 g/L · 11%',
      );
    });
  });
}
