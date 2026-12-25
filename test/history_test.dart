import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/advisory/farm.dart';
import 'package:highrange_agri/advisory/places.dart';
import 'package:highrange_agri/doctor/advisory_cases.dart';
import 'package:highrange_agri/history/ai_compare.dart';
import 'package:highrange_agri/history/crop_history.dart';
import 'package:highrange_agri/history/history_offline.dart';
import 'package:highrange_agri/history/history_share.dart';
import 'package:highrange_agri/history/my_advisor.dart';
import 'package:highrange_agri/l10n/history_strings.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/offline/offline.dart' show MemoryStore;
import 'package:highrange_agri/screens/advisor/advisor_home.dart';
import 'package:highrange_agri/screens/doctor/photo_check_screen.dart';
import 'package:highrange_agri/screens/history/history_screens.dart';
import 'package:highrange_agri/screens/worksheet/worksheet_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/worksheet/worksheet.dart'
    show DemoWorksheetRepository, WorkType;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

final _photo = File('store/play-icon-512.png').readAsBytesSync();

final _today = DateTime(2026, 12, 24);

CropHistory _h({
  String id = 'h',
  HistoryKind kind = HistoryKind.existing,
  DateTime? planted,
  DateTime? started,
}) => CropHistory(
  id: id,
  name: 'Plot $id',
  kind: kind,
  startedOn: started ?? _today,
  plantedOn: planted,
);

HistoryEntry _set(
  DateTime day, {
  String? id,
  SetupStage? stage,
  List<PhotoSlot> slots = growthSlots,
}) {
  final eid = id ?? 'e${isoDay(day)}';
  return HistoryEntry(
    id: eid,
    historyId: 'h',
    day: day,
    kind: HistoryEntryKind.photo,
    stage: stage,
    photos: [
      for (final s in slots)
        HistoryPhoto(s, HistoryPhoto.pathFor('p', eid, s), bytes: _photo),
    ],
  );
}

HistoryEntry _spray(DateTime day, {String id = 's', String? about}) =>
    HistoryEntry(
      id: id,
      historyId: 'h',
      day: day,
      kind: about == null ? HistoryEntryKind.spray : HistoryEntryKind.result,
      title: 'Quinalphos',
      outcome: about == null ? null : HistoryOutcome.better,
      aboutId: about,
    );

/// A server that can lose its signal or refuse an entry.
class _Server extends DemoHistoryRepository {
  bool offline = false;
  Object? refuse;
  final saved = <String>[];

  void _net() {
    if (offline) throw const SocketException('Failed host lookup');
  }

  @override
  Future<List<CropHistory>> list(String o) async {
    _net();
    return super.list(o);
  }

  @override
  Future<void> update(String o, CropHistory h) async {
    _net();
    await super.update(o, h);
  }

  @override
  Future<List<HistoryEntry>> entries(String o, String h) async {
    _net();
    return super.entries(o, h);
  }

  @override
  Future<void> saveEntry(String o, HistoryEntry e) async {
    _net();
    if (refuse != null) throw refuse!;
    saved.add(e.id);
    await super.saveEntry(o, e);
  }

  @override
  Future<void> deleteEntry(String o, HistoryEntry e) async {
    _net();
    await super.deleteEntry(o, e);
  }
}

AppState _app({
  HistoryRepository? history,
  AiCompareService? aiCompare,
  AppLang lang = AppLang.en,
}) =>
    AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        history: history,
        aiCompare: aiCompare,
        worksheet: DemoWorksheetRepository(seed: false),
        isDemo: true,
      )
      ..setLanguage(lang)
      ..setProfile(
        const Profile(
          id: 'p',
          name: 'Joseph',
          phone: '+91',
          role: UserRole.planter,
          lang: 'en',
        ),
      );

Future<void> _pump(WidgetTester t, AppState app, Widget home) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  pickHistoryPhoto = (_) async => _photo;
  await t.pumpWidget(
    AppScope(
      state: app,
      // A new navigator, so that pages of the last pump are gone.
      child: MaterialApp(key: UniqueKey(), home: home),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      f,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) =>
                w is Scrollable &&
                w.axisDirection == AxisDirection.down &&
                w.restorationId != 'editable',
          )
          .last,
    );
  }
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

String _text(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  test('every text is in the four main languages', () {
    for (final e in historyStrings.entries) {
      expect(e.value.keys, containsAll(coreLangs), reason: e.key);
    }
  });

  group('next photo day', () {
    test('plants already there: today, then every 15 days', () {
      final h = _h();
      expect(nextPhotoDay(h, const []), _today);
      expect(nextPhotoDay(h, [_set(_today)]), DateTime(2027, 1, 8));
    });

    test('new planting: day 10, 15, 45, then every 30 days', () {
      final p = DateTime(2026, 6, 1);
      final h = _h(kind: HistoryKind.planting, planted: p, started: p);
      DateTime d(int n) => DateTime(2026, 6, 1 + n);
      final planted = _set(p, stage: SetupStage.planted);
      expect(nextPhotoDay(h, [planted]), d(10));
      expect(nextPhotoDay(h, [planted, _set(d(10))]), d(15));
      // One day early still counts as the day-15 photo.
      expect(nextPhotoDay(h, [_set(d(14))]), d(45));
      expect(nextPhotoDay(h, [_set(d(45))]), d(75));
      expect(nextPhotoDay(h, [_set(d(80))]), d(105));
    });

    test('no photo day before planting; at once when planted long ago', () {
      expect(nextPhotoDay(_h(kind: HistoryKind.planting), const []), isNull);
      final old = _h(kind: HistoryKind.planting, planted: DateTime(2026, 1, 1));
      expect(nextPhotoDay(old, const []), _today);
    });
  });

  test('setup steps go in order and a skipped step stays skipped', () {
    final h = _h(kind: HistoryKind.planting);
    expect(nextSetupStage(h, const []), SetupStage.beforePrep);
    expect(
      nextSetupStage(h, [_set(_today, stage: SetupStage.pits)]),
      SetupStage.suckers,
    );
    expect(nextSetupStage(h.copyWith(plantedOn: _today), const []), isNull);
    expect(nextSetupStage(_h(), const []), isNull);
  });

  test('asks for the result from day 14 to day 60, once', () {
    final s = _spray(_today);
    DateTime d(int n) => DateTime(2026, 12, 24 + n);
    expect(awaitingResult([s], d(13)), isEmpty);
    expect(awaitingResult([s], d(14)), [s]);
    expect(awaitingResult([s], d(61)), isEmpty);
    expect(
      awaitingResult([s, _spray(d(14), id: 'r', about: 's')], d(20)),
      isEmpty,
    );
  });

  test('compares with the photos nearest to six months before', () {
    final sets = [
      _set(DateTime(2025, 6, 1), stage: SetupStage.pits, slots: freeSlots),
      _set(DateTime(2025, 9, 1)),
      _set(DateTime(2026, 6, 20)),
      _set(DateTime(2026, 12, 1)),
      _set(_today),
    ];
    expect(defaultThen(sets), 2);
  });

  test('rows go to the database and back', () {
    final h = _h(planted: DateTime(2026, 6, 1)).copyWith(nextPhotoOn: _today);
    expect(CropHistory.fromRow(h.toRow('p')).toRow('p'), h.toRow('p'));
    final e = _set(_today, stage: SetupStage.planted);
    final back = HistoryEntry.fromRow(e.toRow('p'));
    expect(back.toRow('p'), e.toRow('p'));
    expect(back.photos.map((p) => p.slot), growthSlots);
    expect(newUuid(), matches(RegExp(r'^[0-9a-f-]{36}$')));
  });

  group('without signal', () {
    late _Server server;
    late MemoryStore store;
    late MemoryPhotoFiles files;
    late OfflineHistoryRepository repo;
    setUp(() async {
      server = _Server();
      store = MemoryStore();
      files = MemoryPhotoFiles();
      repo = OfflineHistoryRepository(server, store, files);
      await repo.add('p', _h());
      await repo.list('p');
      await repo.entries('p', 'h');
      server.offline = true;
    });

    test('photos wait on the phone, survive a restart, then go out', () async {
      await repo.saveEntry('p', _set(_today));
      await repo.update('p', _h().copyWith(nextPhotoOn: DateTime(2027, 1, 8)));
      expect(files.data, hasLength(3));
      // A new repository: the app was closed and opened again.
      final again = OfflineHistoryRepository(server, store, files);
      final waiting = (await again.entries('p', 'h')).single;
      expect(waiting.pending, isTrue);
      expect(waiting.photos.first.bytes, _photo);
      expect((await again.list('p')).single.nextPhotoOn, DateTime(2027, 1, 8));

      server.offline = false;
      final sent = (await again.entries('p', 'h')).single;
      expect(sent.pending, isFalse);
      expect(files.data, isEmpty);
      expect((await server.list('p')).single.nextPhotoOn, DateTime(2027, 1, 8));
      await again.entries('p', 'h');
      expect(server.saved, hasLength(1));
    });

    test('two opens at the same time send an entry once', () async {
      await repo.saveEntry('p', _set(_today));
      server.offline = false;
      await Future.wait([repo.list('p'), repo.entries('p', 'h')]);
      expect(server.saved, hasLength(1));
    });

    test('an entry about a waiting one waits behind it', () async {
      await repo.saveEntry('p', _spray(_today));
      server.offline = false;
      await repo.saveEntry('p', _spray(_today, id: 'r', about: 's'));
      expect(server.saved, isEmpty);
      await repo.flush('p');
      expect(server.saved, ['s', 'r']);
    });

    test('deleting a waiting entry removes it and its photos', () async {
      await repo.saveEntry('p', _set(_today));
      await repo.deleteEntry('p', (await repo.entries('p', 'h')).single);
      expect(await repo.entries('p', 'h'), isEmpty);
      expect(files.data, isEmpty);
    });

    test(
      'a refused entry is kept, one of a deleted history is dropped',
      () async {
        await repo.saveEntry('p', _spray(_today));
        server
          ..offline = false
          ..refuse = const PostgrestException(message: 'busy', code: '500');
        expect((await repo.entries('p', 'h')).single.pending, isTrue);
        server.refuse = const PostgrestException(message: 'fk', code: '23503');
        expect(await repo.entries('p', 'h'), isEmpty);
      },
    );
  });

  testWidgets('new planting: land photo, then planted, then day 10', (t) async {
    final app = _app();
    await _pump(t, app, HistoryListScreen(today: _today));
    expect(find.byKey(const Key('hist-empty')), findsOneWidget);
    await _tap(t, 'hist-new');
    await _tap(t, 'hist-kind-planting');
    await t.enterText(find.byKey(const Key('hist-name')), 'Lower plot');
    await t.pump();
    await _tap(t, 'hist-save');
    expect(_text(t, 'hist-next-text'), 'Before preparing the land');

    await _tap(t, 'hist-add-photos');
    await _tap(t, 'hist-camera-p1');
    await _tap(t, 'hist-photos-save');
    expect(_text(t, 'hist-next-text'), 'After preparing the land');

    // Skip to the planting day.
    await _tap(t, 'hist-add-photos');
    await _tap(t, 'hist-stage-planted');
    await _tap(t, 'hist-gallery-p1');
    await _tap(t, 'hist-photos-save');
    expect(_text(t, 'hist-next-text'), contains('3 January 2027'));
    expect(_text(t, 'hist-age'), '0 days after planting');

    final h = (await app.history.list('p')).single;
    expect(h.plantedOn, _today);
    expect(h.nextPhotoOn, DateTime(2027, 1, 3));
  });

  testWidgets('existing plant: records, result, compare and delete', (t) async {
    final app = _app();
    final h = _h();
    await app.history.add('p', h);
    await app.history.saveEntry('p', _set(DateTime(2026, 11, 20)));
    await app.history.saveEntry('p', _spray(DateTime(2026, 12, 4)));
    await _pump(t, app, HistoryScreen(history: h, today: _today));

    expect(find.textContaining('20 days ago: Quinalphos'), findsOneWidget);
    await _tap(t, 'hist-outcome-better');
    expect(find.byKey(const Key('hist-result')), findsNothing);

    await _tap(t, 'hist-add-record');
    await _tap(t, 'hist-record-fertilizer');
    await t.enterText(find.byKey(const Key('hist-record-title')), 'Neem cake');
    await t.pump();
    await t.enterText(find.byKey(const Key('hist-dose-0')), '500 g');
    await t.pump();
    await _tap(t, 'hist-record-save');

    // Last time's photos are shown beside the new ones.
    await _tap(t, 'hist-add-photos');
    expect(find.text('Last time'), findsWidgets);
    await _tap(t, 'hist-camera-wholeClump');
    await _tap(t, 'hist-photos-save');

    await _tap(t, 'hist-compare');
    expect(_text(t, 'hist-gap'), '34 days apart');
    expect(find.byKey(const Key('hist-cmp-0-wholeClump')), findsOneWidget);
    expect(find.byKey(const Key('hist-cmp-0-panicle')), findsNothing);
    expect(find.text('Fertiliser: Neem cake'), findsOneWidget);
    expect(find.text('Spray: Quinalphos'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    await _tap(t, 'hist-menu');
    await _tap(t, 'hist-delete');
    await _tap(t, 'hist-delete-yes');
    expect(await app.history.list('p'), isEmpty);
  });

  group('AI compare', () {
    Future<AppState> open(WidgetTester t, {int limit = 2}) async {
      final app = _app(aiCompare: DemoAiCompareService(limit: limit));
      final h = _h();
      await app.history.add('p', h);
      await app.history.saveEntry('p', _set(DateTime(2026, 11, 20)));
      await app.history.saveEntry('p', _spray(DateTime(2026, 12, 4)));
      await app.history.saveEntry('p', _set(DateTime(2026, 12, 20)));
      final entries = await app.history.entries('p', h.id);
      await _pump(t, app, CompareScreen(entries: entries));
      await t.scrollUntilVisible(
        find.byKey(const Key('aicmp-card')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      return app;
    }

    testWidgets('asks, shows the answer and counts the month', (t) async {
      await open(t);
      expect(_text(t, 'aicmp-left'), 'Left this month: 2 of 2');
      await _tap(t, 'aicmp-ask');
      await _tap(t, 'aicmp-go');
      expect(find.byKey(const Key('aicmp-answer')), findsOneWidget);
      expect(
        find.text('Sample only (demo). Not a real AI answer'),
        findsOneWidget,
      );
      expect(find.text('Whole clump · Better'), findsOneWidget);
      expect(_text(t, 'aicmp-left'), 'Left this month: 1 of 2');
      await _tap(t, 'aicmp-ask');
      await _tap(t, 'aicmp-go');
      expect(_text(t, 'aicmp-left'), contains('used up'));
      final ask = t.widget<ButtonStyleButton>(
        find.byKey(const Key('aicmp-ask')),
      );
      expect(ask.onPressed, isNull);
    });

    testWidgets('free plan: no button, says why', (t) async {
      await open(t, limit: 0);
      expect(find.byKey(const Key('aicmp-noplan')), findsOneWidget);
      expect(find.byKey(const Key('aicmp-ask')), findsNothing);
    });
  });

  testWidgets('report: picture card and WhatsApp text', (t) async {
    final app = _app();
    final h = _h();
    await app.history.add('p', h);
    await app.history.saveEntry('p', _set(DateTime(2026, 11, 20)));
    await app.history.saveEntry('p', _spray(DateTime(2026, 12, 4)));
    await app.history.saveEntry('p', _set(DateTime(2026, 12, 20)));
    String? sent;
    shareReportText = (text) async => sent = text;
    await _pump(t, app, HistoryScreen(history: h, today: _today));
    await _tap(t, 'hist-menu');
    await _tap(t, 'hist-report');
    expect(_text(t, 'rep-name'), 'Plot h');
    expect(find.text('30 days apart'), findsOneWidget);
    expect(find.textContaining('Spray: Quinalphos'), findsOneWidget);
    await _tap(t, 'rep-send-text');
    expect(sent, contains('*Cardamom history report: Plot h*'));
    expect(sent, contains('• 4 December 2026 · Spray: Quinalphos'));
    expect(sent, contains('Photo sets: 2 · Sprays: 1'));
  });

  testWidgets('the plan limit is explained', (t) async {
    final app = _app(history: DemoHistoryRepository(max: 1));
    await app.history.add('p', _h());
    await _pump(t, app, HistoryFormScreen(today: _today));
    await t.enterText(find.byKey(const Key('hist-name')), 'Two');
    await t.pump();
    await _tap(t, 'hist-save');
    expect(_text(t, 'hist-form-error'), contains('yearly plan'));
  });

  testWidgets('Crop Doctor card names the plot whose photo is due', (t) async {
    final app = _app();
    await app.history.add('p', _h().copyWith(nextPhotoOn: _today));
    await _pump(t, app, Scaffold(body: HistoryEntryCard(today: _today)));
    expect(find.text('Photo due today: Plot h'), findsOneWidget);
  });

  testWidgets('AI result goes into the chosen history', (t) async {
    final app = _app();
    await app.history.add('p', _h());
    await _pump(
      t,
      app,
      PhotoCheckScreen(
        crop: Crop.cardamom,
        lat: 9.9,
        lon: 77.1,
        initialPhotos: [_photo],
      ),
    );
    await _tap(t, 'ai-check');
    await _tap(t, 'ai-history');
    await _tap(t, 'hist-pick-Plot h');
    final e = (await app.history.entries('p', 'h')).single;
    expect(e.kind, HistoryEntryKind.disease);
    expect(e.code, isNotNull);
    expect(e.note, contains('not certain'));
    expect(e.photos, hasLength(1));
  });

  testWidgets(
    'daily sheet: spray and fertiliser reach the history, edits too',
    (t) async {
      final app = _app();
      await app.history.add('p', _h());
      await _pump(t, app, WorksheetScreen(today: _today));
      await _tap(t, 'sheet-add');
      // Picking is not a treatment.
      expect(find.byKey(const Key('sheet-history-Plot h')), findsNothing);
      await _tap(t, 'type-soilWork');
      await _tap(t, 'worker-Raju');
      await t.enterText(find.byKey(const Key('sheet-fertilizer')), 'NPK');
      await t.pump();
      // The only history is chosen already.
      await t.enterText(find.byKey(const Key('hist-dose-0')), '100 g');
      await _tap(t, 'sheet-save');
      final day = (await app.worksheet.list('p')).single;
      expect(day.type, WorkType.soilWork);
      expect(day.products, ['NPK']);
      var e = (await app.history.entries('p', 'h')).single;
      expect(e.kind, HistoryEntryKind.fertilizer);
      expect((e.title, e.quantity, e.workDayId), ('NPK', '100 g', day.id));

      // Editing keeps one line in the history.
      await _tap(t, 'edit-${day.id}');
      await t.enterText(find.byKey(const Key('hist-dose-0')), '150 g');
      await _tap(t, 'sheet-save');
      e = (await app.history.entries('p', 'h')).single;
      expect(e.quantity, '150 g');

      // Taken off: the sheet line stays, the history line goes.
      await _tap(t, 'edit-${day.id}');
      await _tap(t, 'sheet-history-Plot h');
      await _tap(t, 'sheet-save');
      expect(await app.history.entries('p', 'h'), isEmpty);
      expect(await app.worksheet.list('p'), hasLength(1));
    },
  );

  group('sharing with an advisor', () {
    const advisor = Profile(
      id: 'demo-advisor',
      name: 'Dr. Anitha',
      phone: '+91',
      role: UserRole.advisor,
      lang: 'en',
    );
    const planter = Profile(
      id: 'p',
      name: 'Joseph',
      phone: '+91',
      role: UserRole.planter,
      lang: 'en',
    );

    Future<AppState> twoFarms() async {
      final app = _app();
      for (final n in ['Upper', 'Lower']) {
        await app.farms.save(
          'p',
          FarmProfile(
            name: n,
            place: idukkiPlaces.first,
            crops: const {
              Crop.cardamom: CropPlot(ageYears: 2, acres: 1.5, plants: 600),
            },
          ),
        );
      }
      final farms = await app.farms.list('p');
      for (final (id, farm) in [
        ('u1', farms[0].id),
        ('u2', farms[0].id),
        ('l1', farms[1].id),
      ]) {
        await app.history.add('p', _h(id: id).copyWith(farmId: farm));
      }
      return app;
    }

    Future<List<String>> seen(AppState app) async => [
      for (final s in await app.historyShare.sharedWith('demo-advisor'))
        if (!s.history.id.startsWith('sample')) s.history.id,
    ];

    testWidgets('one plot, then a whole farm, then stop', (t) async {
      final app = await twoFarms();
      final farm = (await app.farms.list('p')).first;
      await _pump(t, app, HistoryListScreen(today: _today));
      await _tap(t, 'hist-share-list');
      await _tap(t, 'hist-what-Plot l1');
      await _tap(t, 'hist-share-send');
      expect(await seen(app), ['l1']);
      await t.pump(const Duration(seconds: 3)); // The message goes away.
      await t.pumpAndSettle();

      await _tap(t, 'hist-share-list');
      await _tap(t, 'hist-farm-${farm.id}');
      await _tap(t, 'hist-share-send');
      expect(await seen(app), unorderedEquals(['l1', 'u1', 'u2']));
      final s = (await app.historyShare.sharedWith('demo-advisor'))
          .firstWhere((s) => s.history.id == 'u1');
      expect((s.acres, s.plants), (1.5, 600));
      expect(s.farmLabel, contains('Upper'));

      final share = (await app.historyShare.shares('p'))
          .firstWhere((s) => s.farmId != null);
      await _tap(t, 'hist-share-list');
      await _tap(t, 'hist-stop-${share.id}');
      expect(await seen(app), ['l1']);
    });

    testWidgets('advisor asks, planter agrees, advisor sends advice', (
      t,
    ) async {
      final app = await twoFarms();
      (app.historyShare as DemoHistoryShareRepository).demoOwner = 'p';
      app.setProfile(advisor);
      final question = (await app.advisory.inbox(answered: false)).first;
      await _pump(t, app, CaseReplyScreen(item: question));
      await _tap(t, 'case-request-history');
      await t.enterText(
        find.byKey(const Key('hist-request-note')),
        'Need old sprays',
      );
      await _tap(t, 'hist-request-send');
      expect(find.byKey(const Key('case-request-status')), findsOneWidget);
      expect(await seen(app), isEmpty);

      app.setProfile(planter);
      await _pump(t, app, HistoryListScreen(key: UniqueKey(), today: _today));
      expect(find.text('Need old sprays'), findsOneWidget);
      final r = (await app.historyShare.requests('p')).single;
      await _tap(t, 'hist-request-share-${r.id}');
      await _tap(t, 'hist-what-Plot u2');
      await _tap(t, 'hist-share-send');
      expect(await app.historyShare.requests('p'), isEmpty);
      expect(find.text('Need old sprays'), findsNothing);

      app.setProfile(advisor);
      await _pump(t, app, SharedHistoriesScreen(key: UniqueKey()));
      expect(find.byKey(const Key('shared-Plot u1')), findsNothing);
      await _tap(t, 'shared-Plot u2');
      await t.enterText(find.byKey(const Key('shared-advice')), 'Add lime');
      await t.pump();
      await _tap(t, 'shared-send');
      final e = (await app.history.entries('p', 'u2')).single;
      expect(e.kind, HistoryEntryKind.advice);
      expect((e.title, e.note), ('Dr. Anitha', 'Add lime'));
    });

    testWidgets('a declined request shows nothing to the advisor', (t) async {
      final app = await twoFarms();
      final share = app.historyShare as DemoHistoryShareRepository
        ..demoOwner = 'p';
      await share.request((id: 'demo-advisor', name: 'Dr'), 'c1', '');
      await _pump(t, app, HistoryListScreen(today: _today));
      final r = (await share.requests('p')).single;
      await _tap(t, 'hist-request-decline-${r.id}');
      expect(await share.requests('p'), isEmpty);
      expect(await seen(app), isEmpty);
      expect(
        await share.requestStatus('demo-advisor', 'c1'),
        HistoryRequestStatus.declined,
      );
    });

    testWidgets('new history: the only farm is chosen already', (t) async {
      final app = _app();
      final f = await app.farms.save(
        'p',
        FarmProfile(place: idukkiPlaces.first, crops: const {}),
      );
      await _pump(t, app, HistoryFormScreen(today: _today));
      await t.enterText(find.byKey(const Key('hist-name')), 'A');
      await t.pump();
      await _tap(t, 'hist-save');
      expect((await app.history.list('p')).single.farmId, f.id);
    });
  });
  test('doses of several medicines in one text', () {
    const names = ['Quinalphos', 'COC'];
    String dose(String n) => n == 'COC' ? '2 g' : '2 ml ';
    final text = joinDoses(names, dose);
    expect(text, 'Quinalphos: 2 ml\nCOC: 2 g');
    expect(doseOf(text, names, 'COC'), '2 g');
    expect(joinDoses(['COC'], dose), '2 g');
    expect(joinDoses(names, (_) => ''), '');
  });

  testWidgets('spray mix: a dose for each medicine and litres per plant', (
    t,
  ) async {
    final app = _app();
    await app.history.add('p', _h());
    await _pump(t, app, HistoryScreen(history: _h(), today: _today));
    await _tap(t, 'hist-add-record');
    await t.enterText(
      find.byKey(const Key('hist-record-title')),
      'Quinalphos, COC',
    );
    await t.pump();
    await t.enterText(find.byKey(const Key('hist-dose-0')), '2 ml');
    await t.enterText(find.byKey(const Key('hist-dose-1')), '2 g');
    await t.enterText(find.byKey(const Key('hist-water')), '200');
    await t.enterText(find.byKey(const Key('hist-plants')), '100');
    await t.pump();
    expect(_text(t, 'hist-per-plant'), '2.0 litres per plant');
    await _tap(t, 'hist-record-save');
    final e = (await app.history.entries('p', 'h')).single;
    expect(e.quantity, 'Quinalphos: 2 ml\nCOC: 2 g');
    expect((e.waterL, e.plants, e.litresPerPlant), (200.0, 100, 2.0));
    expect(HistoryEntry.fromRow(e.toRow('p')).waterL, 200);
    expect(find.text('Water: 200 litres'), findsOneWidget);
  });

  testWidgets('irrigation needs litres or hours', (t) async {
    final app = _app();
    await app.history.add('p', _h());
    await _pump(t, app, HistoryScreen(history: _h(), today: _today));
    await _tap(t, 'hist-add-record');
    await _tap(t, 'hist-record-water');
    final save = find.byKey(const Key('hist-record-save'));
    expect(t.widget<FilledButton>(save).onPressed, isNull);
    await t.enterText(find.byKey(const Key('hist-hours')), '3');
    await t.pump();
    await _tap(t, 'hist-record-save');
    final e = (await app.history.entries('p', 'h')).single;
    expect((e.kind, e.hours, e.waterL), (HistoryEntryKind.water, 3.0, null));
  });

  testWidgets('sheet asks for a history when they are on two farms', (t) async {
    final app = _app();
    for (final id in ['a', 'b']) {
      await app.history.add('p', _h(id: id).copyWith(farmId: 'farm-$id'));
    }
    await _pump(t, app, WorksheetScreen(today: _today));
    await _tap(t, 'sheet-add');
    await _tap(t, 'type-spraying');
    expect(find.byKey(const Key('sheet-pick-history')), findsOneWidget);
    expect(find.byKey(const Key('hist-water')), findsNothing);
    await _tap(t, 'sheet-history-Plot b');
    expect(find.byKey(const Key('hist-water')), findsOneWidget);
  });

  group('my advisor', () {
    const advisor = Profile(
      id: 'demo-advisor',
      name: 'Dr. Anitha',
      phone: '+91',
      role: UserRole.advisor,
      lang: 'en',
    );
    const planter = Profile(
      id: 'p',
      name: 'Joseph',
      phone: '+91',
      role: UserRole.planter,
      lang: 'en',
    );

    Future<(AppState, String, String)> twoFarms() async {
      final app = _app();
      for (final n in ['Upper', 'Lower']) {
        await app.farms.save(
          'p',
          FarmProfile(name: n, place: idukkiPlaces.first, crops: const {}),
        );
      }
      final [a, b] = await app.farms.list('p');
      await app.history.add('p', _h(id: 'u').copyWith(farmId: a.id));
      await app.history.add('p', _h(id: 'l').copyWith(farmId: b.id));
      return (app, a.id!, b.id!);
    }

    Future<List<String>> seen(AppState app) async => [
      for (final s in await app.historyShare.sharedWith('demo-advisor'))
        if (s.ownerId == 'p') s.history.id,
    ];

    testWidgets('one farm: nothing before accepting, nothing after stop', (
      t,
    ) async {
      final (app, upper, _) = await twoFarms();
      await _pump(t, app, const MyAdvisorScreen());
      await _tap(t, 'myadv-some');
      // A farm must be chosen first.
      final save = find.byKey(const Key('myadv-save'));
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      await _tap(t, 'myadv-farm-$upper');
      await _tap(t, 'myadv-save');
      expect(_text(t, 'myadv-status'), contains('Waiting for'));
      expect(await seen(app), isEmpty);

      app.setProfile(advisor);
      await _pump(t, app, const MyPlantersScreen());
      await _tap(t, 'planter-accept-p');
      expect(await seen(app), ['u']);
      await _tap(t, 'planter-p');
      expect(find.byKey(const Key('planter-history-Plot u')), findsOneWidget);
      expect(find.byKey(const Key('planter-history-Plot l')), findsNothing);

      app.setProfile(planter);
      await _pump(t, app, MyAdvisorScreen(key: UniqueKey()));
      await _tap(t, 'myadv-change');
      await _tap(t, 'myadv-all');
      await _tap(t, 'myadv-save');
      expect(await seen(app), unorderedEquals(['u', 'l']));
      await _tap(t, 'myadv-stop');
      await _tap(t, 'hist-delete-yes');
      expect(await seen(app), isEmpty);
      expect(await app.myAdvisor.link('p'), isNull);
    });

    Future<AppState> linked() async {
      final (app, _, _) = await twoFarms();
      await app.myAdvisor.setAdvisor('p', (
        id: 'demo-advisor',
        name: 'Dr. Anitha',
        full: false,
      ), allFarms: true);
      final p = (await app.myAdvisor.planters('demo-advisor'))
          .firstWhere((p) => p.ownerId == 'p');
      await app.myAdvisor.accept(p);
      return app;
    }

    testWidgets('a suggestion is done, goes into the history and back', (
      t,
    ) async {
      final app = await linked();
      app.setProfile(advisor);
      await _pump(t, app, const MyPlantersScreen());
      await _tap(t, 'planter-p');
      await _tap(t, 'planter-history-Plot u');
      await _tap(t, 'shared-suggest');
      await t.enterText(find.byKey(const Key('suggest-title')), 'Quinalphos');
      await t.pump();
      expect(_text(t, 'myadv-wait'), contains('Spices Board'));
      await t.enterText(find.byKey(const Key('suggest-dose')), '2 ml');
      await t.enterText(find.byKey(const Key('suggest-water')), '200');
      await _tap(t, 'suggest-due');
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      await _tap(t, 'suggest-send');
      expect((await app.todo.list(planter)).single.title, 'Quinalphos');

      app.setProfile(planter);
      await _pump(t, app, const Scaffold(body: MyAdvisorCard()));
      expect(find.text('Suggestions to do: 1'), findsOneWidget);
      await _tap(t, 'my-advisor-entry');
      await _tap(t, 'suggestion-Quinalphos');
      await t.enterText(
        find.byKey(const Key('suggestion-text')),
        'Which brand?',
      );
      await t.pump();
      await _tap(t, 'suggestion-say');
      expect(find.text('Which brand?'), findsOneWidget);
      await _tap(t, 'suggestion-done');
      // Everything is filled in already.
      await _tap(t, 'hist-record-save');
      expect(_text(t, 'suggestion-status'), 'Done');
      final e = (await app.history.entries('p', 'u')).single;
      expect((e.title, e.quantity, e.waterL), ('Quinalphos', '2 ml', 200.0));
      expect((await app.todo.list(planter)).single.doneDays, isNotEmpty);

      await app.history.saveEntry(
        'p',
        HistoryEntry(
          id: 'r',
          historyId: 'u',
          day: _today,
          kind: HistoryEntryKind.result,
          outcome: HistoryOutcome.better,
          aboutId: e.id,
        ),
      );
      final s = (await app.myAdvisor.suggestions('p')).single;
      expect(s.outcome, HistoryOutcome.better);
    });

    testWidgets('not doing it, with a reason; the advisor takes one back', (
      t,
    ) async {
      final app = await linked();
      for (final title in ['Lime', 'Shade']) {
        await app.myAdvisor.send(
          Suggestion(
            id: title,
            ownerId: 'p',
            advisorId: advisor.id,
            advisorName: advisor.name,
            kind: title == 'Lime' ? SuggestionKind.soil : SuggestionKind.other,
            title: title,
            createdAt: _today,
          ),
        );
      }
      await _pump(t, app, const MyAdvisorScreen());
      await _tap(t, 'suggestion-Lime');
      await _tap(t, 'suggestion-decline');
      await t.enterText(find.byKey(const Key('decline-why')), 'No lime here');
      await _tap(t, 'decline-send');
      expect(_text(t, 'suggestion-status'), 'Not doing');
      expect(find.text('No lime here'), findsOneWidget);

      app.setProfile(advisor);
      final shade = (await app.myAdvisor.suggestions('p'))
          .firstWhere((s) => s.open);
      await _pump(t, app, SuggestionScreen(suggestion: shade, asAdvisor: true));
      await _tap(t, 'suggestion-withdraw');
      expect(find.byKey(const Key('suggestion-withdraw')), findsNothing);
      expect(
        (await app.myAdvisor.suggestions('p')).where((s) => s.open),
        isEmpty,
      );
    });
  });

  test('old and new addresses of question photos give one path', () {
    for (final u in [
      'https://x.supabase.co/storage/v1/object/public/case-photos/u1/1_0.jpg',
      'https://x.supabase.co/storage/v1/object/sign/case-photos/u1/1_0.jpg?token=a',
      'u1/1_0.jpg',
    ]) {
      expect(SupabaseAdvisoryRepository.photoPath(u), 'u1/1_0.jpg');
    }
  });
}
