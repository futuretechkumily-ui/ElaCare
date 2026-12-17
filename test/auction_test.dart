import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/auction/auction.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'sample prices are newest first, skip Sundays and stay realistic',
    () async {
      final repo = DemoAuctionRepository(today: DateTime(2026, 12, 14));
      final c = await repo.recent(Crop.cardamom);
      expect(c.first.day, DateTime(2026, 12, 14));
      expect(c.every((p) => p.day.weekday != DateTime.sunday), isTrue);
      for (var i = 1; i < c.length; i++) {
        expect(c[i].day.isBefore(c[i - 1].day), isTrue);
      }
      expect(c.every((p) => p.avgPrice > 1500 && p.avgPrice < 4000), isTrue);
      final pepper = await repo.recent(Crop.pepper, days: 2);
      expect(
        pepper.every((p) => p.avgPrice > 400 && p.avgPrice < 1000),
        isTrue,
      );
    },
  );

  test('day change percent', () {
    AuctionPrice p(double v) =>
        AuctionPrice(day: DateTime(2026), crop: Crop.pepper, avgPrice: v);
    expect(dayChangePercent([p(110), p(100)]), closeTo(10, 0.001));
    expect(dayChangePercent([p(100)]), isNull);
  });

  test('parses a Supabase row', () {
    final p = AuctionPrice.fromRow({
      'day': '2026-12-14',
      'crop': 'cardamom',
      'avg_price': 2450.5,
      'max_price': 3000,
      'lots_sold': 210,
      'quantity_kg': 51234.5,
      'source': 'Spices Board',
    });
    expect(p.crop, Crop.cardamom);
    expect(p.maxPrice, 3000);
  });

  for (final role in [UserRole.planter, UserRole.buyer]) {
    testWidgets('${role.name} opens auction prices', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      final state =
          AppState(
              auth: DemoAuthService(),
              market: DemoMarketRepository(),
              isDemo: true,
            )
            ..setLanguage(AppLang.en)
            ..setProfile(
              Profile(
                id: 'u',
                name: 'Mani',
                phone: '+91',
                role: role,
                lang: 'en',
              ),
            );
      await tester.pumpWidget(HighRangeApp(state: state));
      await tester.pumpAndSettle();
      final entry = find.byKey(
        Key(role == UserRole.planter ? 'auction-card' : 'feature-auction'),
      );
      await tester.scrollUntilVisible(
        entry,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      if (role == UserRole.planter) {
        expect(find.byKey(const Key('auction-cardamom')), findsOneWidget);
      }
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('latest-avg')), findsOneWidget);
      // Both of the day's cardamom auctions are shown under the average.
      expect(find.byKey(const Key('auction-session-0')), findsOneWidget);
      expect(find.textContaining('(sample)'), findsNWidgets(2));
      expect(
        find.text('Demo: sample prices, not real auction results'),
        findsWidgets,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('trend-chart')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('trend-chart')), findsOneWidget);
      await tester.tap(find.byKey(const Key('tab-pepper')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('latest-avg')), findsOneWidget);
    });
  }
}
