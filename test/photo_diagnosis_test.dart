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
  int calls = 0;
  @override
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required List<Uint8List> photos,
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
      photos: [Uint8List(1)],
      lang: AppLang.ml,
    );
    expect(r.sample, isTrue);
    expect(r.matches, isNotEmpty);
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
