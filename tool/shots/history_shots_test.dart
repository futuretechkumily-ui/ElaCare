// Renders the cardamom history screens to PNG for review. Run on demand:
//   flutter test tool/shots/history_shots_test.dart --update-goldens
// Options: --dart-define=LANG=ta  --dart-define=SCALE=1.3  --dart-define=WIDTH=320
// Website (docs/assets/shots): --dart-define=HEIGHT=699
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart' show Crop;
import 'package:highrange_agri/advisory/farm.dart';
import 'package:highrange_agri/advisory/places.dart';
import 'package:highrange_agri/history/crop_history.dart';
import 'package:highrange_agri/history/history_share.dart';
import 'package:highrange_agri/history/my_advisor.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/history/history_screens.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const _lang = String.fromEnvironment('LANG', defaultValue: 'ml');
const _scale = String.fromEnvironment('SCALE', defaultValue: '1');
const _width = int.fromEnvironment('WIDTH', defaultValue: 393);
const _height = int.fromEnvironment('HEIGHT', defaultValue: 852);

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
    );
  }
  await loader.load();
}

/// Library pictures stand in for a farmer's photos.
Uint8List _pic(String name) =>
    File('assets/images/diseases/$name.jpg').readAsBytesSync();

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

  final today = DateTime(2026, 12, 24);
  var asked = false;

  HistoryEntry photos(String id, DateTime day, List<String> pics) =>
      HistoryEntry(
        id: id,
        historyId: 'h',
        day: day,
        kind: HistoryEntryKind.photo,
        photos: [
          for (final (i, p) in pics.indexed)
            HistoryPhoto(growthSlots[i], '$id$i', bytes: _pic(p)),
        ],
      );

  final entries = [
    photos('a', DateTime(2026, 6, 24), [
      'cd_nematode-2',
      'cd_shoot_borer-3',
      'cd_thrips-1',
    ]),
    HistoryEntry(
      id: 'f',
      historyId: 'h',
      day: DateTime(2026, 8, 2),
      kind: HistoryEntryKind.fertilizer,
      title: 'NPK 18:18:18',
      quantity: '100 g',
    ),
    HistoryEntry(
      id: 's',
      historyId: 'h',
      day: DateTime(2026, 12, 4),
      kind: HistoryEntryKind.spray,
      title: 'Quinalphos 25% EC, Copper oxychloride',
      quantity: 'Quinalphos 25% EC: 2 ml\nCopper oxychloride: 2 g',
      waterL: 200,
      plants: 100,
    ),
    photos('b', DateTime(2026, 12, 9), [
      'cd_nematode-4',
      'cd_shoot_borer-4',
      'cd_thrips-5',
    ]),
  ];

  Future<void> shot(
    WidgetTester t,
    String name,
    Widget home, {
    Future<void> Function(AppState app)? before,
    UserRole role = UserRole.planter,
  }) async {
    t.view.physicalSize = Size(_width * 2, _height * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final app =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
          )
          ..setLanguage(AppLang.values.byName(_lang))
          ..setProfile(
            const Profile(
              id: 'me',
              name: 'Jose',
              phone: '+91',
              role: UserRole.planter,
              lang: _lang,
            ),
          );
    final farm = await app.farms.save(
      'me',
      FarmProfile(
        name: 'Upper estate',
        place: idukkiPlaces.first,
        crops: const {Crop.cardamom: CropPlot(ageYears: 2, acres: 1.5)},
      ),
    );
    if (asked) {
      (app.historyShare as DemoHistoryShareRepository).demoOwner = 'me';
      await app.historyShare.request(
        (id: 'demo-advisor', name: 'Dr. Anitha'),
        'c',
        'പഴയ മരുന്നുകൾ അറിയണം',
      );
    }
    await app.history.add(
      'me',
      CropHistory(
        farmId: farm.id,
        id: 'h',
        name: 'Plot 1',
        kind: HistoryKind.existing,
        startedOn: DateTime(2026, 6, 24),
        nextPhotoOn: today,
        plantedOn: DateTime(2025, 6, 10),
      ),
    );
    await app.history.add(
      'me',
      CropHistory(
        id: 'n',
        name: 'Plot 2',
        kind: HistoryKind.planting,
        startedOn: today,
      ),
    );
    for (final e in entries) {
      await app.history.saveEntry('me', e);
    }
    await before?.call(app);
    if (role == UserRole.advisor) {
      app.setProfile(
        const Profile(
          id: 'demo-advisor',
          name: 'Dr. Anitha',
          phone: '+91',
          role: UserRole.advisor,
          lang: _lang,
        ),
      );
    }
    await t.pumpWidget(HighRangeApp(state: app));
    await t.pumpAndSettle();
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => MediaQuery.withClampedTextScaling(
          minScaleFactor: double.parse(_scale),
          child: home,
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> snap(String file) async {
      for (final e in find.byType(Image).evaluate()) {
        final img = e.widget as Image;
        await t.runAsync(() => precacheImage(img.image, e));
      }
      await t.pumpAndSettle();
      await expectLater(
        find.byType(HighRangeApp),
        matchesGoldenFile('history/$file.png'),
      );
    }

    await snap(name);
    final list = find.byType(Scrollable).last;
    if (t.state<ScrollableState>(list).position.maxScrollExtent > 0) {
      await t.drag(list, const Offset(0, -650));
      await t.pumpAndSettle();
      await snap('$name-b');
    }
  }

  CropHistory plot(String id, HistoryKind k, {DateTime? planted}) =>
      CropHistory(
        id: id,
        name: id == 'h' ? 'Plot 1' : 'Plot 2',
        kind: k,
        startedOn: DateTime(2026, 6, 24),
        nextPhotoOn: k == HistoryKind.existing ? today : null,
        plantedOn: planted,
      );
  final old = plot('h', HistoryKind.existing, planted: DateTime(2025, 6, 10));
  final fresh = plot('n', HistoryKind.planting);

  testWidgets(
    'list',
    (t) => shot(t, '1-list', HistoryListScreen(today: today)),
  );
  testWidgets('new', (t) => shot(t, '2-new', HistoryFormScreen(today: today)));
  testWidgets(
    'planting',
    (t) => shot(t, '3-planting', HistoryScreen(history: fresh, today: today)),
  );
  testWidgets(
    'existing',
    (t) => shot(t, '4-existing', HistoryScreen(history: old, today: today)),
  );
  testWidgets(
    'photos',
    (t) => shot(
      t,
      '5-photos',
      AddPhotosScreen(history: old, entries: entries, today: today),
    ),
  );
  testWidgets(
    'stage photos',
    (t) => shot(
      t,
      '6-stage',
      AddPhotosScreen(
        history: fresh,
        entries: const [],
        today: today,
        stage: SetupStage.beforePrep,
      ),
    ),
  );
  testWidgets(
    'record',
    (t) => shot(t, '7-record', AddRecordScreen(history: old, today: today)),
  );
  testWidgets(
    'compare',
    (t) => shot(t, '8-compare', CompareScreen(entries: newestFirst(entries))),
  );
  testWidgets(
    'share',
    (t) => shot(t, '9-share', ShareHistoryScreen(history: old)),
  );
  testWidgets(
    'advisor list',
    (t) => shot(t, 'a-shared', const SharedHistoriesScreen()),
  );
  testWidgets(
    'advisor view',
    (t) => shot(
      t,
      'b-advisor',
      SharedHistoryScreen(
        shared: SharedHistory(
          history: CropHistory(
            id: 'sample-history',
            name: 'Plot 1',
            kind: HistoryKind.existing,
            startedOn: DateTime(2026, 6, 24),
            plantedOn: DateTime(2025, 6, 10),
          ),
          planterName: 'Joseph',
          sharedAt: today,
          farmLabel: 'Upper estate · Kumily',
          acres: 1.5,
          plants: 600,
          note: 'ഇല മഞ്ഞളിക്കുന്നു',
        ),
      ),
    ),
  );
  testWidgets('list with request', (t) async {
    asked = true;
    await shot(t, 'c-request', HistoryListScreen(today: today));
    asked = false;
  });

  // "My advisor".
  Future<void> link(AppState app, {bool accept = true}) async {
    await app.myAdvisor.setAdvisor('me', (
      id: 'demo-advisor',
      name: 'Dr. Anitha',
      full: false,
    ), allFarms: true);
    if (!accept) return;
    final p = (await app.myAdvisor.planters('demo-advisor'))
        .firstWhere((p) => p.ownerId == 'me');
    await app.myAdvisor.accept(p);
  }

  Suggestion suggestion({String id = 'x', String title = 'Quinalphos'}) =>
      Suggestion(
        id: id,
        ownerId: 'me',
        advisorId: 'demo-advisor',
        advisorName: 'Dr. Anitha',
        kind: title == 'Lime' ? SuggestionKind.soil : SuggestionKind.spray,
        title: title,
        dose: title == 'Lime' ? '150 g' : '2 ml',
        waterL: title == 'Lime' ? null : 200,
        dueOn: DateTime(2026, 12, 28),
        reason: 'ഇലയിൽ തണ്ടുതുരപ്പന്റെ ലക്ഷണം കാണുന്നു',
        createdAt: today,
      );

  const mary = LinkedPlanter(
    linkId: 'sample-link',
    ownerId: samplePlanterId,
    name: 'Mary Thomas',
    active: true,
    shareYield: true,
    farms: [
      PlanterFarm(
        id: 'sample-farm',
        name: 'Upper estate',
        place: 'Udumbanchola',
        acres: 3,
        plants: 1200,
      ),
    ],
  );

  testWidgets(
    'my advisor: choose',
    (t) => shot(t, 'd-choose', const MyAdvisorScreen()),
  );
  testWidgets(
    'my advisor: suggestions',
    (t) => shot(
      t,
      'e-linked',
      const MyAdvisorScreen(),
      before: (app) async {
        await link(app);
        await app.myAdvisor.send(suggestion());
        await app.myAdvisor.send(suggestion(id: 'y', title: 'Lime'));
      },
    ),
  );
  testWidgets(
    'suggestion',
    (t) => shot(
      t,
      'f-suggestion',
      SuggestionScreen(suggestion: suggestion(), place: 'Upper estate'),
      before: (app) async {
        await link(app);
        await app.myAdvisor.send(suggestion());
        await app.myAdvisor.say(
          suggestion(),
          'ഏത് ബ്രാൻഡ് വാങ്ങണം?',
          asAdvisor: false,
        );
      },
    ),
  );
  testWidgets(
    'my planters',
    (t) => shot(
      t,
      'g-planters',
      const MyPlantersScreen(),
      role: UserRole.advisor,
      before: (app) => link(app, accept: false),
    ),
  );
  testWidgets(
    'planter',
    (t) => shot(
      t,
      'h-planter',
      const PlanterScreen(planter: mary),
      role: UserRole.advisor,
    ),
  );
  testWidgets(
    'suggestion form',
    (t) => shot(
      t,
      'i-form',
      const SuggestionFormScreen(planter: mary),
      role: UserRole.advisor,
    ),
  );
  testWidgets(
    'record from a suggestion',
    (t) => shot(
      t,
      'j-done',
      AddRecordScreen(
        history: old,
        today: today,
        initial: suggestion().toEntry('h', today),
      ),
    ),
  );
}
