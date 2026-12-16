// Renders the Play Store feature graphic (1024x500). Run on demand:
//   flutter test tool/shots/feature_graphic_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/screens/common/brand.dart';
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
  });

  testWidgets('feature graphic', (t) async {
    t.view.physicalSize = const Size(1024, 500);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const shadow = [Shadow(color: Color(0x99000000), blurRadius: 6)];
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto'),
        home: Material(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/images/home_hero.jpg', fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xF01E5B3A),
                      Color(0xCC1E5B3A),
                      Color(0x001E5B3A),
                    ],
                    stops: [0, 0.55, 0.95],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(70, 60, 60, 60),
                child: Row(
                  children: [
                    const ElaLogo(size: 150),
                    const SizedBox(width: 36),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Ela-Care',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 72,
                              fontWeight: FontWeight.w800,
                              shadows: shadow,
                            ),
                          ),
                          Text(
                            'ഏല-കെയർ  ·  Farm Manager',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              shadows: shadow,
                            ),
                          ),
                          SizedBox(height: 22),
                          Text(
                            'ലേല വില  ·  ക്രോപ്പ് ഡോക്ടർ  ·  വളം / മരുന്ന് വില',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              shadows: shadow,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'For cardamom growers, dealers and input stores',
                            style: TextStyle(
                              color: Color(0xFFE8F3EC),
                              fontSize: 22,
                              shadows: shadow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await t.runAsync(() => precacheImage(img.image, e));
    }
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('play/feature-graphic.png'),
    );
  });
}
