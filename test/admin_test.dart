import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/admin/admin.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/auction/auction.dart';
import 'package:highrange_agri/doctor/advisory_cases.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/notify/notifications.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

AppState _state() => AppState(
  auth: DemoAuthService(),
  market: DemoMarketRepository(),
  isDemo: true,
);

Future<void> _start(WidgetTester t, AppState s) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  await t.pumpWidget(HighRangeApp(state: s));
  await t.tap(find.byKey(const Key('lang-en')));
  await t.pumpAndSettle();
}

Future<void> _otp(WidgetTester t, String phone) async {
  await t.enterText(find.byKey(const Key('phone')), phone);
  await t.tap(find.byKey(const Key('get-otp')));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('otp')), DemoAuthService.demoOtp);
  await t.tap(find.byKey(const Key('verify')));
  await t.pumpAndSettle();
}

Future<void> _name(WidgetTester t, String name) async {
  await t.enterText(find.byKey(const Key('name')), name);
  await t.pump();
  await t.tap(find.byKey(const Key('continue')));
  await t.pumpAndSettle();
}

Future<void> _open(WidgetTester t, String key) async {
  await t.scrollUntilVisible(find.byKey(Key(key)), 200);
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

void main() {
  test('only the public roles can be picked at sign-up', () {
    expect(UserRole.values.where((r) => r.selfSignup), [
      UserRole.planter,
      UserRole.storeOwner,
      UserRole.buyer,
      UserRole.worker,
      UserRole.dryer,
      UserRole.b2b,
    ]);
    expect(UserRole.advisor.isStaff && UserRole.admin.isStaff, isTrue);
    expect(UserRole.officer.isStaff, isTrue);
    expect(UserRole.officer.isExpert, isFalse);
    expect(UserRoleX.fromDb('officer'), UserRole.officer);
    expect(UserRoleX.fromDb('b2b'), UserRole.b2b);
    expect(UserRoleX.fromDb('admin'), UserRole.admin);
  });

  test(
    'admin adds staff: invite for a new phone, role change for a user',
    () async {
      final repo = DemoAdminRepository();
      expect(
        () => repo.addStaff('12345', 'X', UserRole.advisor),
        throwsA(isA<AdminException>()),
      );
      expect(
        () => repo.addStaff('9876543210', 'X', UserRole.planter),
        throwsA(isA<AdminException>()),
      );
      expect(
        await repo.addStaff('+91 98765 43210', 'Dr X', UserRole.advisor),
        StaffAdded.invited,
      );
      expect(repo.directory.roleFor('9876543210'), UserRole.advisor);
      expect(
        (await repo.invites()).map((i) => i.phone),
        contains('9876543210'),
      );

      // Saly is already a planter.
      expect(
        await repo.addStaff('9847055501', '', UserRole.advisor),
        StaffAdded.updated,
      );
      final saly = (await repo.users()).firstWhere((u) => u.id == 'u2');
      expect(saly.role, UserRole.advisor);
      expect(saly.name, 'Saly Thomas');
    },
  );

  test('block and unblock; nobody can block themselves', () async {
    final repo = DemoAdminRepository();
    final joseph = (await repo.users()).first;
    expect(
      () => repo.setBlocked(joseph, true, me: joseph.id),
      throwsA(isA<AdminException>()),
    );
    await repo.setBlocked(joseph, true, me: 'admin');
    expect(repo.directory.isBlocked('9847012345'), isTrue);
    var s = await repo.stats();
    expect(s.blocked, 1);
    expect(s.byRole[UserRole.planter], 1);
    await repo.setBlocked(joseph, false, me: 'admin');
    expect(repo.directory.isBlocked('9847012345'), isFalse);
    s = await repo.stats();
    expect(s.users, 6);
    expect(s.pendingStores, 2);
  });

  test('stats parse the database json', () {
    final s = AdminStats.fromJson({
      'roles': {'planter': 10, 'advisor': 2, 'ghost': 4},
      'blocked': 1,
      'open_cases': 3,
      'pending_stores': 2,
      'invites': 1,
      'open_lots': 5,
    });
    expect(s.users, 12);
    expect(s.byRole[UserRole.advisor], 2);
    expect(s.openCases, 3);
  });

  test('advisor answers a planter question', () async {
    final repo = DemoAdvisoryRepository(samples: false);
    final c = await repo.submit('p1', Crop.cardamom, null, 'yellow leaves', []);
    expect((await repo.inbox(answered: false)).single.id, c.id);
    await repo.answer(c.id, 'Spray 2 g per litre', 'Dr Anitha');
    expect(await repo.inbox(answered: false), isEmpty);
    final mine = (await repo.myCases('p1')).single;
    expect(mine.status, CaseStatus.answered);
    expect(mine.reply, 'Spray 2 g per litre');
    expect(mine.advisorName, 'Dr Anitha');
  });

  test(
    'admin-entered auction price replaces the sample for that day',
    () async {
      final repo = DemoAuctionRepository(today: DateTime(2026, 12, 15));
      await repo.save(
        AuctionPrice(
          day: DateTime(2026, 12, 15),
          crop: Crop.cardamom,
          avgPrice: 2999,
          source: 'admin',
        ),
      );
      final list = await repo.recent(Crop.cardamom);
      expect(list.first.avgPrice, 2999);
      expect(list.where((p) => p.day == DateTime(2026, 12, 15)).length, 1);
    },
  );

  test('announcement reaches only the chosen roles', () async {
    final n = DemoNotificationRepository();
    n.broadcast('Meeting Friday', {UserRole.planter});
    const planter = Profile(
      id: 'p',
      name: 'P',
      phone: '',
      role: UserRole.planter,
      lang: 'en',
    );
    const buyer = Profile(
      id: 'b',
      name: 'B',
      phone: '',
      role: UserRole.buyer,
      lang: 'en',
    );
    final mine = await n.list(planter);
    expect(mine.first.kind, 'announcement');
    expect(mine.first.text(AppLang.en), '📢 Meeting Friday');
    expect((await n.list(buyer)).any((x) => x.kind == 'announcement'), isFalse);
  });

  testWidgets('sign-up has no advisor or admin card; powered-by shows', (
    t,
  ) async {
    await _start(t, _state());
    expect(find.text('Powered by FPGCI Pvt Ltd'), findsOneWidget);
    expect(find.text('fpgcipvtltd@gmail.com'), findsNothing);
    await _otp(t, '9447012345');
    expect(find.byKey(const Key('role-planter')), findsOneWidget);
    expect(find.byKey(const Key('role-advisor')), findsNothing);
    expect(find.byKey(const Key('role-admin')), findsNothing);
  });

  testWidgets('admin adds an advisor, who logs in and answers', (t) async {
    final s = _state();
    await _start(t, s);
    await _otp(t, '9000000002');
    expect(find.byKey(const Key('invited-role')), findsOneWidget);
    await _name(t, 'Jinu');
    expect(find.text('Control panel'), findsOneWidget);
    expect(find.byKey(const Key('stat-users')), findsOneWidget);

    await _open(t, 'admin-staff');
    await t.tap(find.byKey(const Key('staff-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('staff-phone')), '98765');
    await t.tap(find.byKey(const Key('staff-save')));
    await t.pumpAndSettle();
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
    await t.enterText(find.byKey(const Key('staff-phone')), '9876543210');
    await t.enterText(find.byKey(const Key('staff-name')), 'Dr Mini');
    await t.tap(find.byKey(const Key('staff-save')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('invite-9876543210')), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('logout')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('logout-yes')));
    await t.pumpAndSettle();

    await _otp(t, '9876543210');
    expect(find.text('The admin has added you as Advisor.'), findsOneWidget);
    await _name(t, 'Dr Mini');
    expect(find.text('Advisor'), findsOneWidget);
    expect(find.byKey(const Key('case-sample-1')), findsOneWidget);

    await t.tap(find.byKey(const Key('case-sample-2')));
    await t.pumpAndSettle();
    expect(find.textContaining('brown scab'), findsOneWidget);
    await t.tap(find.byKey(const Key('tpl-photo')));
    await t.pump();
    await t.tap(find.byKey(const Key('reply-send')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('case-sample-2')), findsNothing);
    await t.tap(find.byKey(const Key('tab-answered')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('case-sample-2')), findsOneWidget);
    expect(find.textContaining('leaf underside'), findsOneWidget);
  });

  testWidgets('blocked user cannot log in; store approval; announcement', (
    t,
  ) async {
    final s = _state();
    await _start(t, s);
    await _otp(t, '9000000002');
    await _name(t, 'Jinu');

    await _open(t, 'admin-users');
    await t.tap(find.byKey(const Key('filter-planter')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('user-u3')), findsNothing);
    await t.tap(find.byKey(const Key('block-u1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('confirm-yes')));
    await t.pumpAndSettle();
    expect(find.text('Unblock'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    await _open(t, 'admin-stores');
    await t.tap(find.byKey(const Key('approve-s-new-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('store-s-new-1')), findsNothing);
    expect(find.byKey(const Key('store-s-new-2')), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    await _open(t, 'admin-announce');
    await t.enterText(find.byKey(const Key('ann-text')), 'Meeting Friday');
    await t.tap(find.byKey(const Key('ann-planter')));
    await t.pump();
    await t.tap(find.byKey(const Key('ann-send')));
    await t.pumpAndSettle();
    expect(find.text('Sent to 1 users'), findsOneWidget); // Joseph is blocked

    await t.tap(find.byKey(const Key('logout')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('logout-yes')));
    await t.pumpAndSettle();
    await _otp(t, '9847012345');
    expect(
      find.text(
        'This number has been blocked by the admin. Contact Ela-Care for help.',
      ),
      findsOneWidget,
    );
  });
}
