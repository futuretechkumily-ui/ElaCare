import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/common/chat_view.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:material_ui/material_ui.dart';

typedef _Msg = ({int id, DateTime at, bool mine});

Future<void> _pump(WidgetTester t, List<_Msg> items) async {
  final s = AppState(
    auth: DemoAuthService(),
    market: DemoMarketRepository(),
    isDemo: true,
    clock: () => DateTime(2026, 12, 26, 9),
  )..setLanguage(AppLang.en);
  await t.pumpWidget(
    AppScope(
      state: s,
      child: MaterialApp(
        home: Scaffold(
          body: ChatView<_Msg>(
            items: items,
            at: (m) => m.at,
            mine: (m) => m.mine,
            keyOf: (m) => Key('m-${m.id}'),
            content: (_, m) => Text('message ${m.id}'),
            header: const Text('header', key: Key('head')),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('like WhatsApp: newest at the bottom, a line per day', (t) async {
    await _pump(t, [
      (id: 1, at: DateTime(2026, 12, 24, 10), mine: false),
      (id: 2, at: DateTime(2026, 12, 25, 18, 5), mine: true),
      (id: 3, at: DateTime(2026, 12, 26, 8, 30), mine: false),
    ]);
    double y(int id) => t.getCenter(find.byKey(Key('m-$id'))).dy;
    expect(y(1) < y(2) && y(2) < y(3), isTrue);
    expect(t.getTopLeft(find.byKey(const Key('head'))).dy, lessThan(y(1)));
    expect(find.text('24 December'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('6:05 PM'), findsOneWidget);
    // Mine on the right, theirs on the left.
    expect(
      t.getCenter(find.text('message 2')).dx,
      greaterThan(t.getCenter(find.text('message 1')).dx),
    );
  });

  testWidgets('a long chat opens at the newest message', (t) async {
    await _pump(t, [
      for (var i = 0; i < 80; i++)
        (
          id: i,
          at: DateTime(2026, 12, 20).add(Duration(hours: i)),
          mine: i.isEven,
        ),
    ]);
    expect(find.byKey(const Key('m-79')), findsOneWidget);
    expect(find.byKey(const Key('m-0')), findsNothing);
    final size = t.view.physicalSize / t.view.devicePixelRatio;
    expect(
      t.getBottomLeft(find.byKey(const Key('m-79'))).dy,
      lessThan(size.height),
    );
  });
}
