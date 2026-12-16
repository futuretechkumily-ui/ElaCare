import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/guide/farm_guide.dart';
import 'package:highrange_agri/inputs/inputs_repository.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('dose is per volume of water and scales to a drum', () {
    const d = Dose.perLitre(2, 'ml');
    expect(d.label, '2 ml / 1 L');
    expect(d.perDrum, '400 ml / 200 L');
    expect(const Dose.per200L(100, 'ml').forTank(100), 50);
  });

  test('stem borer has the seven expert options', () {
    final sb = guideProblems.firstWhere((p) => p.id == 'stem_borer');
    expect(sb.remedies, hasLength(7));
    expect(sb.remedies.first.partners, contains('Thiamethoxam 30% FS'));
    expect(sb.remedies.where((r) => r.partnersPending), hasLength(3));
    expect(
      sb.remedies.first.doses['Chlorantraniliprole 18.5% SC']!.perDrum,
      '30 ml / 200 L',
    );
  });

  test('every problem and string has all four languages', () {
    for (final p in guideProblems) {
      for (final l in AppLang.values) {
        expect(p.name[l], isNotNull, reason: '${p.id} ${l.name}');
      }
      if (p.group != null) {
        for (final l in AppLang.values) {
          expect(tr(p.group!, l), isNot(p.group));
        }
      }
    }
  });

  test('every stem borer chemical is in the store catalog', () {
    final sb = guideProblems.firstWhere((p) => p.id == 'stem_borer');
    for (final r in sb.remedies) {
      for (final c in r.chemicals) {
        expect(demoChemicals.any((x) => x.matches(c)), isTrue, reason: c);
      }
    }
  });

  testWidgets('planter opens stem borer and finds a store price', (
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
    await openGuide(tester);
    expect(find.text('Stem borer'), findsOneWidget);
    expect(find.text('7 remedy options'), findsOneWidget);
    await tester.tap(find.byKey(const Key('guide-stem_borer')));
    await tester.pumpAndSettle();
    // Past treatment is asked first.
    expect(find.byKey(const Key('guide-option-1')), findsNothing);
    await tester.tap(find.byKey(const Key('hist-insecticide')));
    await tester.tap(find.byKey(const Key('hist-spray-under7')));
    await tester.enterText(find.byKey(const Key('hist-drums')), '3');
    await tester.pump();
    await tester.tap(find.byKey(const Key('hist-continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hist-recent')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('guide-option-1')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('guide-option-1')), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const Key('guide-chem-Chlorantraniliprole 18.5% SC')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('guide-chem-Chlorantraniliprole 18.5% SC')),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('2,080').evaluate().isNotEmpty ||
          find.textContaining('2080').evaluate().isNotEmpty,
      isTrue,
    );
  });

  testWidgets('a problem without expert advice says so', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
          )
          ..setLanguage(AppLang.ml)
          ..setProfile(
            const Profile(
              id: 'p',
              name: 'Joseph',
              phone: '+91',
              role: UserRole.planter,
              lang: 'ml',
            ),
          );
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await openGuide(tester);
    await tester.tap(find.byKey(const Key('guide-tab-fungus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('guide-pythium')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('guide-pending')), findsOneWidget);
  });
}

Future<void> openGuide(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('feature-doctor')),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.byKey(const Key('feature-doctor')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('feature-doctor')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('guide-entry')));
  await tester.pumpAndSettle();
}
