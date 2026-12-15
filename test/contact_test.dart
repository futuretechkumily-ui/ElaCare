import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/contact/contact.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/common/call_buttons.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('phone numbers are normalised for WhatsApp and the dialer', () {
    expect(waNumber('+91 94470 12345'), '919447012345');
    expect(waNumber('9447012345'), '919447012345');
    expect(waNumber('09447012345'), '919447012345');
    expect(waNumber('12345'), isNull);
    expect(telUri('9447012345').toString(), 'tel:+919447012345');
    expect(waUri('9447012345').toString(), 'https://wa.me/919447012345');
  });

  testWidgets('planter can call the advisor and a store', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final opened = <Uri>[];
    final old = openLink;
    openLink = (u) async {
      opened.add(u);
      return true;
    };
    addTearDown(() => openLink = old);
    final s =
        AppState(
            auth: DemoAuthService(),
            market: DemoMarketRepository(),
            isDemo: true,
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
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('feature-doctor')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('tab-ask')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tab-ask')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('advisor-contacts')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('call-advisor-0')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('call-advisor-0')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('wa-advisor-0')));
    await t.pumpAndSettle();
    expect(opened.map((u) => u.toString()), [
      'tel:+919000000001',
      'https://wa.me/919000000001',
    ]);
  });

  test('demo stores have phone numbers', () async {
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
    );
    final r = await s.inputs.search('Copper', 9.6, 77.16);
    expect(r.first.product.store.phone, isNotNull);
  });
}
