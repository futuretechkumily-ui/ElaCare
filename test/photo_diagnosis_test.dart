import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/doctor/diseases.dart';
import 'package:highrange_agri/doctor/photo_diagnosis.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/doctor/photo_check_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAi implements DiagnosisService {
  @override
  Future<ScanQuota?> quota() async => null;

  int calls = 0;
  @override
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required DiagnosisPhotos photos,
    required AppLang lang,
  }) async {
    calls++;
    return PhotoDiagnosis.fromJson({
      'is_plant': true,
      'advice': 'Remove rotten capsules.',
      'matches': [
        {
          'disease_id': 'cd_capsule_rot',
          'confidence': 'high',
          'reason': 'Brown water-soaked capsules',
        },
      ],
    });
  }
}

void main() {
  test('model output keeps only known diseases', () {
    final r = PhotoDiagnosis.fromJson({
      'is_plant': true,
      'advice': 'x',
      'matches': [
        {'disease_id': 'cd_capsule_rot', 'confidence': 'medium', 'reason': 'r'},
        {'disease_id': 'made_up', 'confidence': 'high', 'reason': 'r'},
      ],
    });
    expect(r.matches.single.disease.id, 'cd_capsule_rot');
    expect(r.matches.single.confidence, Confidence.medium);
  });

  test('candidates cover the crop guide in English', () {
    final c = diagnosisCandidates(Crop.pepper);
    expect(c.length, diseases.where((d) => d.crop == Crop.pepper).length);
    expect(
      c.every((m) => m['name']!.isNotEmpty && m['signs']!.isNotEmpty),
      isTrue,
    );
  });

  test('demo result is marked as sample', () async {
    final r = await DemoDiagnosisService().diagnose(
      crop: Crop.cardamom,
      part: PlantPart.capsule,
      photos: DiagnosisPhotos([Uint8List(1)]),
      lang: AppLang.ml,
    );
    expect(r.sample, isTrue);
    expect(r.matches, isNotEmpty);
  });

  test('model photo requests keep known views only, max 3', () {
    final r = PhotoDiagnosis.fromJson({
      'is_plant': true,
      'advice': 'x',
      'matches': [
        {'disease_id': 'cd_rhizome_rot', 'confidence': 'medium', 'reason': 'r'},
      ],
      'photo_requests': [
        {'view': 'stemBase', 'why': 'rot at the base?'},
        {'view': 'nonsense', 'why': 'x'},
        {'view': 'root', 'why': 'grubs?'},
        {'view': 'rhizome', 'why': 'soft?'},
        {'view': 'wholeClump', 'why': 'yellowing?'},
      ],
    });
    expect(r.needsMorePhotos, isTrue);
    expect(r.photoRequests.map((q) => q.view), [
      PhotoView.stemBase,
      PhotoView.root,
      PhotoView.rhizome,
    ]);
    expect(r.photoRequests.first.why, 'rot at the base?');
  });

  test('separating views pick what tells look-alikes apart', () {
    final mite = diseaseById('cd_spider_mite')!;
    final rust = diseaseById('cd_leaf_rust')!;
    final nema = diseaseById('cd_nematode')!;
    final grub = diseaseById('cd_root_grub')!;
    // Both root problems need roots; the clump view comes after.
    expect(separatingViews([nema, grub]).first, PhotoView.root);
    // Mite and rust both show under the leaf; rust also on top.
    expect(separatingViews([mite, rust]), contains(PhotoView.leafTop));
    // Every disease has at least one view, and every view has text.
    for (final d in diseases) {
      expect(viewsFor(d), isNotEmpty, reason: d.id);
    }
    for (final v in PhotoView.values) {
      for (final l in AppLang.values) {
        expect(tr('view.${v.name}', l), isNot('view.${v.name}'));
        expect(tr('view.${v.name}.how', l), isNot('view.${v.name}.how'));
      }
    }
  });

  test('demo asks for more photos first, then settles', () async {
    final demo = DemoDiagnosisService();
    final first = await demo.diagnose(
      crop: Crop.cardamom,
      photos: DiagnosisPhotos([Uint8List(1)]),
      lang: AppLang.en,
    );
    expect(first.needsMorePhotos, isTrue);
    expect(first.matches.first.confidence, Confidence.medium);
    final second = await demo.diagnose(
      crop: Crop.cardamom,
      photos: DiagnosisPhotos(
        [Uint8List(1)],
        {first.photoRequests.first.view: Uint8List(1)},
      ),
      lang: AppLang.en,
    );
    expect(second.needsMorePhotos, isFalse);
    expect(second.matches.first.confidence, Confidence.high);
  });

  testWidgets('photo check shows AI result and links to the guide', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final ai = _FakeAi();
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: false,
            diagnosis: ai,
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
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          home: PhotoCheckScreen(
            crop: Crop.cardamom,
            lat: 9.9,
            lon: 77.1,
            initialPhotos: [Uint8List.fromList(_png)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-check')));
    await tester.pumpAndSettle();
    expect(ai.calls, 1);
    expect(find.byKey(const Key('ai-sample')), findsNothing);
    expect(find.text('Likely'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ai-match-cd_capsule_rot')));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoCheckScreen), findsNothing);
  });

  testWidgets('the AI answer can be flagged to the admin from the result', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: false,
            diagnosis: _FakeAi(),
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
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          home: PhotoCheckScreen(
            crop: Crop.cardamom,
            lat: 9.9,
            lon: 77.1,
            initialPhotos: [Uint8List.fromList(_png)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-check')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('ai-report')),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-report')));
    await tester.pumpAndSettle();
    expect(find.text('Wrong answer'), findsOneWidget);
    expect(find.byKey(const Key('report-fraud')), findsNothing);
    await tester.tap(find.byKey(const Key('report-quality')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('report-note')), 'Not rot');
    await tester.tap(find.byKey(const Key('report-send')));
    await tester.pumpAndSettle();
    final r = (await state.trust.adminReports()).single;
    expect(r.context, 'other');
    expect(r.ref, 'ai:cd_capsule_rot');
    expect(r.reason, 'quality');
    expect(r.note, 'Not rot');
  });

  testWidgets('unsure AI asks for specific photos, then re-checks with them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final ai = _UnsureAi();
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: false,
            diagnosis: ai,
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
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          home: PhotoCheckScreen(
            crop: Crop.cardamom,
            lat: 9.9,
            lon: 77.1,
            initialPhotos: [Uint8List.fromList(_png)],
            pickPhoto: (_) async => Uint8List.fromList(_png),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-check')));
    await tester.pumpAndSettle();
    Future<void> sees(Finder f) async {
      await tester.scrollUntilVisible(
        f,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(f, findsOneWidget);
    }

    await sees(find.byKey(const Key('ai-more-photos')));
    await sees(find.textContaining('Base of the tiller'));
    await sees(find.text('Rot at the base means rhizome rot'));
    await sees(find.textContaining('2. Roots'));
    await sees(find.text('First guess (not sure yet)'));
    // Re-check stays off until a photo is added.
    await sees(find.byKey(const Key('ai-recheck')));
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('ai-recheck')))
          .onPressed,
      isNull,
    );
    await tester.ensureVisible(
      find.byKey(const Key('ai-view-stemBase-camera')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-view-stemBase-camera')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai-view-stemBase-photo')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('ai-recheck')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-recheck')));
    await tester.pumpAndSettle();
    expect(ai.calls, 2);
    expect(ai.lastExtra, [PhotoView.stemBase]);
    expect(ai.lastFirst, 1);
    expect(find.byKey(const Key('ai-more-photos')), findsNothing);
    await sees(find.text('Possible problems'));
    await sees(find.text('Likely'));
  });
}

class _UnsureAi implements DiagnosisService {
  @override
  Future<ScanQuota?> quota() async => null;

  int calls = 0;
  List<PhotoView> lastExtra = [];
  int lastFirst = 0;
  @override
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required DiagnosisPhotos photos,
    required AppLang lang,
  }) async {
    calls++;
    lastExtra = photos.extra.keys.toList();
    lastFirst = photos.first.length;
    if (!photos.isFollowUp) {
      return PhotoDiagnosis.fromJson({
        'is_plant': true,
        'advice': 'Not sure yet.',
        'matches': [
          {
            'disease_id': 'cd_rhizome_rot',
            'confidence': 'medium',
            'reason': 'Yellow leaves',
          },
          {
            'disease_id': 'cd_nematode',
            'confidence': 'low',
            'reason': 'Stunted',
          },
        ],
        'photo_requests': [
          {'view': 'stemBase', 'why': 'Rot at the base means rhizome rot'},
          {'view': 'root', 'why': 'Knots on roots mean nematodes'},
        ],
      });
    }
    return PhotoDiagnosis.fromJson({
      'is_plant': true,
      'advice': 'Rhizome rot.',
      'matches': [
        {
          'disease_id': 'cd_rhizome_rot',
          'confidence': 'high',
          'reason': 'Soft rotten base',
        },
      ],
      'photo_requests': [],
    });
  }
}

// 1x1 transparent PNG
const _png = [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];
