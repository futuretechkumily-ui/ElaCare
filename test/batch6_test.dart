import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/family/family.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/labour/labour.dart' hide WorkType;
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/market/models.dart';
import 'package:highrange_agri/screens/common/load_error.dart';
import 'package:highrange_agri/screens/common/voice_widgets.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/voice/voice_input.dart';
import 'package:highrange_agri/workforce/speaker.dart';
import 'package:highrange_agri/worksheet/worksheet.dart';
import 'package:material_ui/material_ui.dart';

const _owner = Profile(
  id: 'owner-1',
  name: 'Mathew',
  phone: '+919000000011',
  role: UserRole.planter,
  lang: 'en',
);
const _son = Profile(
  id: 'son-1',
  name: 'Jose',
  phone: '+919000000022',
  role: UserRole.worker,
  lang: 'en',
);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

AppState _state(
  Profile p, {
  bool simple = false,
  FamilyRepository? family,
  Speaker? speaker,
  VoiceInput? voice,
}) =>
    AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        isDemo: true,
        simpleHome: simple,
        family: family,
        speaker: speaker,
        voice: voice,
      )
      ..setLanguage(AppLang.en)
      ..setProfile(p);

Future<void> _scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

void main() {
  group('simple home', () {
    testWidgets('four big buttons, the rest under More', (t) async {
      _phone(t);
      final s = _state(_owner, simple: true);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      for (final k in ['big-price', 'big-doctor', 'big-sell', 'big-sheet']) {
        expect(find.byKey(Key(k)), findsOneWidget);
      }
      expect(find.byKey(const Key('feature-soil')), findsNothing);
      await _scrollTo(t, find.byKey(const Key('home-more')));
      await t.tap(find.byKey(const Key('home-more')));
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const Key('feature-soil')));
      expect(find.byKey(const Key('feature-soil')), findsOneWidget);
    });

    testWidgets('big button opens the daily sheet', (t) async {
      _phone(t);
      final s = _state(_owner, simple: true);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('big-sheet')));
      await t.pumpAndSettle();
      expect(find.text(tr('sheet.title', AppLang.en)), findsWidgets);
    });

    testWidgets('switch in My account turns it off', (t) async {
      _phone(t);
      final s = _state(_owner, simple: true);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('account')));
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const Key('account-simple-home')));
      await t.tap(
        find.descendant(
          of: find.byKey(const Key('account-simple-home')),
          matching: find.byType(Switch),
        ),
      );
      await t.pumpAndSettle();
      expect(s.simpleHome, isFalse);
    });
  });

  group('voice', () {
    testWidgets('price card reads the price aloud', (t) async {
      _phone(t);
      final speaker = SilentSpeaker();
      final s = _state(_owner, speaker: speaker);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const Key('speak-price')));
      await t.tap(find.byKey(const Key('speak-price')));
      await t.pumpAndSettle();
      expect(speaker.spoken.single.$1, contains('rupees a kilo'));
      expect(speaker.spoken.single.$2, AppLang.en);
    });

    testWidgets('no voice on the phone shows a hint', (t) async {
      _phone(t);
      final speaker = SilentSpeaker()..missing.add(AppLang.en);
      final s = _state(_owner, speaker: speaker);
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('speak-home')));
      await t.pumpAndSettle();
      expect(speaker.spoken, isEmpty);
      expect(find.text(tr('wf.noVoice', AppLang.en)), findsOneWidget);
    });

    testWidgets('mic adds spoken words to the field', (t) async {
      final voice = FakeVoiceInput('leaves turning yellow');
      final s = _state(_owner, voice: voice);
      final c = TextEditingController(text: 'Block 2:');
      await t.pumpWidget(
        AppScope(
          state: s,
          child: MaterialApp(
            home: Scaffold(
              body: TextField(
                controller: c,
                decoration: InputDecoration(
                  suffixIcon: MicButton(key: const Key('mic'), controller: c),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const Key('mic')));
      await t.pumpAndSettle();
      expect(c.text, 'Block 2: leaves turning yellow');
      expect(voice.heard, [AppLang.en]);

      voice.answer = null;
      await t.tap(find.byKey(const Key('mic')));
      await t.pumpAndSettle();
      expect(c.text, 'Block 2: leaves turning yellow');
      expect(find.text(tr('voice.nothing', AppLang.en)), findsOneWidget);
    });
  });

  group('family helper', () {
    testWidgets('owner adds a helper; helper opens and leaves the account', (
      t,
    ) async {
      _phone(t);
      final family = DemoFamilyRepository();

      // Owner adds the son.
      final owner = _state(_owner, family: family);
      await t.pumpWidget(HighRangeApp(state: owner));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('account')));
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const Key('account-family')));
      await t.tap(find.byKey(const Key('account-family')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('fam-name')), 'Jose');
      await t.enterText(find.byKey(const Key('fam-phone')), '90000 00022');
      await t.tap(find.byKey(const Key('fam-add')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('helper-9000000022')), findsOneWidget);

      // Own number is refused.
      await t.enterText(find.byKey(const Key('fam-name')), 'Me');
      await t.enterText(find.byKey(const Key('fam-phone')), '9000000011');
      await t.tap(find.byKey(const Key('fam-add')));
      await t.pumpAndSettle();
      expect(find.text(tr('fam.errSelf', AppLang.en)), findsOneWidget);

      // The son signs in on his phone and opens the account.
      final son = _state(_son, family: family);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(HighRangeApp(state: son));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('account')));
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const Key('account-family')));
      await t.tap(find.byKey(const Key('account-family')));
      await t.pumpAndSettle();
      await _scrollTo(t, find.byKey(const Key('helped-open-owner-1')));
      await t.tap(find.byKey(const Key('helped-open-owner-1')));
      await t.pumpAndSettle();
      expect(son.acting, isTrue);
      expect(son.profile!.id, 'owner-1');
      expect(son.ownProfile!.id, 'son-1');
      expect(find.byKey(const Key('acting-banner')), findsOneWidget);
      expect(find.textContaining('Mathew'), findsWidgets);

      // Helpers cannot delete the owner's account.
      await t.tap(find.byKey(const Key('account')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('delete-account')), findsNothing);
      await t.pageBack();
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('acting-back')));
      await t.pumpAndSettle();
      expect(son.acting, isFalse);
      expect(son.profile!.id, 'son-1');
      expect(find.byKey(const Key('acting-banner')), findsNothing);
    });

    test('owner removes a helper; the helper no longer sees it', () async {
      final family = DemoFamilyRepository()..rememberOwner(_owner);
      await family.addHelper('owner-1', 'Jose', '9000000022');
      expect(await family.helpedAccounts(_son), hasLength(1));
      final h = (await family.helpers('owner-1')).single;
      await family.removeHelper(h.id);
      expect(await family.helpedAccounts(_son), isEmpty);
    });

    test('at most 3 helpers', () async {
      final family = DemoFamilyRepository()..rememberOwner(_owner);
      for (var i = 1; i <= maxHelpers; i++) {
        await family.addHelper('owner-1', 'H$i', '900000003$i');
      }
      expect(
        () => family.addHelper('owner-1', 'H4', '9000000039'),
        throwsStateError,
      );
    });

    test('phone numbers are read as 10 digits', () {
      expect(phoneDigits10('+91 90000 00022'), '9000000022');
      expect(phoneDigits10('12345'), isNull);
      expect(phoneDigits10('1234567890'), isNull);
    });
  });

  group('batch 5 rules', () {
    test('a lot closes 3 idle days after the last activity', () async {
      var now = DateTime(2026, 12, 19, 9);
      final repo = DemoMarketRepository(clock: () => now, seed: false);
      final lot = await repo.createLot(
        const LotDraft(
          quantityKg: 100,
          sizeGrade: '8 mm bold',
          colour: 'dark_green',
          place: 'Kumily',
        ),
        _owner,
      );
      expect(lot.closesAt, now.add(lotIdleLimit));
      now = now.add(const Duration(days: 2, hours: 23));
      expect((await repo.myLots('owner-1')).single.status, LotStatus.open);
      now = now.add(const Duration(hours: 2));
      final closed = (await repo.myLots('owner-1')).single;
      expect(closed.status, LotStatus.withdrawn);
      expect(closed.autoClosed, isTrue);
      await repo.reopenLot(closed);
      final again = (await repo.myLots('owner-1')).single;
      expect(again.status, LotStatus.open);
      expect(again.closesAt, now.add(lotIdleLimit));
    });

    test('custom job needs a name', () {
      JobDraft draft(String? name) => JobDraft(
        workType: otherWork,
        workersNeeded: 2,
        startDate: DateTime(2026, 12, 20),
        days: 1,
        wage: 600,
        place: 'Kumily',
        customWork: name,
      );
      expect(
        () => checkJob(draft(''), defaultWorkTypes, openJobs: 0, limit: 1),
        throwsA(isA<LabourRuleError>()),
      );
      checkJob(draft('Fence repair'), defaultWorkTypes, openJobs: 0, limit: 1);
    });

    test('worker statement: days, wages, advances, balance', () {
      final start = DateTime(2026, 12, 1);
      final end = DateTime(2027, 1, 1);
      final days = [
        for (var d = 1; d <= 3; d++)
          WorkDay(
            id: 'w$d',
            day: DateTime(2026, 12, d),
            type: WorkType.picking,
            workers: const ['Ravi', 'Mani'],
            wage: 600,
          ),
      ];
      final s = WorkerStatement(
        name: 'Ravi',
        all: days,
        advances: [
          Advance(
            id: 'a1',
            worker: 'Ravi',
            day: DateTime(2026, 12, 2),
            amount: 500,
          ),
          Advance(
            id: 'a2',
            worker: 'Mani',
            day: DateTime(2026, 12, 2),
            amount: 900,
          ),
          Advance(
            id: 'a3',
            worker: 'Ravi',
            day: DateTime(2026, 11, 2),
            amount: 900,
          ),
        ],
        start: start,
        end: end,
      );
      expect(s.days, 3);
      expect(s.wages, 1800);
      expect(s.advanceTotal, 500);
      expect(s.balance, 1300);
    });

    testWidgets('load error shows retry and runs it', (t) async {
      var tries = 0;
      final s = _state(_owner);
      await t.pumpWidget(
        AppScope(
          state: s,
          child: MaterialApp(
            home: Scaffold(
              body: LoadError(
                error: Exception('SocketException: failed host lookup'),
                onRetry: () => tries++,
              ),
            ),
          ),
        ),
      );
      expect(find.text(tr('err.offline', AppLang.en)), findsOneWidget);
      await t.tap(find.byKey(const Key('load-retry')));
      expect(tries, 1);
    });
  });
}
