// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders Play Store phone screenshots (1080x1920, 9:16). Run on demand:
//   flutter test tool/shots/play_shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/doctor/diseases.dart';
import 'package:highrange_agri/guide/farm_guide.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/auction/auction_screen.dart';
import 'package:highrange_agri/screens/doctor/crop_doctor_screen.dart';
import 'package:highrange_agri/screens/guide/farm_guide_screen.dart';
import 'package:highrange_agri/screens/inputs/inputs_search_screen.dart';
import 'package:highrange_agri/screens/market/buyer_lots_screen.dart';
import 'package:highrange_agri/screens/workforce/workers_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart'
    show
        Image,
        MaterialPageRoute,
        Navigator,
        Scaffold,
        Size,
        Widget,
        precacheImage;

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

  Future<void> images(WidgetTester t) async {
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await t.runAsync(() => precacheImage(img.image, e));
    }
    await t.pumpAndSettle();
  }

  Future<void> pump(WidgetTester t, UserRole? role) async {
    t.view.physicalSize = const Size(1080, 1920);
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
          phone: '+919000000010',
          role: role,
          lang: 'ml',
        ),
      );
    }
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    await images(t);
  }

  Future<void> open(WidgetTester t, Widget page) async {
    final ctx = t.element(find.byType(Scaffold).first);
    Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => page));
    await t.pumpAndSettle();
    await images(t);
  }

  Future<void> shot(String name) => expectLater(
    find.byType(HighRangeApp),
    matchesGoldenFile('play/$name.png'),
  );

  testWidgets('welcome', (t) async {
    await pump(t, null);
    await shot('1-welcome');
  });
  testWidgets('home', (t) async {
    await pump(t, UserRole.planter);
    await shot('2-home');
  });
  testWidgets('disease', (t) async {
    await pump(t, UserRole.planter);
    await open(
      t,
      DiseaseScreen(
        disease: diseases.firstWhere((d) => d.id == 'cd_thrips'),
        lat: 9.6,
        lon: 77.1,
      ),
    );
    await shot('3-disease');
  });
  testWidgets('guide', (t) async {
    await pump(t, UserRole.planter);
    await open(
      t,
      GuideProblemScreen(
        problem: guideProblems.firstWhere((p) => p.id == 'stem_borer'),
        lat: 9.6,
        lon: 77.1,
      ),
    );
    await shot('4-guide');
  });
  testWidgets('inputs', (t) async {
    await pump(t, UserRole.planter);
    await open(
      t,
      const InputsSearchScreen(
        lat: 9.6,
        lon: 77.1,
        initialQuery: 'Chlorantraniliprole',
      ),
    );
    await shot('5-inputs');
  });
  testWidgets('auction', (t) async {
    await pump(t, UserRole.planter);
    await open(t, const AuctionScreen());
    await shot('6-auction');
  });
  testWidgets('buyer lots', (t) async {
    await pump(t, UserRole.buyer);
    await open(t, const BuyerLotsScreen());
    await shot('7-buyer-lots');
  });
  testWidgets('workers', (t) async {
    await pump(t, UserRole.planter);
    await open(t, const WorkersScreen());
    await shot('8-workers');
  });
}
