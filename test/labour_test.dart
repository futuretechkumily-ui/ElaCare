import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/labour/labour.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/notify/notifications.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:material_ui/material_ui.dart';

const _joseph = Profile(
  id: 'p',
  name: 'Joseph',
  phone: '+919000000011',
  role: UserRole.planter,
  lang: 'en',
);
const _bikash = Profile(
  id: 'leader',
  name: 'Bikash',
  phone: '+919000000012',
  role: UserRole.worker,
  lang: 'or',
);
final _today = DateTime(2027, 1, 4);
DateTime _clock() => DateTime(2027, 1, 4, 9);

LabourGroup _group({
  String id = 'g',
  List<String> skills = const ['harvest'],
  int wage = 550,
  double lat = 9.605,
  double lon = 77.164,
  int travel = 30,
  DateTime? from,
  DateTime? to,
  bool verified = false,
  double? rating,
}) => LabourGroup(
  id: id,
  leaderId: 'l-$id',
  leaderName: 'L',
  name: id,
  homeState: 'odisha',
  size: 20,
  skills: skills,
  expectedWage: wage,
  basePlace: 'Kumily',
  lat: lat,
  lon: lon,
  travelKm: travel,
  availableFrom: from,
  availableTo: to,
  verified: verified,
  ratingAvg: rating,
  ratingCount: rating == null ? 0 : 3,
);

LabourJob _job({int wage = 550, DateTime? start, int days = 5}) => LabourJob(
  id: 'j',
  planterId: 'p',
  planterName: 'Joseph',
  workType: 'harvest',
  workersNeeded: 20,
  startDate: start ?? _today,
  days: days,
  wage: wage,
  place: 'Kumily',
  lat: 9.605,
  lon: 77.164,
);

JobDraft _draft({int wage = 600, String type = 'harvest'}) => JobDraft(
  workType: type,
  workersNeeded: 20,
  startDate: _today.add(const Duration(days: 2)),
  days: 5,
  wage: wage,
  place: 'Kumily',
  lat: 9.605,
  lon: 77.164,
);

void main() {
  group('matching', () {
    test('wage fit bands', () {
      expect(wageFit(550, 550), WageFit.fits);
      expect(wageFit(500, 550), WageFit.close); // within 10%
      expect(wageFit(490, 550), WageFit.low);
    });

    test('skill, dates and distance decide a match', () {
      final j = _job();
      expect(isMatch(j, _group()), isTrue);
      expect(isMatch(j, _group(skills: ['shade'])), isFalse);
      expect(
        isMatch(j, _group(from: _today.add(const Duration(days: 10)))),
        isFalse,
      );
      expect(
        isMatch(j, _group(to: _today.subtract(const Duration(days: 1)))),
        isFalse,
      );
      expect(
        isMatch(j, _group(to: _today.add(const Duration(days: 1)))),
        isTrue,
        reason: 'partly free is still a match',
      );
      // Bodinayakanur is about 22 km from Kumily.
      expect(isMatch(j, _group(lat: 10.011, lon: 77.349, travel: 10)), isFalse);
      expect(isMatch(j, _group(lat: 10.011, lon: 77.349, travel: 60)), isTrue);
    });

    test('order: wage fit, verified, rating, distance', () {
      final list = matchGroups(_job(wage: 550), [
        _group(id: 'low', wage: 700),
        _group(id: 'far', lat: 9.70, lon: 77.16, verified: true),
        _group(id: 'near', verified: true),
        _group(id: 'rated', rating: 4.8),
        _group(id: 'plain'),
      ]);
      expect(
        [for (final m in list) m.group.id],
        ['near', 'far', 'rated', 'plain', 'low'],
      );
    });
  });

  group('rules', () {
    test('minimum wage and the open-job limit', () {
      expect(
        () => checkJob(
          _draft(wage: 400),
          defaultWorkTypes,
          openJobs: 0,
          limit: 1,
        ),
        throwsA(
          isA<LabourRuleError>()
              .having((e) => e.key, 'key', 'lab.err.minWage')
              .having((e) => e.value, 'value', 570),
        ),
      );
      // ₹570 is the minimum for every day job, weeding too (Jinu, 20-12).
      checkJob(
        _draft(wage: 570, type: 'weed'),
        defaultWorkTypes,
        openJobs: 0,
        limit: 1,
      );
      expect(
        () => checkJob(_draft(), defaultWorkTypes, openJobs: 1, limit: 1),
        throwsA(
          isA<LabourRuleError>().having((e) => e.key, 'k', 'lab.err.limit'),
        ),
      );
      expect(jobLimit(paid: false), 1);
      expect(jobLimit(paid: true), 3);
    });

    test('every work type has all app languages', () {
      for (final w in defaultWorkTypes) {
        expect(w.names.keys.toSet(), AppLang.values.toSet(), reason: w.code);
      }
    });

    test('labour screens a worker sees have Odia and Bengali', () {
      for (final k in [
        'lab.leaderIntro',
        'lab.apply',
        'lab.slip',
        'lab.confirmPaid',
        'lab.teamHint',
        'n.labour_offer',
        'n.labour_paid',
      ]) {
        expect(stringEntry(k)![AppLang.or], isNotNull, reason: k);
        expect(stringEntry(k)![AppLang.bn], isNotNull, reason: k);
      }
      // Planter-only text falls back to Hindi for Odia readers.
      expect(tr('lab.postJob', AppLang.or), tr('lab.postJob', AppLang.hi));
    });

    test('notification names the work in the reader language', () {
      final n = AppNotification(
        id: '1',
        kind: 'labour_offer',
        data: const {
          'work': 'harvest',
          'place': 'Kumily',
          'workers': 20,
          'price': 600,
        },
        createdAt: _today,
      );
      expect(
        n.text(AppLang.en),
        'New job offer: Harvesting at Kumily, 20 people, ₹600/day',
      );
      expect(n.text(AppLang.ml), contains('ഏലക്ക എടുക്കൽ'));
      expect(n.text(AppLang.or), contains('ଅଳେଇଚ ତୋଳା'));
    });
  });

  group('demo flow', () {
    test('offer, counter, accept, attendance, pay, rate', () async {
      final repo = DemoLabourRepository(clock: _clock);
      final group = await repo.saveGroup(
        _bikash,
        GroupDraft(
          name: 'Ganjam 2',
          homeState: 'odisha',
          size: 25,
          skills: const ['harvest'],
          expectedWage: 560,
          basePlace: 'Kumily',
          lat: 9.605,
          lon: 77.164,
        ),
      );
      await repo.addMember(
        group.id,
        const GroupMember(name: 'Ram', aadhaarLast4: '1234'),
      );
      final job = await repo.postJob(_joseph, _draft(wage: 580), limit: 1);
      expect(
        () => repo.postJob(_joseph, _draft(), limit: 1),
        throwsA(isA<LabourRuleError>()),
      );

      final matches = matchGroups(job, await repo.groups());
      expect(matches.map((m) => m.group.id), contains(group.id));

      final offer = await repo.makeOffer(_joseph, job.id, group.id, 580, 20);
      expect(offer.fromPlanter, isTrue);
      expect(offer.planterToAct, isFalse);
      // The planter cannot answer their own offer.
      expect(
        () => repo.respond(_joseph, offer.id, 'accept'),
        throwsA(isA<LabourRuleError>()),
      );
      // Counter below the minimum is refused.
      expect(
        () => repo.respond(_bikash, offer.id, 'counter', wage: 300),
        throwsA(isA<LabourRuleError>()),
      );
      await repo.respond(_bikash, offer.id, 'counter', wage: 600);
      final countered = (await repo.offersForJob(job.id)).single;
      expect(countered.status, OfferStatus.countered);
      expect(countered.planterToAct, isTrue);

      final bookingId = await repo.respond(_joseph, offer.id, 'accept');
      expect(bookingId, isNotNull);
      expect((await repo.job(job.id))!.status, JobStatus.filled);

      final contact = await repo.contact(_bikash, bookingId!);
      expect(contact!.name, 'Joseph');

      await repo.setAttendance(
        bookingId,
        _today.add(const Duration(days: 2)),
        18,
      );
      await repo.setAttendance(
        bookingId,
        _today.add(const Duration(days: 3)),
        20,
      );
      var b = (await repo.booking(bookingId, 'p'))!;
      expect(b.wage, 600);
      expect(b.workerDays, 38);
      expect(b.amountDue, 38 * 600);

      expect(
        () => repo.rate(_joseph, bookingId, 5),
        throwsA(isA<LabourRuleError>()),
      );
      await repo.bookingStep(_joseph, bookingId, 'paid');
      await repo.bookingStep(_bikash, bookingId, 'received');
      await repo.rate(_joseph, bookingId, 5);
      b = (await repo.booking(bookingId, 'p'))!;
      expect(b.status, BookingStatus.done);
      expect(b.paidConfirmed, isTrue);
      expect(b.myRating, 5);
    });

    test('changing name or size needs a new check by admin', () async {
      final repo = DemoLabourRepository(clock: _clock);
      GroupDraft d(int size) => GroupDraft(
        name: 'Team',
        homeState: 'odisha',
        size: size,
        skills: const ['harvest'],
        expectedWage: 500,
        basePlace: 'Kumily',
      );
      final g = await repo.saveGroup(_bikash, d(10));
      await repo.verifyGroup(g.id, verified: true);
      expect((await repo.myGroup(_bikash.id))!.verified, isTrue);
      await repo.saveGroup(_bikash, d(10));
      expect((await repo.myGroup(_bikash.id))!.verified, isTrue);
      await repo.saveGroup(_bikash, d(12));
      expect((await repo.myGroup(_bikash.id))!.verified, isFalse);
    });
  });

  group('screens', () {
    Future<AppState> pump(WidgetTester tester, Profile me, AppLang lang) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      final state =
          AppState(
              auth: DemoAuthService(),
              market: DemoMarketRepository(),
              isDemo: true,
              clock: _clock,
            )
            ..setLanguage(lang)
            ..setProfile(me);
      await tester.pumpWidget(HighRangeApp(state: state));
      await tester.pumpAndSettle();
      return state;
    }

    testWidgets('planter posts a job, offers to a group and gets a booking', (
      tester,
    ) async {
      final state = await pump(tester, _joseph, AppLang.en);
      await tester.scrollUntilVisible(
        find.byKey(const Key('feature-labour')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('feature-labour')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('feature-labour')));
      await tester.pumpAndSettle();
      expect(find.text('Find workers'), findsOneWidget);

      await tester.tap(find.byKey(const Key('post-job')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('job-wage')), '400');
      await tester.scrollUntilVisible(
        find.byKey(const Key('job-save')),
        300,
        scrollable: find
            .ancestor(
              of: find.byKey(const Key('job-workers')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('job-save')));
      await tester.pumpAndSettle();
      expect(
        find.text('Wage cannot be below the minimum wage (₹570)'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5)); // snackbar goes
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('job-wage')), '600');
      await tester.tap(find.byKey(const Key('job-save')));
      await tester.pumpAndSettle();
      // Job detail with matching groups (demo: Ganjam team, Kumily).
      expect(find.text('Matching groups'), findsOneWidget);
      expect(find.text('Ganjam team'), findsOneWidget);

      await tester.tap(find.byKey(const Key('offer-to-demo-grp-odisha')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('offer-send')));
      await tester.pumpAndSettle();
      // The demo group accepts at once (₹600 ≥ ₹550 asked).
      final bookings = await state.labour.bookingsForPlanter('p');
      expect(bookings.single.group.name, 'Ganjam team');
      expect(find.text('Offers'), findsOneWidget);
      expect(find.text('Accepted and booked'), findsOneWidget);

      // The booking shows the phone and the work slip.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('booking-${bookings.single.id}')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('work-slip')), findsOneWidget);
      expect(find.byKey(const Key('call-labour')), findsOneWidget);
    });

    testWidgets('leader in Odia makes a group and applies for a job', (
      tester,
    ) async {
      final state = await pump(tester, _bikash, AppLang.or);
      expect(find.text('ଶ୍ରମିକ ଗୋଷ୍ଠୀ: କାମ ଖୋଜନ୍ତୁ'), findsOneWidget);
      await tester.tap(find.byKey(const Key('labour-card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('make-group')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('grp-name')), 'Ganjam 2');
      await tester.enterText(find.byKey(const Key('grp-size')), '30');
      await tester.tap(find.byKey(const Key('skill-harvest')));
      await tester.enterText(find.byKey(const Key('grp-wage')), '550');
      await tester.pumpAndSettle();
      // Vandanmedu job is ~11 km from Kumily.
      await tester.scrollUntilVisible(
        find.byKey(const Key('grp-save')),
        300,
        scrollable: find
            .ancestor(
              of: find.byKey(const Key('grp-name')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('grp-save')));
      await tester.pumpAndSettle();
      expect(find.text('Ganjam 2'), findsOneWidget);
      expect(find.byKey(const Key('apply-demo-job-1')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('apply-demo-job-1')));
      await tester.tap(find.byKey(const Key('apply-demo-job-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('offer-send')));
      await tester.pumpAndSettle();
      final g = (await state.labour.myGroup('leader'))!;
      final b = await state.labour.bookingsForGroup(g.id);
      expect(b.single.job.planterName, 'Thomas (Vandanmedu)');
      expect(b.single.wage, 600);
    });

    testWidgets('admin verifies a group and changes a minimum wage', (
      tester,
    ) async {
      const admin = Profile(
        id: 'a',
        name: 'Admin',
        phone: '+919000000002',
        role: UserRole.admin,
        lang: 'en',
      );
      final state = await pump(tester, admin, AppLang.en);
      await tester.scrollUntilVisible(
        find.byKey(const Key('admin-labour')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const Key('admin-labour')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin-labour')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('verify-demo-grp-bengal')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('verify-demo-grp-bengal')));
      await tester.pumpAndSettle();
      expect((await state.labour.group('demo-grp-bengal'))!.verified, isTrue);
      await tester.scrollUntilVisible(
        find.byKey(const Key('wt-harvest')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('wt-harvest')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('min-wage')), '520');
      await tester.tap(find.byKey(const Key('min-wage-save')));
      await tester.pumpAndSettle();
      final wt = (await state.labour.workTypes()).firstWhere(
        (t) => t.code == 'harvest',
      );
      expect(wt.minWage, 520);
    });
  });
}
