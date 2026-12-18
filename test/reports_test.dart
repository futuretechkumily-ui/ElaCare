import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/diary/diary.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/diary/diary_screen.dart';
import 'package:highrange_agri/screens/worksheet/sheet_report_screen.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/worksheet/worksheet.dart';
import 'package:material_ui/material_ui.dart';

const _planter = Profile(
  id: 'p',
  name: 'Joseph',
  phone: '+91',
  role: UserRole.planter,
  lang: 'en',
);

WorkDay _w(
  DateTime d,
  WorkType t,
  List<String> who,
  double wage, {
  double? kg,
}) =>
    WorkDay(id: '$d$t', day: d, type: t, workers: who, wage: wage, greenKg: kg);

class _Diary extends DemoDiaryRepository {
  _Diary(this.items);
  final List<DiaryEntry> items;
  @override
  Future<List<DiaryEntry>> list(String planterId) async => items;
}

class _Sheet extends DemoWorksheetRepository {
  _Sheet(this.items) : super(seed: false);
  final List<WorkDay> items;
  @override
  Future<List<WorkDay>> list(String ownerId) async => items;
}

AppState _state({
  List<DiaryEntry> diary = const [],
  List<WorkDay> sheet = const [],
}) =>
    AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        isDemo: true,
        diary: _Diary(diary),
        worksheet: _Sheet(sheet),
      )
      ..setLanguage(AppLang.en)
      ..setProfile(_planter);

Future<void> _show(WidgetTester t, AppState s, Widget screen) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: AppScope(state: s, child: screen),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  final sheet = [
    _w(DateTime(2026, 1, 5), WorkType.picking, ['Raju', 'Selvi'], 700, kg: 40),
    // Raju twice on one day counts once, at the higher wage.
    _w(DateTime(2026, 1, 5), WorkType.spraying, ['Raju'], 900),
    _w(DateTime(2026, 3, 2), WorkType.soilWork, ['Selvi'], 650),
    _w(DateTime(2025, 12, 30), WorkType.picking, ['Raju'], 700),
  ];

  test('period helpers move by week, month and year', () {
    final d = DateTime(2026, 3, 18); // Wednesday
    expect(periodStart(SheetPeriod.week, d), DateTime(2026, 3, 16));
    expect(periodStart(SheetPeriod.month, d), DateTime(2026, 3));
    expect(periodStart(SheetPeriod.year, d), DateTime(2026));
    expect(
      periodShift(SheetPeriod.month, DateTime(2026, 12), 1),
      DateTime(2027),
    );
    expect(periodShift(SheetPeriod.year, DateTime(2026), -1), DateTime(2025));
  });

  test('year report adds wages per worker and per kind of work', () {
    final r = SheetReport(sheet, DateTime(2026), DateTime(2027));
    expect(r.totalWages, 900 + 700 + 650);
    expect(r.workerDays, 3);
    expect(r.greenKg, 40);
    expect(r.kgPerWorkerDay, 20);
    expect(r.wagesByType[WorkType.picking], 1400);
    final raju = r.workers.firstWhere((w) => w.name == 'Raju');
    expect(raju.days, 1);
    expect(raju.wages, 900);
  });

  testWidgets('wage report switches between month and year', (t) async {
    await _show(
      t,
      _state(sheet: sheet),
      SheetReportScreen(all: sheet, today: DateTime(2026, 1, 20)),
    );
    expect(find.text('January 2026'), findsOneWidget);
    expect(find.byKey(const Key('report-wages')), findsOneWidget);
    expect(
      (t.widget(find.byKey(const Key('report-wages'))) as Text).data,
      contains('1,600'),
    );
    await t.tap(find.byKey(const Key('period-year')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('report-label')), findsOneWidget);
    expect(
      (t.widget(find.byKey(const Key('report-wages'))) as Text).data,
      contains('2,250'),
    );
    expect(find.byKey(const Key('share-wa-sheet')), findsOneWidget);
    await t.tap(find.byKey(const Key('report-prev')));
    await t.pumpAndSettle();
    expect(find.text('2025'), findsOneWidget);
  });

  testWidgets('expense year report shows each category with percent', (
    t,
  ) async {
    final diary = [
      DiaryEntry(
        id: 'a',
        day: DateTime.now(),
        category: DiaryCategory.pesticide,
        amount: 3000,
      ),
      DiaryEntry(
        id: 'b',
        day: DateTime.now(),
        category: DiaryCategory.fertilizer,
        amount: 1000,
      ),
    ];
    final now = DateTime.now();
    final wages = [
      _w(now, WorkType.picking, ['Raju'], 1000),
    ];
    await _show(t, _state(diary: diary, sheet: wages), const DiaryScreen());
    await t.tap(find.byKey(const Key('diary-year-mode')));
    await t.pumpAndSettle();
    expect(find.text('${now.year}'), findsWidgets);
    // 3000 of 5000 (with 1000 wages from the daily sheet).
    expect(find.text('60.0%'), findsWidgets);
    expect(find.text('Wages (daily sheet)'), findsWidgets);
    await t.tap(find.byKey(const Key('diary-with-sheet')));
    await t.pumpAndSettle();
    expect(find.text('75.0%'), findsWidgets);
    expect(find.text('Month by month'), findsOneWidget);
  });

  testWidgets('signed-in user changes the app language in My account', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = _state();
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('account')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('account-language')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lang-ml')));
    await t.pumpAndSettle();
    expect(s.lang, AppLang.ml);
    expect(s.profile!.lang, 'ml');
    expect(find.text('ആപ്പിന്റെ ഭാഷ'), findsOneWidget);
  });
}
