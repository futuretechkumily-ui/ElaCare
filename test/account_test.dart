import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final role in UserRole.values) {
    testWidgets('${role.name} can open the account screen', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      final s =
          AppState(
              auth: DemoAuthService(),
              market: DemoMarketRepository(),
              isDemo: true,
            )
            ..setLanguage(AppLang.en)
            ..setProfile(
              Profile(
                id: 'me',
                name: 'Test',
                phone: '+919000000009',
                role: role,
                lang: 'en',
              ),
            );
      await t.pumpWidget(HighRangeApp(state: s));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('account')));
      await t.pumpAndSettle();
      for (final k in ['delete-account', 'privacy', 'terms']) {
        await t.scrollUntilVisible(
          find.byKey(Key(k)),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(Key(k)), findsOneWidget);
      }
    });
  }

  testWidgets('deleting needs the tick and returns to login', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final auth = DemoAuthService();
    final s = AppState(auth: auth, market: DemoMarketRepository(), isDemo: true)
      ..setLanguage(AppLang.en)
      ..setProfile(
        const Profile(
          id: 'me',
          name: 'Test',
          phone: '+919000000009',
          role: UserRole.planter,
          lang: 'en',
        ),
      );
    await t.pumpWidget(HighRangeApp(state: s));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('account')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const Key('delete-account')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.byKey(const Key('delete-account')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('delete-account')));
    await t.pumpAndSettle();
    final yes = t.widget<FilledButton>(find.byKey(const Key('delete-yes')));
    expect(yes.onPressed, isNull);
    await t.tap(find.byKey(const Key('delete-sure')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('delete-yes')));
    await t.pumpAndSettle();
    expect(s.profile, isNull);
    expect(find.text('Account deleted'), findsOneWidget);
  });
}
