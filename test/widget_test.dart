import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('every string has all four languages', () {
    for (final key in allStringKeys) {
      expect(
        stringEntry(key)!.keys.toSet().containsAll(coreLangs),
        isTrue,
        reason: key,
      );
    }
  });

  test('phone validation', () {
    expect(AuthService.isValidPhone('9447012345'), isTrue);
    expect(AuthService.isValidPhone('12345'), isFalse);
    expect(AuthService.isValidPhone('1447012345'), isFalse);
  });

  testWidgets('language → OTP login → role → home (demo mode)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
    );
    await tester.pumpWidget(HighRangeApp(state: state));

    await tester.tap(find.byKey(const Key('lang-ml')));
    await tester.pumpAndSettle();
    expect(find.text('ലോഗിൻ ചെയ്യുക'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('phone')), '9447012345');
    await tester.tap(find.byKey(const Key('get-otp')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('otp')), '000000');
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();
    expect(find.text('OTP തെറ്റാണ്'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('otp')),
      DemoAuthService.demoOtp,
    );
    await tester.tap(find.byKey(const Key('verify')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('name')), 'Joseph');
    await tester.tap(find.byKey(const Key('role-buyer')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('continue')));
    await tester.pumpAndSettle();

    expect(find.text('Joseph'), findsOneWidget);
    expect(find.text('ഏലക്ക ബയ്യർ'), findsOneWidget);

    // Log out asks first; "no" keeps the user signed in.
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout-no')));
    await tester.pumpAndSettle();
    expect(find.text('Joseph'), findsOneWidget);
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout-yes')));
    await tester.pumpAndSettle();
    expect(find.text('ലോഗിൻ ചെയ്യുക'), findsOneWidget);
  });
}
