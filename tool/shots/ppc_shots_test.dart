// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders Plant Protection Code screens to PNG for review. Run on demand:
//   flutter test tool/shots/ppc_shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/screens/doctor/crop_doctor_screen.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart'
    show Image, Key, Size, precacheImage, Scrollable, AxisDirection;

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _font('Roboto', [
      '/usr/share/fonts/truetype/freefont/FreeSans.ttf',
      '/usr/share/fonts/truetype/freefont/FreeSansBold.ttf',
    ]);
    await _font('MaterialIcons', [
      '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  Future<void> pump(WidgetTester t, UserRole? role) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
    )..setLanguage(AppLang.ml);
    if (role != null) {
      s.setProfile(
        Profile(
          id: 'me',
          name: 'Joseph',
          phone: '+919000000002',
          role: role,
          lang: 'ml',
        ),
      );
    }
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await t.runAsync(() => precacheImage(img.image, e));
    }
    await t.pumpAndSettle();
  }

  Future<void> shot(WidgetTester t, String name) => expectLater(
    find.byType(HighRangeApp),
    matchesGoldenFile('ppc/$name.png'),
  );

  Future<void> images(WidgetTester t) async {
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await t.runAsync(() => precacheImage(img.image, e));
    }
    await t.pumpAndSettle();
  }

  Future<void> openGuide(WidgetTester t) async {
    guideClock = () => DateTime(2026, 12, 16);
    addTearDown(() => guideClock = null);
    await pump(t, UserRole.planter);
    await t.tap(find.byKey(const Key('feature-doctor')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tab-guide')));
    await t.pumpAndSettle();
    await images(t);
  }

  testWidgets('guide', (t) async {
    await openGuide(t);
    await shot(t, '1-guide');
  });
  testWidgets('code page', (t) async {
    await openGuide(t);
    await t.tap(find.byKey(const Key('ppc-open')));
    await t.pumpAndSettle();
    await shot(t, '2-code');
    await t.scrollUntilVisible(
      find.byKey(const Key('ppc-expert')),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await t.pumpAndSettle();
    await shot(t, '3-code-rules');
  });
  testWidgets('thrips', (t) async {
    await openGuide(t);
    final k = find.byKey(const Key('disease-cd_thrips'));
    await t.scrollUntilVisible(
      k,
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await t.ensureVisible(k);
    await t.pumpAndSettle();
    await t.tap(k);
    await t.pumpAndSettle();
    await images(t);
    await shot(t, '4-thrips');
    await t.scrollUntilVisible(
      find.byKey(const Key('wait-quinalphos')),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await t.pumpAndSettle();
    await shot(t, '5-thrips-medicines');
  });
}
