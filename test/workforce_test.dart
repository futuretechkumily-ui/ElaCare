import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/workforce/phrasebook.dart';
import 'package:highrange_agri/workforce/speaker.dart';
import 'package:highrange_agri/workforce/workforce.dart';
import 'package:material_ui/material_ui.dart';

const _planter = Profile(
  id: 'p',
  name: 'Joseph',
  phone: '+91',
  role: UserRole.planter,
  lang: 'ml',
);
const _worker = Profile(
  id: 'w',
  name: 'Sunil',
  phone: '+91',
  role: UserRole.worker,
  lang: 'hi',
);

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

void main() {
  test('every phrase exists in all four languages', () {
    for (final p in [
      ...instructions,
      ...deadlines,
      ...replies,
      ...extras,
      ...timedDeadlines,
    ]) {
      expect(p.text.keys.toSet(), AppLang.values.toSet(), reason: p.id);
    }
    final msg = composeInstruction(
      instructions.first,
      block: 'Block B',
      deadline: deadlines.first,
    );
    for (final l in AppLang.values) {
      expect(msg[l], contains('Block B'), reason: l.name);
    }
  });

  test('worker joins with code, receives and completes a task', () async {
    final repo = DemoWorkforceRepository();
    expect(await repo.join('000000', _worker), isFalse);
    expect(await repo.join('123456', _worker), isTrue);
    final farm = (await repo.workerFarm('w'))!;
    await repo.send(
      farm,
      _planter,
      composeInstruction(instructions[2], block: 'A'),
    );
    final task = (await repo.messages(farm)).lastWhere((m) => !m.fromWorker);
    await repo.markDone(task.id);
    expect(
      (await repo.messages(farm)).firstWhere((m) => m.id == task.id).doneAt,
      isNotNull,
    );
    await repo.checkIn(farm, _worker);
    expect(
      (await repo.workers(farm)).firstWhere((w) => w.id == 'w').checkedInToday,
      isTrue,
    );
  });

  testWidgets('planter sends an instruction that is previewed in Hindi', (
    tester,
  ) async {
    phone(tester);
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
            speaker: SilentSpeaker(),
          )
          ..setLanguage(AppLang.en)
          ..setProfile(_planter);
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('feature-workers')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('feature-workers')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feature-workers')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('join-code')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('send-instruction')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    final hi = tester.widget<Text>(find.byKey(const Key('preview-hi'))).data!;
    expect(hi, isNotEmpty);
    // Twice: the first jump builds the rows below and the list grows.
    await tester.ensureVisible(find.byKey(const Key('send-instruction')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('send-instruction')));
    await tester.tap(find.byKey(const Key('send-instruction')));
    await tester.pumpAndSettle();
    final farm = (await state.workforce.farmOf('p'))!;
    expect((await state.workforce.messages(farm)).last.textIn(AppLang.hi), hi);
  });

  testWidgets('worker joins, listens in Hindi and marks a task done', (
    tester,
  ) async {
    phone(tester);
    final speaker = SilentSpeaker();
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
            speaker: speaker,
          )
          ..setLanguage(AppLang.hi)
          ..setProfile(_worker);
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('farm-code')), '123456');
    await tester.tap(find.byKey(const Key('join-farm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('check-in')));
    await tester.pumpAndSettle();
    expect(await state.workforce.checkedInToday('farm-demo', 'w'), isTrue);

    final listen = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('listen-'),
    );
    final before = listen.evaluate().length;
    expect(before, greaterThan(0));
    await tester.tap(listen.first);
    await tester.pump();
    expect(speaker.spoken.single.$2, AppLang.hi);

    final done = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('done-'),
    );
    await tester.ensureVisible(done.first);
    await tester.tap(done.first);
    await tester.pumpAndSettle();
    expect(listen.evaluate().length, before - 1);
  });
}
