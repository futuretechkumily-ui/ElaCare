import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/doctor/diseases.dart';
import 'package:highrange_agri/doctor/plant_protection_code.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/doctor/crop_doctor_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/worksheet/worksheet.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Code products are found by the names used in the guide', () {
    expect(ppcProductFor('Copper Oxychloride 50% WP')?.waitDays, 21);
    expect(ppcProductFor('Quinalphos 25% EC')?.dose?.label, contains('1.2'));
    expect(ppcProductFor('Diafenthiuron 50% WP')?.waitDays, 7);
    expect(ppcProductFor('Monocrotophos')?.bannedInKerala, isTrue);
    expect(ppcProductFor('something else'), isNull);
  });

  test('safe-to-pick uses the longest waiting period', () {
    final d = safeToPickFrom(DateTime(2026, 12, 1), [
      'Quinalphos 25% EC',
      'Copper Oxychloride 50% WP',
    ]);
    expect(d, DateTime(2026, 12, 31));
    expect(safeToPickFrom(DateTime(2026, 12, 1), ['Trichoderma']), isNull);
  });

  test('picking wait shows only while a spray still blocks picking', () {
    final spray = WorkDay(
      id: 's',
      day: DateTime(2026, 12, 1),
      type: WorkType.spraying,
      workers: const ['A'],
      products: const ['Diafenthiuron 50% WP'],
    );
    expect(
      pickingWait([spray], DateTime(2026, 12, 5))?.safeFrom,
      DateTime(2026, 12, 8),
    );
    expect(pickingWait([spray], DateTime(2026, 12, 8)), isNull);
  });

  test('banned products are not recommended anywhere', () {
    for (final d in diseases) {
      for (final c in d.chemicals) {
        expect(
          ppcProductFor(c)?.bannedInKerala ?? false,
          isFalse,
          reason: '${d.id}: $c',
        );
      }
    }
  });

  test('every disease photo asset exists and seasons are valid', () {
    for (final d in diseases) {
      for (final p in d.photoAssets) {
        expect(File(p).existsSync(), isTrue, reason: p);
      }
      for (final m in d.months) {
        expect(m, inInclusiveRange(1, 12));
      }
    }
    expect(diseases.where((d) => d.crop == Crop.cardamom).length, 25);
  });

  test('ppc rules have all four languages', () {
    for (final r in [...ppcRules, ...expertRules]) {
      expect(r.keys.toSet().containsAll(coreLangs), isTrue);
    }
  });

  testWidgets('guide shows this month, the Code page and doses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    guideClock = () => DateTime(2026, 6, 10);
    addTearDown(() => guideClock = null);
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
    await tester.ensureVisible(find.byKey(const Key('tab-guide')));
    await tester.tap(find.byKey(const Key('tab-guide')));
    await tester.pumpAndSettle();
    expect(find.text(tr('ppc.thisMonth', AppLang.en)), findsOneWidget);

    await tester.tap(find.byKey(const Key('ppc-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dose-coc')), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('disease-cd_thrips')),
      200,
      scrollable: find
          .ancestor(
            of: find.byKey(const Key('ppc-open')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.byKey(const Key('disease-cd_thrips')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('disease-cd_thrips')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photos-cd_thrips')), findsOneWidget);
    expect(find.byKey(const Key('disease-season')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('wait-quinalphos')),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(
      find.text(tr('ppc.wait', AppLang.en).replaceAll('{n}', '30')),
      findsOneWidget,
    );
  });
}
