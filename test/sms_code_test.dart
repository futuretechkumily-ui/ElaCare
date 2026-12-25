import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/services/sms_code.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

class _FakeReader implements SmsCodeReader {
  final sms = Completer<String?>();
  int cancels = 0;
  @override
  Future<String?> waitForCode() => sms.future;
  @override
  Future<void> cancel() async => cancels++;
}

void main() {
  testWidgets('the code from the SMS is filled in and signs in', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final reader = _FakeReader();
    smsCodeReader = reader;
    addTearDown(() => smsCodeReader = const NoSmsCodeReader());
    final state = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
    );
    await t.pumpWidget(HighRangeApp(state: state));
    await t.tap(find.byKey(const Key('lang-en')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('phone')), '9447012345');
    await t.tap(find.byKey(const Key('get-otp')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('otp')), findsOneWidget);

    reader.sms.complete(DemoAuthService.demoOtp);
    await t.pumpAndSettle();
    // Signed in: the OTP step is gone (new number → role picker).
    expect(find.byKey(const Key('otp')), findsNothing);
  });
}
