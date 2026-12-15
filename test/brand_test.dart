import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('app name and Farm Manager exist in every language', () {
    for (final k in ['app.name', 'app.farmManager', 'app.for']) {
      for (final l in AppLang.values) {
        expect(tr(k, l), isNot(k));
      }
    }
  });

  testWidgets('after choosing a language the name shows in that language', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
    );
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lang-hi')));
    await t.pumpAndSettle();
    expect(
      t.widget<Text>(find.byKey(const Key('brand-name'))).data,
      'एला-केयर',
    );
    expect(find.text('फ़ार्म मैनेजर'), findsOneWidget);
    expect(find.byKey(const Key('phone')), findsOneWidget);
  });
}
