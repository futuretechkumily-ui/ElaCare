import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/screens/staff/pay_screens.dart';
import 'package:highrange_agri/screens/staff/staff_owner_screens.dart';
import 'package:highrange_agri/screens/staff/staff_self_screens.dart';
import 'package:highrange_agri/screens/staff/staff_widgets.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/staff/pay.dart';
import 'package:highrange_agri/staff/staff.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const _owner = Profile(
  id: 'owner-1',
  name: 'Kumily Agro',
  phone: '+919000000101',
  role: UserRole.storeOwner,
  lang: 'en',
);
const _worker = Profile(
  id: 'worker-1',
  name: 'Ravi',
  phone: '+919000000202',
  role: UserRole.worker,
  lang: 'en',
);

const _shop = (lat: 9.6050, lon: 77.1640);

// 9:20 on Monday 21 Dec 2026.
var _now = DateTime(2026, 12, 21, 9, 20);

class _Shift with ShiftRules {
  @override
  int get shiftStart => 9 * 60;
  @override
  int get shiftEnd => 18 * 60;
  @override
  int get lateAfterMin => 10;
  @override
  double get halfDayHours => 4;
  @override
  int? get weeklyOff => 7;
}

Punch _p(String kind, DateTime at) => Punch(
  id: '${at.millisecondsSinceEpoch}$kind',
  staffId: 's',
  kind: kind,
  at: at,
);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

AppState _state(Profile p, StaffRepository staff, {PayRepository? pay}) =>
    AppState(
        auth: DemoAuthService(),
        market: DemoMarketRepository(),
        isDemo: true,
        staff: staff,
        pay: pay,
        clock: () => _now,
      )
      ..setLanguage(AppLang.en)
      ..setProfile(p);

Future<void> _open(WidgetTester t, AppState s, Widget screen) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(
    AppScope(
      state: s,
      child: MaterialApp(home: screen),
    ),
  );
  await t.pumpAndSettle();
}

Future<(DemoStaffRepository, StaffMember)> _setUp() async {
  final repo = DemoStaffRepository(clock: () => _now);
  final b = await repo.saveBranch(
    _owner,
    const Branch(id: '', name: 'Kumily main', lat: 9.6050, lon: 77.1640),
  );
  final s = await repo.saveStaff(
    _owner,
    StaffMember(id: '', name: 'Ravi', phone: '90000 00202', branchId: b.id),
  );
  return (repo, s);
}

void main() {
  setUp(() {
    _now = DateTime(2026, 12, 21, 9, 20);
    StaffDevice.locate = () async =>
        (lat: _shop.lat + 0.0003, lon: _shop.lon, accuracy: 12.0);
    StaffDevice.selfie = () async => Uint8List.fromList([1, 2, 3]);
  });

  group('rules', () {
    test('distance: 0.001 degree of latitude is about 111 m', () {
      expect(geoMetres(9.605, 77.164, 9.606, 77.164), closeTo(111, 1));
    });

    test('late, half day, weekly off, absent, leave and the owner mark', () {
      final shift = _Shift();
      final mon = DateTime(2026, 12, 14);
      final now = DateTime(2026, 12, 21, 12);
      var i = dayInfo(
        shift: shift,
        day: mon,
        now: now,
        punches: [
          _p('in', DateTime(2026, 12, 14, 9, 25)),
          _p('out', DateTime(2026, 12, 14, 18, 5)),
        ],
      );
      expect(i.status, DayStatus.present);
      expect(i.late, isTrue);
      expect(i.minutes, 520);

      i = dayInfo(
        shift: shift,
        day: mon,
        now: now,
        punches: [
          _p('in', DateTime(2026, 12, 14, 9, 5)),
          _p('out', DateTime(2026, 12, 14, 12, 0)),
        ],
      );
      expect(i.status, DayStatus.half);
      expect(i.late, isFalse);

      expect(
        dayInfo(
          shift: shift,
          day: DateTime(2026, 12, 20),
          now: now,
          punches: [],
        ).status,
        DayStatus.off, // Sunday
      );
      expect(
        dayInfo(
          shift: shift,
          day: DateTime(2026, 12, 15),
          now: now,
          punches: [],
        ).status,
        DayStatus.absent,
      );
      expect(
        dayInfo(
          shift: shift,
          day: DateTime(2026, 12, 15),
          now: now,
          punches: [],
          onLeave: true,
        ).status,
        DayStatus.leave,
      );
      expect(
        dayInfo(
          shift: shift,
          day: DateTime(2026, 12, 15),
          now: now,
          punches: [],
          mark: DayMark(
            staffId: 's',
            day: DateTime(2026, 12, 15),
            status: 'present',
          ),
        ).status,
        DayStatus.present,
      );
      // Today, still inside.
      i = dayInfo(
        shift: shift,
        day: now,
        now: now,
        punches: [_p('in', DateTime(2026, 12, 21, 9, 0))],
      );
      expect(i.status, DayStatus.working);
      expect(i.minutes, 180);
      // A past day punched in and never out.
      i = dayInfo(
        shift: shift,
        day: DateTime(2026, 12, 16),
        now: now,
        punches: [_p('in', DateTime(2026, 12, 16, 9, 0))],
      );
      expect(i.missingOut, isTrue);
    });

    test('month summary counts', () {
      final s = monthSummary(
        shift: _Shift(),
        month: DateTime(2026, 12),
        now: DateTime(2026, 12, 4, 8),
        punches: [
          _p('in', DateTime(2026, 12, 1, 9, 0)),
          _p('out', DateTime(2026, 12, 1, 18, 0)),
          _p('in', DateTime(2026, 12, 2, 9, 30)),
          _p('out', DateTime(2026, 12, 2, 12, 0)),
        ],
        marks: const [],
        leaves: const [],
      );
      expect(s.present, 1);
      expect(s.half, 1);
      expect(s.absent, 1); // 3 Dec
      expect(s.late, 1);
      expect(s.worked, 1.5);
    });
  });

  group('demo store', () {
    test('staff punch inside the circle only, in then out', () async {
      final (repo, _) = await _setUp();
      final job = (await repo.myJobs(_worker)).single;
      expect(job.storeName, 'Kumily Agro');
      expect(job.branchName, 'Kumily main');
      final selfie = Uint8List.fromList([1]);
      await expectLater(
        repo.punch(_worker, job, 'in', lat: 9.615, lon: 77.164, selfie: selfie),
        throwsA(
          isA<StaffException>()
              .having((e) => e.code, 'code', 'too_far')
              .having((e) => e.distance, 'm', greaterThan(1000)),
        ),
      );
      await expectLater(
        repo.punch(
          _worker,
          job,
          'out',
          lat: 9.605,
          lon: 77.164,
          selfie: selfie,
        ),
        throwsA(isA<StaffException>().having((e) => e.code, 'c', 'not_in')),
      );
      final r = await repo.punch(
        _worker,
        job,
        'in',
        lat: 9.6055,
        lon: 77.164,
        selfie: selfie,
      );
      expect(r.late, isTrue); // 9:20 > 9:10
      await expectLater(
        repo.punch(_worker, job, 'in', lat: 9.605, lon: 77.164, selfie: selfie),
        throwsA(isA<StaffException>().having((e) => e.code, 'c', 'already_in')),
      );
      // GPS accuracy (up to 50 m) is forgiven: 120 m away, accuracy 40 m.
      _now = DateTime(2026, 12, 21, 18, 2);
      await repo.punch(
        _worker,
        job,
        'out',
        lat: 9.6061,
        lon: 77.164,
        accuracy: 40,
        selfie: selfie,
      );
      final list = await repo.punches(_owner, _now, _now);
      expect(list.map((p) => p.kind), ['in', 'out']);
      // Someone else sees no job.
      expect(
        await repo.myJobs(
          const Profile(
            id: 'x',
            name: 'X',
            phone: '+919000000303',
            role: UserRole.worker,
            lang: 'en',
          ),
        ),
        isEmpty,
      );
    });

    test(
      'owner cannot add their own number or the same number twice',
      () async {
        final (repo, _) = await _setUp();
        await expectLater(
          repo.saveStaff(
            _owner,
            const StaffMember(id: '', name: 'Me', phone: '9000000101'),
          ),
          throwsA(
            isA<StaffException>().having((e) => e.code, 'c', 'own_phone'),
          ),
        );
        await expectLater(
          repo.saveStaff(
            _owner,
            const StaffMember(id: '', name: 'Again', phone: '9000000202'),
          ),
          throwsA(
            isA<StaffException>().having((e) => e.code, 'c', 'dup_phone'),
          ),
        );
      },
    );

    test('leave: staff asks, owner approves, the day shows leave', () async {
      final (repo, s) = await _setUp();
      final job = (await repo.myJobs(_worker)).single;
      await repo.requestLeave(
        job,
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 25),
        'sick',
        'Fever',
      );
      final l = (await repo.leaves(_owner)).single;
      expect(l.staffName, 'Ravi');
      expect(l.days, 2);
      await repo.decideLeave(l, true);
      final mine = (await repo.myLeaves(job)).single;
      expect(mine.status, 'approved');
      final info = dayInfo(
        shift: s,
        day: DateTime(2026, 12, 24),
        now: DateTime(2026, 12, 26),
        punches: const [],
        onLeave: mine.covers(DateTime(2026, 12, 24)),
      );
      expect(info.status, DayStatus.leave);
    });
  });

  group('screens', () {
    testWidgets('owner adds a branch by GPS and a staff member', (t) async {
      _phone(t);
      final repo = DemoStaffRepository(clock: () => _now);
      final s = _state(_owner, repo);
      await _open(t, s, const StaffAttendanceScreen());
      expect(find.byKey(const Key('stf-first-branch')), findsOneWidget);
      await t.tap(find.byKey(const Key('stf-first-branch')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('branch-name')), 'Kumily main');
      await t.tap(find.byKey(const Key('branch-gps')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('branch-point')), findsOneWidget);
      await t.tap(find.byKey(const Key('branch-r-200')));
      await t.tap(find.byKey(const Key('branch-save')));
      await t.pumpAndSettle();
      final b = (await repo.branches(_owner)).single;
      expect(b.radiusM, 200);
      expect(find.byKey(const Key('stf-first-branch')), findsNothing);

      await t.tap(find.byKey(const Key('stf-staff')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('staff-add')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('staff-name')), 'Ravi');
      await t.enterText(find.byKey(const Key('staff-phone')), '90000 00202');
      await t.ensureVisible(find.byKey(const Key('staff-save')));
      await t.tap(find.byKey(const Key('staff-save')));
      await t.pumpAndSettle();
      final st = (await repo.staff(_owner)).single;
      expect(st.phone, '9000000202');
      expect(st.branchId, b.id);
      expect(find.text('Ravi'), findsOneWidget);

      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.byKey(Key('stf-row-${st.id}')), findsOneWidget);
      expect(find.textContaining('Not in yet'), findsOneWidget);
    });

    testWidgets('staff punches in with a selfie, then out', (t) async {
      _phone(t);
      final (repo, _) = await _setUp();
      final s = _state(_worker, repo);
      await _open(t, s, const Scaffold(body: StaffJobsCard()));
      final card = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('job-'),
      );
      expect(card, findsOneWidget);
      await t.tap(card);
      await t.pumpAndSettle();
      expect(find.text('Punch in (selfie)'), findsOneWidget);
      await t.tap(find.byKey(const Key('punch-btn')));
      await t.pumpAndSettle();
      expect(find.text('Punched in, but late today'), findsOneWidget);
      expect(find.text('Punch out (selfie)'), findsOneWidget);
      expect((await repo.punches(_owner, _now, _now)).single.late, isTrue);

      // Too far: the message says how far.
      _now = DateTime(2026, 12, 21, 18, 0);
      StaffDevice.locate = () async =>
          (lat: _shop.lat + 0.01, lon: _shop.lon, accuracy: 10.0);
      await t.tap(find.byKey(const Key('punch-btn')));
      await t.pumpAndSettle();
      expect(find.textContaining('m from the shop'), findsOneWidget);

      // No selfie: nothing saved.
      StaffDevice.locate = () async =>
          (lat: _shop.lat, lon: _shop.lon, accuracy: 10.0);
      StaffDevice.selfie = () async => null;
      await t.tap(find.byKey(const Key('punch-btn')));
      await t.pumpAndSettle();
      expect(find.text('A selfie is needed to punch'), findsOneWidget);
      expect((await repo.punches(_owner, _now, _now)).length, 1);
    });

    testWidgets('staff asks for leave; owner approves it', (t) async {
      _phone(t);
      final (repo, _) = await _setUp();
      final job = (await repo.myJobs(_worker)).single;
      await repo.requestLeave(
        job,
        DateTime(2026, 12, 28),
        DateTime(2026, 12, 28),
        'casual',
        'Wedding',
      );
      await _open(t, _state(_owner, repo), const StaffAttendanceScreen());
      // Badge for one pending request.
      expect(find.text('1'), findsWidgets);
      await t.tap(find.byKey(const Key('stf-leaves')));
      await t.pumpAndSettle();
      final l = (await repo.leaves(_owner)).single;
      await t.tap(find.byKey(Key('leave-ok-${l.id}')));
      await t.pumpAndSettle();
      expect((await repo.leaves(_owner)).single.status, 'approved');
      expect(find.text('Approved'), findsOneWidget);
    });

    testWidgets('owner marks a day absent on the month calendar', (t) async {
      _phone(t);
      final (repo, s) = await _setUp();
      await _open(t, _state(_owner, repo), StaffMonthScreen(member: s));
      await t.tap(find.byKey(const Key('stf-day-15')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('mark-absent')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('mark-save')));
      await t.tap(find.byKey(const Key('mark-save')));
      await t.pumpAndSettle();
      final marks = await repo.marks(
        _owner,
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 31),
      );
      expect(marks.single.status, 'absent');
      expect(marks.single.day, DateTime(2026, 12, 15));
    });

    testWidgets('monthly report text and CSV', (t) async {
      _phone(t);
      final (repo, _) = await _setUp();
      final job = (await repo.myJobs(_worker)).single;
      await repo.punch(
        _worker,
        job,
        'in',
        lat: _shop.lat,
        lon: _shop.lon,
        selfie: Uint8List.fromList([1]),
      );
      final s = _state(_owner, repo);
      await _open(t, s, const StaffReportScreen());
      expect(find.text('Ravi'), findsOneWidget);
      expect(find.byKey(const Key('share-wa-staff-report')), findsOneWidget);
      expect(find.byKey(const Key('share-csv-staff-report')), findsOneWidget);
      final staff = (await repo.staff(_owner)).single;
      final sum = monthSummary(
        shift: staff,
        month: DateTime(2026, 12),
        punches: await repo.punches(
          _owner,
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 31),
        ),
        marks: const [],
        leaves: const [],
        now: _now,
      );
      final text = staffReportText(s, DateTime(2026, 12), [(staff, sum)]);
      expect(text, contains('Ravi: Present 1'));
      expect(text, contains('Late 1'));
      final csv = staffReportCsv(s, [(staff, sum)]);
      expect(csv.split('\n').first, startsWith('"Name","Phone number"'));
      expect(csv, contains('"Ravi","9000000202",1,0,1.0'));
    });
  });

  group('pay', () {
    test('monthly pay counts paid days; advances come off', () {
      final slip = PaySlip(
        staffId: 's',
        month: DateTime(2026, 12),
        type: PayType.month,
        rate: 15500,
        daysInMonth: 31,
        paidDays: 29,
        gross: grossPay(PayType.month, 15500, 29, 31),
        present: 27,
        advances: 2000,
        extra: 500,
      );
      expect(slip.gross, 14500);
      expect(slip.net, 13000);
      expect(slip.copyWith(paidDays: 31).net, 14000);
      expect(grossPay(PayType.day, 700, 20.5, 31), 14350);
    });

    testWidgets('owner sets pay, adds an advance, makes and pays a slip', (
      t,
    ) async {
      _phone(t);
      final (repo, s) = await _setUp();
      final pay = DemoPayRepository();
      await _open(
        t,
        _state(_owner, repo, pay: pay),
        StaffMonthScreen(member: s),
      );
      await t.scrollUntilVisible(
        find.byKey(const Key('pay-slip')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      // No salary yet: the slip button waits.
      expect(
        t.widget<FilledButton>(find.byKey(const Key('pay-slip'))).onPressed,
        isNull,
      );
      await t.tap(find.byKey(const Key('pay-rate-tile')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pay-rate')), '15500');
      await t.tap(find.byKey(const Key('pay-rate-save')));
      await t.pumpAndSettle();
      expect((await pay.pays(_owner.id))[s.id]!.rate, 15500);

      await t.tap(find.byKey(const Key('adv-add')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('adv-amount')), '1000');
      await t.tap(find.byKey(const Key('adv-save')));
      await t.pumpAndSettle();
      expect(
        (await pay.advances(_owner.id, DateTime(2026, 12))).single.amount,
        1000,
      );

      await t.ensureVisible(find.byKey(const Key('pay-slip')));
      await t.tap(find.byKey(const Key('pay-slip')));
      await t.pumpAndSettle();
      expect(find.byType(PaySlipScreen), findsOneWidget);
      await t.enterText(find.byKey(const Key('slip-days')), '31');
      await t.pumpAndSettle();
      expect(find.text('₹14,500'), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('slip-save')));
      await t.tap(find.byKey(const Key('slip-save')));
      await t.pumpAndSettle();
      final saved = (await pay.slips(_owner.id, DateTime(2026, 12))).single;
      expect(saved.net, 14500);
      expect(saved.paidOn, isNull);

      await t.ensureVisible(find.byKey(const Key('slip-paid')));
      await t.tap(find.byKey(const Key('slip-paid')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('paid-upi')));
      await t.pumpAndSettle();
      final paid = (await pay.slips(_owner.id, DateTime(2026, 12))).single;
      expect(paid.paidBy, PaidBy.upi);
      expect(paid.paidOn, DateTime(2026, 12, 21));
      expect(find.byKey(const Key('slip-share')), findsOneWidget);
      expect(find.byKey(const Key('slip-save')), findsNothing);
    });

    testWidgets('staff sees their own pay slips', (t) async {
      _phone(t);
      final (repo, s) = await _setUp();
      final pay = DemoPayRepository();
      final job = (await repo.myJobs(_worker)).single;
      await _open(t, _state(_worker, repo, pay: pay), MySlipsScreen(job: job));
      expect(find.byKey(const Key('my-slips-empty')), findsOneWidget);
      await pay.saveSlip(
        _owner.id,
        PaySlip(
          staffId: s.id,
          month: DateTime(2026, 11),
          type: PayType.day,
          rate: 700,
          daysInMonth: 30,
          paidDays: 22,
          gross: grossPay(PayType.day, 700, 22, 30),
          present: 22,
        ),
      );
      await _open(t, _state(_worker, repo, pay: pay), MySlipsScreen(job: job));
      expect(find.byKey(const Key('slip-card')), findsOneWidget);
      expect(find.text('₹15,400'), findsWidgets);
      expect(find.text('Not paid yet'), findsOneWidget);
    });
  });
}
