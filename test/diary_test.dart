import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/diary/diary.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/worksheet/worksheet.dart';
import 'package:material_ui/material_ui.dart';

DiaryEntry _e(DiaryCategory c, double a, DateTime d) =>
    DiaryEntry(id: '$c$a', day: d, category: c, amount: a);

void main() {
  test('month summary adds up income, expense and categories', () {
    final dec = DateTime(2026, 12, 3);
    final all = [
      _e(DiaryCategory.labour, 4000, dec),
      _e(DiaryCategory.labour, 1000, dec),
      _e(DiaryCategory.fertilizer, 2000, dec),
      _e(DiaryCategory.cardamomSale, 50000, dec),
      _e(DiaryCategory.labour, 9999, DateTime(2026, 11, 30)),
    ];
    final s = MonthSummary(inMonth(all, DateTime(2026, 12)));
    expect(s.expense, 7000);
    expect(s.income, 50000);
    expect(s.balance, 43000);
    expect(s.byCategory[DiaryCategory.labour], 5000);
  });

  test('every category has a name in all languages', () {
    for (final c in DiaryCategory.values) {
      for (final l in AppLang.values) {
        expect(tr('cat.${c.name}', l), isNot('cat.${c.name}'));
      }
    }
  });

  test('parses a Supabase row', () {
    final e = DiaryEntry.fromRow({
      'id': 'x',
      'day': '2026-12-14',
      'is_income': true,
      'category': 'pepperSale',
      'amount': 6800,
      'crop': 'pepper',
      'note': null,
    });
    expect(e.isIncome, isTrue);
    expect(e.amount, 6800);
  });

  testWidgets('planter adds an expense and the month total changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final today = DateTime.now();
    final state =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
            diary: DemoDiaryRepository(today: today),
            worksheet: DemoWorksheetRepository(seed: false),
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
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('feature-diary')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('feature-diary')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feature-diary')));
    await tester.pumpAndSettle();

    final month = MonthSummary(
      inMonth(await state.diary.list('p'), DateTime(today.year, today.month)),
    );
    String spent() =>
        tester.widget<Text>(find.byKey(const Key('sum-spent'))).data!;
    expect(spent(), contains(month.expense.round().toString().substring(0, 1)));

    await tester.tap(find.byKey(const Key('diary-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cat-transport')));
    await tester.enterText(find.byKey(const Key('diary-amount')), '500');
    await tester.pump();
    await tester.tap(find.byKey(const Key('diary-save')));
    await tester.pumpAndSettle();

    final after = MonthSummary(
      inMonth(await state.diary.list('p'), DateTime(today.year, today.month)),
    );
    expect(after.expense, month.expense + 500);
    expect(after.byCategory[DiaryCategory.transport], 500);
    expect(find.text('Transport'), findsWidgets);

    await tester.tap(find.byKey(const Key('month-prev')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('month-label')), findsOneWidget);
  });
}
