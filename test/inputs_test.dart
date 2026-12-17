import 'package:highrange_agri/screens/inputs/chemical_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/inputs/inputs_repository.dart';
import 'package:highrange_agri/inputs/models.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const planter = Profile(
  id: 'p1',
  name: 'Joseph',
  phone: '+91',
  role: UserRole.planter,
  lang: 'en',
);
const owner = Profile(
  id: 'o1',
  name: 'Biju',
  phone: '+91',
  role: UserRole.storeOwner,
  lang: 'en',
);
const vandanmedu = (9.704, 77.155);

Future<AppState> pumpAs(
  WidgetTester tester,
  Profile p,
  InputsRepository inputs,
) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  final state =
      AppState(
          auth: DemoAuthService(),
          market: DemoMarketRepository(),
          inputs: inputs,
          isDemo: true,
        )
        ..setLanguage(AppLang.en)
        ..setProfile(p);
  await tester.pumpWidget(HighRangeApp(state: state));
  await tester.pumpAndSettle();
  return state;
}

void main() {
  test('chemical search matches names and aliases both ways', () {
    final bordeaux = demoChemicals.firstWhere(
      (c) => c.name == 'Copper Sulphate',
    );
    expect(bordeaux.matches('bordeaux'), isTrue);
    expect(bordeaux.matches('Bordeaux mixture 1%'), isTrue);
    expect(bordeaux.matches('copper'), isTrue);
    expect(bordeaux.matches('urea'), isFalse);
  });

  test('distance between Kumily and Vandanmedu is about 11 km', () {
    expect(distanceKm(9.605, 77.164, 9.704, 77.155), closeTo(11, 1));
  });

  test('offers: cheapest or nearest, out of stock last', () async {
    final repo = DemoInputsRepository();
    final offers = await repo.search(
      'Copper Sulphate',
      vandanmedu.$1,
      vandanmedu.$2,
    );
    expect(offers, hasLength(2));
    final cheap = sortOffers(offers, OfferSort.cheapest);
    expect(
      cheap.first.product.stock,
      greaterThan(0),
    ); // ₹318 is out of stock, so ₹330 first
    expect(cheap.first.product.price, 330);
    final coc = sortOffers(
      await repo.search('copper oxychloride', vandanmedu.$1, vandanmedu.$2),
      OfferSort.nearest,
    );
    expect(coc.first.product.store.place, 'Vandanmedu');
  });

  test(
    'closing a booking records bill, commission and reduces stock',
    () async {
      final repo = DemoInputsRepository();
      final offer = (await repo.search(
        'Potassium Phosphonate',
        9.6,
        77.1,
      )).first;
      final b = await repo.book(offer.product, 2, BookingMode.pickup, planter);
      await repo.closeBooking(b, 1300);
      final store = (await repo.storeBookings(offer.product.store.id)).single;
      expect(store.status, BookingStatus.closed);
      expect(store.commission, 39);
      final product = (await repo.storeProducts(offer.product.store.id))
          .firstWhere((p) => p.id == offer.product.id);
      expect(product.stock, offer.product.stock - 2);
      expect(
        (await repo.myBookings(planter.id)).single.status,
        BookingStatus.closed,
      );
    },
  );

  testWidgets('planter finds the cheapest store and books', (tester) async {
    final inputs = DemoInputsRepository();
    await pumpAs(tester, planter, inputs);
    await tester.tap(find.byKey(const Key('feature-inputs')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chem-pick')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('chem-search')), 'oxychlor');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chem-c1')));
    await tester.pumpAndSettle();
    expect(find.text('Lowest price'), findsOneWidget);

    final cheapest = sortOffers(
      await inputs.search('Copper Oxychloride', 9.605, 77.164),
      OfferSort.cheapest,
    ).first;
    await tester.tap(find.byKey(Key('book-${cheapest.product.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qty-plus')));
    await tester.pump();
    expect(find.text('₹770'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-booking')));
    await tester.pumpAndSettle();
    expect(find.text('Booked. The store will contact you.'), findsOneWidget);
    expect((await inputs.myBookings(planter.id)).single.quantity, 2);
  });

  testWidgets(
    'store owner sets up store, closes a booking and adds a product',
    (tester) async {
      final inputs = DemoInputsRepository();
      await pumpAs(tester, owner, inputs);

      await tester.tap(find.byKey(const Key('setup-store')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('store-name')), 'Biju Agro');
      await tester.tap(find.byKey(const Key('save-store')));
      await tester.pumpAndSettle();
      expect(find.text('Biju Agro'), findsOneWidget);

      final store = (await inputs.myStore(owner.id))!;
      final booking = (await inputs.storeBookings(store.id)).single;
      await tester.tap(find.byKey(Key('close-${booking.id}')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('bill-amount')), '800');
      await tester.tap(find.byKey(const Key('confirm-close')));
      await tester.pumpAndSettle();
      expect(find.text('₹800'), findsWidgets);
      expect(find.text('₹24'), findsOneWidget); // 3% fee

      await tester.tap(find.byKey(const Key('add-product')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('product-chemical')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mancozeb 75% WP').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('product-brand')), 'Brand Z');
      await tester.enterText(find.byKey(const Key('product-pack')), '1 kg');
      await tester.enterText(find.byKey(const Key('product-price')), '540');
      await tester.enterText(find.byKey(const Key('product-stock')), '12');
      await tester.tap(find.byKey(const Key('save-product')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Mancozeb 75% WP'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Mancozeb 75% WP'), findsOneWidget);
      expect(
        (await inputs.search(
          'mancozeb 75',
          9.6,
          77.1,
        )).single.product.store.name,
        'Biju Agro',
      );
    },
  );

  test('every catalog kind has a label in all four languages', () {
    for (final c in demoChemicals) {
      expect(chemicalCategories, contains(c.category), reason: c.name);
    }
    for (final cat in chemicalCategories) {
      for (final lang in coreLangs) {
        expect(tr('chemcat.$cat', lang), isNot('chemcat.$cat'));
      }
    }
    expect(demoChemicals.map((c) => c.id).toSet().length, demoChemicals.length);
  });

  testWidgets('planter picks a micronutrient from the full list', (
    tester,
  ) async {
    await pumpAs(tester, planter, DemoInputsRepository());
    await tester.tap(find.byKey(const Key('feature-inputs')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chem-pick')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('cat-nutrient')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cat-nutrient')));
    await tester.pumpAndSettle();
    expect(find.text('Borax 10.5% B'), findsOneWidget);
    expect(find.text('Mancozeb 75% WP'), findsNothing);
    await tester.tap(find.text('Borax 10.5% B'));
    await tester.pumpAndSettle();
    expect(find.text('Borax 10.5% B'), findsOneWidget); // shown in the field
  });
}
