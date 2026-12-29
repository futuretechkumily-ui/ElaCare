// Renders advisor and admin screens to PNG for review. Run on demand:
//   flutter test tool/shots/admin_shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart'
    show Image, Key, Size, precacheImage;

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
          name: role == UserRole.admin ? 'Jinu' : 'Dr. Anitha',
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
    matchesGoldenFile('admin/$name.png'),
  );

  testWidgets('login powered by', (t) async {
    await pump(t, null);
    await shot(t, '0-login');
  });
  testWidgets('admin home', (t) async {
    await pump(t, UserRole.admin);
    await shot(t, '1-admin-home');
  });
  testWidgets('admin users', (t) async {
    await pump(t, UserRole.admin);
    await t.tap(find.byKey(const Key('admin-users')));
    await t.pumpAndSettle();
    await shot(t, '2-users');
  });
  testWidgets('admin add advisor', (t) async {
    await pump(t, UserRole.admin);
    await t.tap(find.byKey(const Key('admin-staff')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('staff-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('staff-phone')), '9876543210');
    await t.enterText(find.byKey(const Key('staff-name')), 'Dr. Mini');
    await t.pumpAndSettle();
    await shot(t, '3-add-advisor');
  });
  testWidgets('advisor inbox', (t) async {
    await pump(t, UserRole.advisor);
    await shot(t, '4-advisor-inbox');
  });
  testWidgets('advisor reply', (t) async {
    await pump(t, UserRole.advisor);
    await t.tap(find.byKey(const Key('case-sample-1')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('reply-text')),
      'ഇല കരിച്ചിൽ ആകാം. Mancozeb 3 ഗ്രാം / ലിറ്റർ, ഇലയുടെ ഇരുവശവും മരുന്നടിക്കുക. 15 ദിവസം കഴിഞ്ഞ് വീണ്ടും.',
    );
    await t.pumpAndSettle();
    await shot(t, '5-advisor-reply');
  });
}
