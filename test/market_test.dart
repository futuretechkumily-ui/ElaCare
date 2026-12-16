import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/market/models.dart';
import 'package:highrange_agri/screens/market/lot_widgets.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/util/format.dart';
import 'package:material_ui/material_ui.dart';

const planter = Profile(
  id: 'p1',
  name: 'Joseph',
  phone: '+919447012345',
  role: UserRole.planter,
  lang: 'ml',
);
const buyer = Profile(
  id: 'b1',
  name: 'Malanadu Spices',
  phone: '+919447000000',
  role: UserRole.buyer,
  lang: 'en',
);

void main() {
  group('formatInr', () {
    test('Indian grouping', () {
      expect(formatInr(0), '₹0');
      expect(formatInr(999), '₹999');
      expect(formatInr(2410), '₹2,410');
      expect(formatInr(602500), '₹6,02,500');
      expect(formatInr(12345678), '₹1,23,45,678');
    });
    test('parseNumber', () {
      expect(parseNumber(' 2,410 '), 2410);
      expect(parseNumber('abc'), isNull);
    });
  });

  group('DemoMarketRepository', () {
    test('accepting a quote sells the lot and rejects the others', () async {
      final repo = DemoMarketRepository(seed: false);
      final lot = await repo.createLot(
        const LotDraft(
          quantityKg: 250,
          sizeGrade: '8 mm bold',
          colour: 'dark_green',
          place: 'Vandanmedu',
          askingPrice: 2400,
        ),
        planter,
      );
      expect(lot.code, startsWith('EC-'));
      expect(await repo.openLots(), hasLength(1));

      await repo.submitQuote(
        QuoteDraft(
          lotId: lot.id,
          pricePerKg: 2500,
          quantityKg: 250,
          pickupDate: DateTime.now(),
          validUntil: DateTime.now().add(const Duration(hours: 4)),
        ),
        buyer,
      );
      final quotes = await repo.quotesForLot(lot.id);
      expect(quotes.first.buyerName, 'Malanadu Spices'); // highest price first
      expect(quotes.first.total, 625000);

      await repo.acceptQuote(quotes.first);
      final after = await repo.quotesForLot(lot.id);
      expect(
        after.where((q) => q.status == QuoteStatus.accepted),
        hasLength(1),
      );
      expect(
        after.skip(1).every((q) => q.status == QuoteStatus.rejected),
        isTrue,
      );
      expect((await repo.myLots(planter.id)).single.status, LotStatus.sold);
      expect(await repo.openLots(), isEmpty);
      expect(
        (await repo.myQuotes(buyer.id)).single.status,
        QuoteStatus.accepted,
      );
    });

    test('a buyer has one quote per lot', () async {
      final repo = DemoMarketRepository();
      final lot = (await repo.openLots()).first;
      for (final price in [2300.0, 2350.0]) {
        await repo.submitQuote(
          QuoteDraft(
            lotId: lot.id,
            pricePerKg: price,
            quantityKg: 100,
            pickupDate: DateTime.now(),
            validUntil: DateTime.now().add(const Duration(hours: 1)),
          ),
          buyer,
        );
      }
      final mine = await repo.myQuotes(buyer.id);
      expect(mine.single.pricePerKg, 2350);
    });

    test('pending quote past validity shows as expired', () {
      final q = Quote(
        id: 'q',
        lotId: 'l',
        lotCode: 'EC-1',
        buyerId: 'b',
        buyerName: 'B',
        pricePerKg: 1,
        quantityKg: 1,
        validUntil: DateTime(2026, 1, 1),
        status: QuoteStatus.pending,
      );
      expect(q.effectiveStatus(DateTime(2026, 1, 2)), QuoteStatus.expired);
    });
  });

  Future<AppState> pumpAs(
    WidgetTester tester,
    Profile p,
    MarketRepository market,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state =
        AppState(auth: DemoAuthService(), market: market, isDemo: true)
          ..setLanguage(p.role == UserRole.buyer ? AppLang.en : AppLang.ml)
          ..setProfile(p);
    await tester.pumpWidget(HighRangeApp(state: state));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('planter posts a lot and accepts the best quote', (tester) async {
    final market = DemoMarketRepository(seed: false);
    await pumpAs(tester, planter, market);

    await tester.tap(find.byKey(const Key('feature-myLots')));
    await tester.pumpAndSettle();
    expect(find.text('ഇതുവരെ ലോട്ടുകളില്ല'), findsOneWidget);

    await tester.tap(find.byKey(const Key('new-lot')));
    await tester.pumpAndSettle();
    String field(String k) =>
        tester.widget<TextFormField>(find.byKey(Key(k))).controller!.text;
    expect(field('lw'), '410'); // Cardamom bulk default
    expect(field('moisture'), '10');
    expect(field('asking'), isNotEmpty); // latest auction average
    await tester.tap(find.byKey(const Key('post-lot')));
    await tester.pumpAndSettle();
    expect(
      find.text('ഈ വിവരം ആവശ്യമാണ്'),
      findsNWidgets(2),
    ); // quantity + place

    await tester.enterText(find.byKey(const Key('qty')), '250');
    await tester.enterText(find.byKey(const Key('lw')), '415');
    await tester.enterText(find.byKey(const Key('moisture')), '10');
    await tester.enterText(find.byKey(const Key('asking')), '2,400');
    await tester.enterText(find.byKey(const Key('place')), 'Vandanmedu');
    await tester.tap(find.byKey(const Key('post-lot')));
    await tester.pumpAndSettle();

    expect(find.textContaining('EC-1042'), findsWidgets);
    await tester.tap(find.byType(LotCard).first);
    await tester.pumpAndSettle();

    expect(find.text('ഏറ്റവും ഉയർന്നത്'), findsOneWidget);
    final best = (await market.quotesForLot(
      (await market.myLots(planter.id)).single.id,
    )).first;
    await tester.tap(find.byKey(Key('accept-${best.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-accept')));
    await tester.pumpAndSettle();

    expect(find.text('വിറ്റു'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('buyer quotes a price on an open lot', (tester) async {
    final market = DemoMarketRepository();
    await pumpAs(tester, buyer, market);

    await tester.tap(find.byKey(const Key('feature-buyerLots')));
    await tester.pumpAndSettle();
    final lot = (await market.openLots()).first;
    await tester.tap(find.byKey(Key('quote-${lot.id}')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('price')), '2410');
    await tester.enterText(find.byKey(const Key('quote-qty')), '100');
    await tester.pump();
    expect(find.text('₹2,41,000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('send-quote')));
    await tester.pumpAndSettle();
    expect(find.text('Quote sent'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feature-myQuotes')));
    await tester.pumpAndSettle();
    expect(find.textContaining('₹2,410/kg'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });
}
