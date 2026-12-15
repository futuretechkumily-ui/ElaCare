// Renders brand screens to PNG for review. Run on demand:
//   flutter test tool/shots/brand_shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart' show Image, precacheImage;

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

  Future<AppState> pump(
    WidgetTester t, {
    AppLang? lang,
    bool login = false,
  }) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
    );
    if (lang != null) s.setLanguage(lang);
    if (login) {
      s.setProfile(
        const Profile(
          id: 'p',
          name: 'Joseph',
          phone: '+91',
          role: UserRole.planter,
          lang: 'ml',
        ),
      );
    }
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    // Let the photo decode for real before the snapshot.
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await t.runAsync(() => precacheImage(img.image, e));
    }
    await t.pumpAndSettle();
    return s;
  }

  testWidgets('language', (t) async {
    await pump(t);
    await expectLater(
      find.byType(HighRangeApp),
      matchesGoldenFile('1-language.png'),
    );
  });
  for (final l in AppLang.values) {
    testWidgets('welcome ${l.code}', (t) async {
      await pump(t, lang: l);
      await expectLater(
        find.byType(HighRangeApp),
        matchesGoldenFile('2-welcome-${l.code}.png'),
      );
    });
  }
  testWidgets('home ml', (t) async {
    await pump(t, lang: AppLang.ml, login: true);
    await expectLater(
      find.byType(HighRangeApp),
      matchesGoldenFile('3-home-ml.png'),
    );
  });
}
