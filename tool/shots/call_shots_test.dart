// Renders the call / WhatsApp buttons. Run on demand:
//   flutter test tool/shots/call_shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/inputs/inputs_search_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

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

  Future<AppState> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s =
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
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    return s;
  }

  Future<void> shot(WidgetTester t, String name) => expectLater(
    find.byType(HighRangeApp),
    matchesGoldenFile('call/$name.png'),
  );

  testWidgets('ask advisor', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('feature-doctor')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('tab-ask')));
    await t.tap(find.byKey(const Key('tab-ask')));
    await t.pumpAndSettle();
    await shot(t, '1-advisor');
  });
  testWidgets('store search', (t) async {
    await pump(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => const InputsSearchScreen(
          lat: 9.6,
          lon: 77.16,
          initialQuery: 'Copper Oxychloride',
        ),
      ),
    );
    await t.pumpAndSettle();
    await shot(t, '2-store');
  });
}
