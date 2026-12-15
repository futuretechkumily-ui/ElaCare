import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/soil/soil.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('pH bands depend on the crop', () {
    expect(phBand(4.2, Crop.cardamom), PhBand.veryAcidic);
    expect(phBand(5.2, Crop.cardamom), PhBand.good);
    expect(phBand(5.2, Crop.pepper), PhBand.acidic);
    expect(phBand(7.0, Crop.pepper), PhBand.high);
  });

  test('nutrient ratings', () {
    expect(rateOrganicCarbon(0.5), Rating.low);
    expect(rateOrganicCarbon(1.0), Rating.medium);
    expect(rateOrganicCarbon(2.0), Rating.high);
    expect(ratePhosphorus(8), Rating.low);
    expect(ratePhosphorus(30), Rating.high);
    expect(ratePotassium(100), Rating.low);
    expect(ratePotassium(200), Rating.medium);
  });

  test('every advice key exists in all languages', () {
    final keys = <String>{
      for (final b in PhBand.values) 'ph.${b.name}',
      for (final r in Rating.values) ...[
        'rating.${r.name}',
        'soil.adv.oc.${r.name}',
        'soil.adv.p.${r.name}',
        'soil.adv.k.${r.name}',
      ],
      'soil.adv.phVeryAcidic',
      'soil.adv.phAcidic',
      'soil.adv.phGood',
      'soil.adv.phHigh',
    };
    for (final k in keys) {
      for (final l in AppLang.values) {
        expect(tr(k, l), isNot(k), reason: '$k ${l.name}');
      }
    }
  });

  test('advice covers only the values given', () {
    final a = soilAdvice(
      SoilTest(
        id: '',
        testedOn: DateTime(2026),
        crop: Crop.pepper,
        ph: 4.9,
        potassium: 90,
      ),
    );
    expect(a.map((x) => x.key), ['soil.adv.phAcidic', 'soil.adv.k.low']);
    expect(a.every((x) => x.urgent), isTrue);
  });

  testWidgets('planter enters a report and gets advice with a lime link', (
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
          ..setProfile(
            const Profile(
              id: 'p',
              name: 'Joseph',
              phone: '+91',
              role: UserRole.planter,
              lang: 'en',
            ),
          );
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('feature-soil')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('feature-soil')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feature-soil')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('soil-seed')), findsOneWidget);

    await tester.tap(find.byKey(const Key('soil-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('soil-ph')), '4.3');
    await tester.enterText(find.byKey(const Key('soil-oc')), '0.6');
    await tester.enterText(find.byKey(const Key('soil-k')), '300');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('soil-save')));
    await tester.tap(find.byKey(const Key('soil-save')));
    await tester.pumpAndSettle();

    expect(find.text('Very acidic'), findsOneWidget);
    expect(find.byKey(const Key('advice-oc')), findsOneWidget);
    expect(find.byKey(const Key('advice-p')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('find-lime')));
    await tester.tap(find.byKey(const Key('find-lime')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dolomite'), findsWidgets);
    expect((await state.soil.list('p')).length, 2);
  });
}
