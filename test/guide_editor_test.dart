import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/doctor/diseases.dart';
import 'package:highrange_agri/doctor/guide_overrides.dart';
import 'package:highrange_agri/doctor/plant_protection_code.dart';
import 'package:highrange_agri/guide/farm_guide.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/offline/offline.dart';
import 'package:highrange_agri/screens/doctor/crop_doctor_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

class _FailingRepo implements GuideRepository {
  @override
  Future<GuideOverrides> load() => throw Exception('offline');
  @override
  Future<void> saveDisease(DiseaseOverride o) => throw Exception('offline');
  @override
  Future<void> saveProduct(ProductOverride o) => throw Exception('offline');
}

Disease _d(String id) => diseases.firstWhere((d) => d.id == id);

AppState _state(UserRole role, AppLang lang) =>
    AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        isDemo: true,
      )
      ..setLanguage(lang)
      ..setProfile(
        Profile(
          id: 'me',
          name: 'Dr Test',
          phone: '+919000000001',
          role: role,
          lang: lang.code,
        ),
      );

void main() {
  tearDown(() => activeOverrides = GuideOverrides());

  test('an override written in Malayalam shows in every language', () {
    activeOverrides = GuideOverrides(
      diseases: {
        'cd_thrips': DiseaseOverride(
          id: 'cd_thrips',
          action: {AppLang.ml: 'പുതിയ നിർദേശം'},
          chemicals: ['Spinosad 45% SC'],
          months: [3],
          checked: true,
          at: DateTime(2026, 12, 16),
        ),
      },
    );
    final d = _d('cd_thrips');
    for (final l in AppLang.values) {
      expect(d.action[l], 'പുതിയ നിർദേശം');
    }
    // Signs were not touched.
    expect(d.signs[AppLang.en], contains('Scabby'));
    expect(d.chemicals, ['Spinosad 45% SC']);
    expect(d.months, [3]);
    expect(d.checkedAt, DateTime(2026, 12, 16));
    // Other entries keep the built-in text.
    expect(_d('cd_fusarium').checkedAt, isNull);
  });

  test('English text is used for languages the advisor skipped', () {
    activeOverrides = GuideOverrides(
      diseases: {
        'cd_thrips': const DiseaseOverride(
          id: 'cd_thrips',
          signs: {AppLang.ml: 'മലയാളം', AppLang.en: 'English'},
        ),
      },
    );
    final d = _d('cd_thrips');
    expect(d.signs[AppLang.ml], 'മലയാളം');
    expect(d.signs[AppLang.ta], 'English');
    expect(d.signs[AppLang.hi], 'English');
  });

  test('product dose and waiting days can be changed', () {
    activeOverrides = GuideOverrides(
      products: {
        'coc': ProductOverride(
          id: 'coc',
          dose: const Dose.perLitre(2.5, 'g'),
          waitDays: 30,
          at: DateTime(2026, 12, 16),
        ),
      },
    );
    final p = ppcProductFor('Copper Oxychloride 50% WP')!;
    expect(p.dose!.label, '2.5 g / 1 L');
    expect(p.waitDays, 30);
    expect(p.changedAt, isNotNull);
    expect(p.registered, isTrue);
  });

  test('json round trip', () {
    final g = GuideOverrides(
      diseases: {
        'cd_thrips': DiseaseOverride(
          id: 'cd_thrips',
          signs: {AppLang.ml: 'a'},
          months: [1, 2],
          checked: true,
          by: 'X',
          at: DateTime(2026, 12, 16),
        ),
      },
      products: {
        'coc': const ProductOverride(
          id: 'coc',
          dose: Dose.perLitre(3, 'g'),
          waitDays: 10,
          registered: false,
        ),
      },
    );
    final back = GuideOverrides.fromJson(
      (g.toJson() as Map).cast<String, dynamic>(),
    );
    expect(back.diseases['cd_thrips']!.signs, {AppLang.ml: 'a'});
    expect(back.diseases['cd_thrips']!.months, [1, 2]);
    expect(back.diseases['cd_thrips']!.checked, isTrue);
    expect(back.products['coc']!.dose!.amount, 3);
    expect(back.products['coc']!.registered, isFalse);
  });

  test('cached repository falls back to the saved copy offline', () async {
    final store = MemoryStore();
    final online = CachedGuideRepository(DemoGuideRepository(), store);
    await online.saveProduct(const ProductOverride(id: 'coc', waitDays: 40));
    activeOverrides = GuideOverrides();
    final offline = CachedGuideRepository(_FailingRepo(), store);
    await offline.load();
    expect(ppcProductFor('Copper Oxychloride 50% WP')!.waitDays, 40);
  });

  testWidgets('advisor corrects thrips and a planter sees it', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = _state(UserRole.advisor, AppLang.ml);
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('advisor-edit-guide')));
    await t.pumpAndSettle();
    final item = find.byKey(const Key('ge-disease-cd_thrips'));
    await t.scrollUntilVisible(
      item,
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await t.tap(item);
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('ge-action')),
      'അഡ്വൈസറുടെ പുതിയ മരുന്ന്',
    );
    final checked = find.byKey(const Key('ge-checked'));
    final list = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last;
    await t.scrollUntilVisible(checked, 200, scrollable: list);
    await t.pumpAndSettle();
    await t.tap(checked);
    final save = find.byKey(const Key('ge-save'));
    await t.scrollUntilVisible(save, 200, scrollable: list);
    await t.pumpAndSettle();
    await t.tap(save);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('ge-save')), findsNothing);
    expect(_d('cd_thrips').action[AppLang.en], 'അഡ്വൈസറുടെ പുതിയ മരുന്ന്');
    expect(_d('cd_thrips').checkedAt, isNotNull);

    // A planter opens the disease page.
    final planter = _state(UserRole.planter, AppLang.en);
    await t.pumpWidget(
      AppScope(
        state: planter,
        child: MaterialApp(
          home: DiseaseScreen(disease: _d('cd_thrips'), lat: 9.6, lon: 77.1),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('അഡ്വൈസറുടെ പുതിയ മരുന്ന്'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('അഡ്വൈസറുടെ പുതിയ മരുന്ന്'), findsOneWidget);
    expect(find.byKey(const Key('edit-disease')), findsNothing);
    await t.scrollUntilVisible(
      find.byKey(const Key('disease-checked')),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.byKey(const Key('disease-checked')), findsOneWidget);
  });

  testWidgets('admin changes a dose from the admin home', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = _state(UserRole.admin, AppLang.en);
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    final tile = find.byKey(const Key('admin-guide'));
    await t.scrollUntilVisible(
      tile,
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await t.ensureVisible(tile);
    await t.pumpAndSettle();
    await t.tap(tile);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('ge-product-coc')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('ge-dose')), '2.5');
    await t.enterText(find.byKey(const Key('ge-wait')), '30');
    await t.tap(find.byKey(const Key('ge-product-save')));
    await t.pumpAndSettle();
    final p = ppcProductFor('Copper Oxychloride 50% WP')!;
    expect(p.dose!.label, '2.5 g / 1 L');
    expect(p.waitDays, 30);
    expect(
      find.text(
        '2.5 g / 1 L · ${tr('ppc.wait', AppLang.en).replaceAll('{n}', '30')}',
      ),
      findsOneWidget,
    );
  });
}
