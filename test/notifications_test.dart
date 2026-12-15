import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/notify/notifications.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('templates fill values in every language', () {
    final n = AppNotification(
      id: '1',
      kind: 'quote_new',
      data: {'lot': 'EC-1001', 'buyer': 'Mani', 'price': 2480},
      createdAt: DateTime(2026, 12, 14),
    );
    for (final l in AppLang.values) {
      final t = n.text(l);
      expect(t, contains('EC-1001'), reason: l.name);
      expect(t, contains('₹2,480'), reason: l.name);
      expect(t, isNot(contains('{')), reason: l.name);
    }
    final task = AppNotification(
      id: '2',
      kind: 'task_new',
      data: {
        'name': 'Joseph',
        'texts': {'hi': 'निराई करें', 'en': 'Weed'},
      },
      createdAt: DateTime(2026, 12, 14),
    );
    expect(task.text(AppLang.hi), 'Joseph: निराई करें');
    expect(task.text(AppLang.ta), 'Joseph: Weed');
  });

  test('parses a Supabase row', () {
    final n = AppNotification.fromRow({
      'id': 'x',
      'kind': 'advisor_reply',
      'data': {'crop': 'pepper'},
      'created_at': '2026-12-14T10:00:00Z',
      'read_at': null,
    });
    expect(n.unread, isTrue);
  });

  for (final role in UserRole.values) {
    testWidgets('${role.name} sees notifications and the badge clears', (
      tester,
    ) async {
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
                id: 'u-${role.name}',
                name: 'Mani',
                phone: '+91',
                role: role,
                lang: 'en',
              ),
            );
      await tester.pumpWidget(HighRangeApp(state: state));
      await tester.pumpAndSettle();
      final me = state.profile!;
      expect(await state.notifications.unreadCount(me), greaterThan(0));
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsWidgets);
      expect(find.byType(ListTile), findsWidgets);
      expect(await state.notifications.unreadCount(me), 0);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final badge = tester.widget<Badge>(
        find.descendant(
          of: find.byKey(const Key('bell')),
          matching: find.byType(Badge),
        ),
      );
      expect(badge.isLabelVisible, isFalse);
    });
  }
}
