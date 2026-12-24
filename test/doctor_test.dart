import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/doctor/advisory_cases.dart';
import 'package:highrange_agri/doctor/diseases.dart';
import 'package:highrange_agri/inputs/inputs_repository.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('every disease has name, signs and action in all four languages', () {
    for (final d in diseases) {
      for (final m in [d.name, d.signs, d.action]) {
        expect(m.keys.toSet().containsAll(coreLangs), isTrue, reason: d.id);
      }
    }
  });

  test('every recommended chemical is found in the input catalog', () {
    for (final d in diseases) {
      for (final c in d.chemicals) {
        expect(
          demoChemicals.any((x) => x.matches(c)),
          isTrue,
          reason: '${d.id}: $c',
        );
      }
    }
  });

  test('symptom checker ranks the best match first', () {
    final r = checkSymptoms(Crop.cardamom, PlantPart.capsule, {
      Symptom.rotting,
    });
    expect(r.first.id, 'cd_capsule_rot');
    final pepper = checkSymptoms(Crop.pepper, null, {
      Symptom.wilting,
      Symptom.rotting,
    });
    expect(pepper.first.id, 'pp_quick_wilt');
    expect(
      checkSymptoms(Crop.pepper, PlantPart.capsule, {Symptom.mosaic}),
      isEmpty,
    );
  });

  test('advisory case is stored per planter', () async {
    final repo = DemoAdvisoryRepository();
    await repo.submit('p1', Crop.pepper, PlantPart.leaf, 'black spots', [
      Uint8List(3),
    ]);
    expect((await repo.myCases('p1')).single.status, CaseStatus.open);
    expect(await repo.myCases('p2'), isEmpty);
  });

  testWidgets('symptom checker leads to medicine prices', (tester) async {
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

    await tester.tap(find.byKey(const Key('feature-doctor')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('part-capsule')),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('part-capsule')));
    await tester.ensureVisible(find.byKey(const Key('symptom-rotting')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('symptom-rotting')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('disease-cd_capsule_rot')),
      200,
      scrollable: find
          .ancestor(
            of: find.byKey(const Key('part-capsule')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Capsule rot (Azhukal)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('disease-cd_capsule_rot')));
    await tester.pumpAndSettle();
    expect(find.text('What to do'), findsOneWidget);

    // Tapping a guide photo opens it full screen; swipe moves to the next.
    await tester.tap(find.byKey(const Key('photo-cd_capsule_rot-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photo-viewer')), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsWidgets);
    expect(find.text('1 / 7'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('photo-viewer-0')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 7'), findsOneWidget);
    await tester.tap(find.byKey(const Key('photo-viewer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photo-viewer')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('medicine-Copper Oxychloride 50% WP')),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.ensureVisible(
      find.byKey(const Key('medicine-Copper Oxychloride 50% WP')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('medicine-Copper Oxychloride 50% WP')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lowest price'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('tab-ask')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab-ask')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('send-case')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send-case')));
    await tester.pumpAndSettle();
    expect(find.text('Add at least one photo'), findsOneWidget);
  });
}
