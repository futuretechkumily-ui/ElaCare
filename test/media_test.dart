import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/doctor/diseases.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/media/media.dart';
import 'package:highrange_agri/screens/common/call_buttons.dart';
import 'package:highrange_agri/screens/doctor/crop_doctor_screen.dart';
import 'package:highrange_agri/screens/media/media_admin_screen.dart';
import 'package:highrange_agri/screens/media/media_widgets.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

// 1x1 transparent PNG.
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

const _base = 'https://pub-test.r2.dev/capsule_rot';

List<MediaItem> _items() => [
  const MediaItem(
    id: 'a',
    topic: 'capsule_rot',
    kind: 'photo',
    thumbUrl: '$_base/a-thumb.webp',
    mediumUrl: '$_base/a-medium.webp',
    fullUrl: '$_base/a-full.webp',
    captions: {'ml': 'കായ്കളിൽ പാടുകൾ', 'en': 'Spots on capsules'},
    sort: 10,
  ),
  const MediaItem(
    id: 'b',
    topic: 'capsule_rot',
    kind: 'photo',
    thumbUrl: '$_base/b-thumb.webp',
    mediumUrl: '$_base/b-medium.webp',
    fullUrl: '$_base/b-full.webp',
    sort: 20,
  ),
  const MediaItem(
    id: 'y',
    topic: 'capsule_rot',
    kind: 'youtube',
    thumbUrl: '$_base/y-thumb.webp',
    fullUrl: 'https://youtu.be/abc123',
    sort: 30,
  ),
  const MediaItem(
    id: 'h',
    topic: 'capsule_rot',
    kind: 'photo',
    thumbUrl: '$_base/h-thumb.webp',
    fullUrl: '$_base/h-full.webp',
    active: false,
    sort: 40,
  ),
];

void main() {
  late List<Uri> opened;
  late List<String> loaded;
  setUp(() {
    opened = [];
    loaded = [];
    openLink = (u) async {
      opened.add(u);
      return true;
    };
    mediaImage = (u) {
      loaded.add(u);
      return MemoryImage(_png);
    };
  });

  test('rows from the database, topics, caption fallback', () async {
    final m = MediaItem.fromJson({
      'id': 'x',
      'topic': 'thrips',
      'kind': 'photo',
      'thumb_url': 'https://r/t.webp',
      'medium_url': 'https://r/m.webp',
      'full_url': 'https://r/f.webp',
      'captions': {'ml': 'ചൊറി', 'en': ''},
      'sort': 10,
      'paid_only': true,
    });
    expect(m.caption('ta'), 'ചൊറി');
    expect(m.captions.containsKey('en'), isFalse);
    expect(m.paidOnly, isTrue);
    expect(mediaTopic('cd_capsule_rot'), 'capsule_rot');
    final repo = DemoMediaRepository(_items());
    expect((await repo.forTopic('capsule_rot')).map((e) => e.id), [
      'a',
      'b',
      'y',
    ]);
    expect((await repo.forTopic('capsule_rot', all: true)).length, 4);
  });

  Future<AppState> pump(
    WidgetTester t,
    UserRole role,
    MediaRepository media,
  ) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
            media: media,
          )
          ..setLanguage(AppLang.en)
          ..setProfile(
            Profile(
              id: 'u',
              name: 'Joseph',
              phone: '+919000000011',
              role: role,
              lang: 'en',
            ),
          );
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    return s;
  }

  testWidgets(
    'disease page shows thumbnails; tap opens medium, HD loads full',
    (t) async {
      await pump(t, UserRole.planter, DemoMediaRepository(_items()));
      final d = cardamomDiseases.firstWhere((x) => x.id == 'cd_capsule_rot');
      Navigator.of(t.element(find.byType(Scaffold).first)).push(
        MaterialPageRoute(
          builder: (_) => DiseaseScreen(disease: d, lat: 9.6, lon: 77.1),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Photos & videos (3)'), findsOneWidget);
      expect(
        loaded,
        containsAll(['$_base/a-thumb.webp', '$_base/y-thumb.webp']),
      );
      expect(loaded, isNot(contains('$_base/h-thumb.webp')));
      expect(loaded.where((u) => u.endsWith('full.webp')), isEmpty);

      await t.ensureVisible(find.byKey(const Key('media-item-a')));
      await t.tap(find.byKey(const Key('media-item-a')));
      await t.pumpAndSettle();
      expect(find.text('Spots on capsules'), findsOneWidget);
      expect(find.byKey(const Key('media-medium')), findsOneWidget);
      expect(loaded, contains('$_base/a-medium.webp'));
      await t.tap(find.byKey(const Key('media-hd')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('media-full')), findsOneWidget);
      expect(loaded, contains('$_base/a-full.webp'));
      await t.tap(
        find.byTooltip('Close').evaluate().isNotEmpty
            ? find.byTooltip('Close')
            : find.byType(BackButton),
      );
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('media-item-y')));
      await t.pumpAndSettle();
      expect(opened.single.toString(), 'https://youtu.be/abc123');
    },
  );

  testWidgets('admin hides a photo and edits its caption', (t) async {
    final repo = DemoMediaRepository(_items());
    await pump(t, UserRole.admin, repo);
    await t.scrollUntilVisible(
      find.byKey(const Key('admin-media-library')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.byKey(const Key('admin-media-library')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('admin-media-library')));
    await t.pumpAndSettle();
    expect(find.byType(MediaAdminScreen), findsOneWidget);
    expect(find.byKey(const Key('admin-media-h')), findsOneWidget);
    await t.tap(find.byKey(const Key('active-b')));
    await t.pumpAndSettle();
    expect((await repo.forTopic('capsule_rot')).map((e) => e.id), ['a', 'y']);
    await t.tap(find.byKey(const Key('caption-y')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('cap-ml')), 'ഫീൽഡ് വീഡിയോ');
    await t.tap(find.byKey(const Key('cap-save')));
    await t.pumpAndSettle();
    final y = (await repo.everything()).firstWhere((m) => m.id == 'y');
    expect(y.captions, {'ml': 'ഫീൽഡ് വീഡിയോ'});
  });

  testWidgets('no library items: the page looks as before', (t) async {
    await pump(t, UserRole.planter, DemoMediaRepository());
    final d = cardamomDiseases.firstWhere((x) => x.id == 'cd_thrips');
    Navigator.of(t.element(find.byType(Scaffold).first)).push(
      MaterialPageRoute(
        builder: (_) => DiseaseScreen(disease: d, lat: 9.6, lon: 77.1),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Photos & videos (0)'), findsNothing);
    expect(find.byType(MediaGallery), findsOneWidget);
  });
}
