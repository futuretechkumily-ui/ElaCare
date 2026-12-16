// Renders the trial strip, the trial-over screen and the admin payment
// check to PNG for review. Run on demand:
//   flutter test tool/shots/plan_shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/billing/billing.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart' show Image, Key, precacheImage;

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
    );
  }
  await loader.load();
}

String _flutterRoot() {
  var d = File(Platform.resolvedExecutable).parent;
  while (!Directory('${d.path}/bin/cache').existsSync() && d.parent != d) {
    d = d.parent;
  }
  return d.path;
}

void main() {
  setUpAll(() async {
    await _font('Roboto', [
      '/usr/share/fonts/truetype/freefont/FreeSans.ttf',
      '/usr/share/fonts/truetype/freefont/FreeSansBold.ttf',
    ]);
    await _font('MaterialIcons', [
      '${_flutterRoot()}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  final now = DateTime(2027, 1, 20, 9);

  Future<(AppState, DemoBillingRepository)> pump(
    WidgetTester t,
    Profile p, {
    DemoBillingRepository? billing,
  }) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final b = billing ?? DemoBillingRepository(clock: () => now);
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
      billing: b,
      clock: () => now,
    )..setLanguage(AppLang.ml);
    await t.pumpWidget(HighRangeApp(state: s));
    s.setProfile(p);
    await t.pumpAndSettle();
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await t.runAsync(() => precacheImage(img.image, e));
    }
    await t.pumpAndSettle();
    return (s, b);
  }

  const planter = Profile(
    id: 'p',
    name: 'Joseph',
    phone: '+919447000000',
    role: UserRole.planter,
    lang: 'ml',
  );

  testWidgets('trial strip', (t) async {
    await pump(t, planter);
    await expectLater(
      find.byType(HighRangeApp),
      matchesGoldenFile('plan/1-trial-strip-ml.png'),
    );
  });

  testWidgets('trial over', (t) async {
    final (s, b) = await pump(t, planter);
    b.endTrial('p');
    await s.refreshSubscription();
    await t.pumpAndSettle();
    await expectLater(
      find.byType(HighRangeApp),
      matchesGoldenFile('plan/2-trial-over-ml.png'),
    );
  });

  testWidgets('admin payment check', (t) async {
    final b = DemoBillingRepository(clock: () => now);
    await b.mine(planter);
    await b.submitPayment(planter, '412345678901');
    await pump(
      t,
      const Profile(
        id: 'a',
        name: 'Admin',
        phone: '+919000000002',
        role: UserRole.admin,
        lang: 'ml',
      ),
      billing: b,
    );
    final tile = find.byKey(const Key('admin-payments'));
    await t.scrollUntilVisible(tile, 200);
    await t.ensureVisible(tile);
    await t.pumpAndSettle();
    await t.tap(tile);
    await t.pumpAndSettle();
    await expectLater(
      find.byType(HighRangeApp),
      matchesGoldenFile('plan/3-admin-payments-ml.png'),
    );
  });
}
