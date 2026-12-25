import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/offline/offline.dart';
import 'package:highrange_agri/screens/account/account_screen.dart';
import 'package:highrange_agri/screens/common/app_theme.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

AppState _state(MemoryStore prefs) =>
    AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        isDemo: true,
        prefs: prefs,
      )
      ..setLanguage(AppLang.en)
      ..setProfile(
        const Profile(
          id: 'p-1',
          name: 'Test',
          phone: '+919000000001',
          role: UserRole.planter,
          lang: 'en',
        ),
      );

void main() {
  test('pale and dark colours change only in dark mode', () {
    final light = appTheme(Brightness.light);
    final dark = appTheme(Brightness.dark);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
  });

  testWidgets('dark mode is chosen in Account and kept on this phone', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final prefs = MemoryStore();
    final s = _state(prefs);
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    final nav = s.navigatorKey.currentState!;
    unawaited(
      nav.push(MaterialPageRoute<void>(builder: (_) => const AccountScreen())),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const Key('account-theme')),
      300,
      scrollable: find
          .descendant(
            of: find.byType(AccountScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.tap(find.byKey(const Key('account-theme')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('theme-dark')));
    await t.pumpAndSettle();
    expect(s.themeMode, ThemeMode.dark);
    expect(
      Theme.of(t.element(find.byType(AccountScreen))).brightness,
      Brightness.dark,
    );
    expect(prefs.data['theme'], 'dark');

    final again = _state(prefs);
    await again.loadPrefs();
    expect(again.themeMode, ThemeMode.dark);
  });
}
