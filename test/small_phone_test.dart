import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const _tiles = {
  UserRole.planter: [
    'feature-myLots',
    'feature-inputs',
    'feature-groups',
    'feature-doctor',
    'feature-workers',
    'feature-sheet',
    'feature-diary',
    'feature-soil',
    'feature-todo',
    'feature-posts',
  ],
  UserRole.buyer: [
    'feature-buyerLots',
    'feature-myQuotes',
    'feature-auction',
    'feature-myB2bLots',
    'feature-posts',
  ],
  UserRole.b2b: [
    'feature-b2bLots',
    'feature-myQuotes',
    'feature-auction',
    'feature-posts',
  ],
  UserRole.officer: [
    'officer-post',
    'officer-mine',
    'officer-questions',
    'officer-areas',
    'officer-notices',
  ],
  UserRole.storeOwner: <String>[],
  UserRole.worker: <String>[],
  UserRole.dryer: <String>[],
  UserRole.advisor: ['advisor-guide'],
  UserRole.admin: [
    'admin-users',
    'admin-reports',
    'admin-staff',
    'admin-stores',
    'admin-inbox',
    'admin-auction',
    'admin-auction-schedule',
    'admin-posts',
    'admin-announce',
  ],
};

void main() {
  for (final lang in AppLang.values) {
    for (final role in UserRole.values) {
      testWidgets('small ${lang.name} ${role.name}', (t) async {
        t.view.physicalSize = const Size(720, 1440);
        t.view.devicePixelRatio = 2.0;
        addTearDown(t.view.reset);
        t.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final s =
            AppState(
                auth: DemoAuthService(),
                market: DemoMarketRepository(),
                isDemo: true,
              )
              ..setLanguage(lang)
              ..setProfile(
                Profile(
                  id: 'me',
                  name: 'Test',
                  phone: '+919000000009',
                  role: role,
                  lang: lang.code,
                ),
              );
        await t.pumpWidget(HighRangeApp(state: s));
        await t.pumpAndSettle();
        for (final k in _tiles[role]!) {
          final f = find.byKey(Key(k));
          await t.scrollUntilVisible(
            f,
            200,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .first,
          );
          expect(f, findsOneWidget, reason: k);
          await t.ensureVisible(f);
          await t.pumpAndSettle();
          await t.tap(f);
          await t.pumpAndSettle();
          final nav = t.state<NavigatorState>(find.byType(Navigator).first);
          if (nav.canPop()) {
            nav.pop();
            await t.pumpAndSettle();
          }
        }
      });
    }
  }
}
