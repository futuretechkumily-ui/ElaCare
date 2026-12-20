import 'package:supabase_flutter/supabase_flutter.dart';

import '../contact/contact.dart';
import '../inputs/models.dart' show distanceKm;
import '../l10n/strings.dart';
import '../services/auth_service.dart';

/// Labour marketplace: planters post jobs, worker group leaders post their
/// group; offers go back and forth once; an accepted offer is a booking.
/// ElaCare never handles the wage money (see migration 0023).

enum PayBasis { day, kg, contract }

class WorkType {
  const WorkType({
    required this.code,
    required this.names,
    this.payBasis = PayBasis.day,
    required this.minWage,
    this.sort = 0,
    this.active = true,
  });
  final String code;
  final Map<AppLang, String> names;
  final PayBasis payBasis;

  /// Lowest daily wage a job may offer (admin keeps it current).
  final int minWage;
  final int sort;
  final bool active;

  String name(AppLang l) => pickLang(names, l);

  WorkType copyWith({int? minWage, bool? active}) => WorkType(
    code: code,
    names: names,
    payBasis: payBasis,
    minWage: minWage ?? this.minWage,
    sort: sort,
    active: active ?? this.active,
  );

  static Map<AppLang, String> namesFromJson(Map<String, dynamic> j) => {
    for (final l in AppLang.values)
      if (j[l.code] is String) l: j[l.code] as String,
  };
}

/// Same list as the migration. Wages: Kerala agriculture minimum
/// raised to ₹570 for all day work (Jinu, 2026-12-20); the admin can change it.
const defaultWorkTypes = <WorkType>[
  WorkType(
    code: 'harvest',
    minWage: 570,
    sort: 1,
    names: {
      AppLang.ml: 'ഏലക്ക എടുക്കൽ',
      AppLang.ta: 'காய் பறிப்பு',
      AppLang.hi: 'इलायची तुड़ाई',
      AppLang.en: 'Harvesting',
      AppLang.or: 'ଅଳେଇଚ ତୋଳା',
      AppLang.bn: 'এলাচ তোলা',
    },
  ),
  WorkType(
    code: 'manure',
    minWage: 570,
    sort: 2,
    names: {
      AppLang.ml: 'മണ്ണിടൽ / വളമിടൽ',
      AppLang.ta: 'மண் / உரம் இடுதல்',
      AppLang.hi: 'मिट्टी / खाद डालना',
      AppLang.en: 'Manuring / earthing up',
      AppLang.or: 'ମାଟି / ସାର ଦେବା',
      AppLang.bn: 'মাটি / সার দেওয়া',
    },
  ),
  WorkType(
    code: 'shade',
    minWage: 570,
    sort: 3,
    names: {
      AppLang.ml: 'ഷെയ്ഡ് വെട്ട്',
      AppLang.ta: 'நிழல் மரம் வெட்டுதல்',
      AppLang.hi: 'छाया पेड़ छँटाई',
      AppLang.en: 'Shade cutting',
      AppLang.or: 'ଛାଇ ଗଛ କଟା',
      AppLang.bn: 'ছায়া গাছ ছাঁটা',
    },
  ),
  WorkType(
    code: 'trash',
    minWage: 570,
    sort: 4,
    names: {
      AppLang.ml: 'ചിമ്പ് വൃത്തിയാക്കൽ',
      AppLang.ta: 'தூர் சுத்தம்',
      AppLang.hi: 'पौधे की सफ़ाई',
      AppLang.en: 'Trashing / tiller cleaning',
      AppLang.or: 'ଗଛ ସଫା',
      AppLang.bn: 'গাছ পরিষ্কার',
    },
  ),
  WorkType(
    code: 'weed',
    minWage: 570,
    sort: 5,
    names: {
      AppLang.ml: 'കളയെടുപ്പ്',
      AppLang.ta: 'களை எடுத்தல்',
      AppLang.hi: 'निराई',
      AppLang.en: 'Weeding',
      AppLang.or: 'ଘାସ ବଛା',
      AppLang.bn: 'আগাছা তোলা',
    },
  ),
  WorkType(
    code: 'spray',
    minWage: 570,
    sort: 6,
    names: {
      AppLang.ml: 'മരുന്നടി',
      AppLang.ta: 'மருந்து தெளிப்பு',
      AppLang.hi: 'दवा छिड़काव',
      AppLang.en: 'Spraying',
      AppLang.or: 'ଔଷଧ ସିଞ୍ଚନ',
      AppLang.bn: 'ওষুধ স্প্রে',
    },
  ),
  WorkType(
    code: 'plant',
    minWage: 570,
    sort: 7,
    names: {
      AppLang.ml: 'പുതിയ തൈ നടീൽ',
      AppLang.ta: 'நடவு',
      AppLang.hi: 'पौध रोपाई',
      AppLang.en: 'Planting',
      AppLang.or: 'ଚାରା ରୋପଣ',
      AppLang.bn: 'চারা রোপণ',
    },
  ),
  WorkType(
    code: 'dryer',
    minWage: 570,
    sort: 8,
    names: {
      AppLang.ml: 'ഡ്രയർ / ഉണക്കൽ',
      AppLang.ta: 'உலர்த்தி',
      AppLang.hi: 'ड्रायर / सुखाई',
      AppLang.en: 'Dryer / curing',
      AppLang.or: 'ଡ୍ରାୟର / ଶୁଖାଇବା',
      AppLang.bn: 'ড্রায়ার / শুকানো',
    },
  ),
  WorkType(
    code: otherWork,
    minWage: 570,
    sort: 99,
    names: {
      AppLang.ml: 'മറ്റ് ജോലി (ടൈപ്പ് ചെയ്യുക)',
      AppLang.ta: 'வேறு வேலை (தட்டச்சு செய்க)',
      AppLang.hi: 'अन्य काम (लिखें)',
      AppLang.en: 'Other work (type it)',
      AppLang.or: 'ଅନ୍ୟ କାମ (ଲେଖନ୍ତୁ)',
      AppLang.bn: 'অন্য কাজ (লিখুন)',
    },
  ),
];

/// Work type code for a job the planter names in their own words.
const otherWork = 'other';

/// Name of a work code in [lang] using the default list (for notifications).
String workTypeName(String code, AppLang lang) {
  for (final w in defaultWorkTypes) {
    if (w.code == code) return w.name(lang);
  }
  return code;
}

const homeStates = [
  'odisha',
  'west_bengal',
  'tamil_nadu',
  'kerala',
  'assam',
  'jharkhand',
  'bihar',
  'other',
];

class GroupMember {
  const GroupMember({
    this.id,
    required this.name,
    this.homeState,
    this.aadhaarLast4,
    this.athidhiId,
  });
  final String? id;
  final String name;
  final String? homeState;
  final String? aadhaarLast4;
  final String? athidhiId;
}

class LabourGroup {
  const LabourGroup({
    required this.id,
    required this.leaderId,
    required this.leaderName,
    required this.name,
    required this.homeState,
    this.languages = const [],
    required this.size,
    required this.skills,
    required this.expectedWage,
    this.needsFood = false,
    this.needsStay = false,
    required this.basePlace,
    this.lat,
    this.lon,
    this.travelKm = 30,
    this.availableFrom,
    this.availableTo,
    this.verified = false,
    this.hidden = false,
    this.ratingAvg,
    this.ratingCount = 0,
    this.members = const [],
  });

  final String id;
  final String leaderId;
  final String leaderName;
  final String name;
  final String homeState;
  final List<String> languages;
  final int size;
  final List<String> skills;
  final int expectedWage;
  final bool needsFood;
  final bool needsStay;
  final String basePlace;
  final double? lat;
  final double? lon;
  final int travelKm;
  final DateTime? availableFrom;
  final DateTime? availableTo;
  final bool verified;
  final bool hidden;
  final double? ratingAvg;
  final int ratingCount;
  final List<GroupMember> members;

  LabourGroup copyWith({
    bool? verified,
    bool? hidden,
    List<GroupMember>? members,
    double? ratingAvg,
    int? ratingCount,
  }) => LabourGroup(
    id: id,
    leaderId: leaderId,
    leaderName: leaderName,
    name: name,
    homeState: homeState,
    languages: languages,
    size: size,
    skills: skills,
    expectedWage: expectedWage,
    needsFood: needsFood,
    needsStay: needsStay,
    basePlace: basePlace,
    lat: lat,
    lon: lon,
    travelKm: travelKm,
    availableFrom: availableFrom,
    availableTo: availableTo,
    verified: verified ?? this.verified,
    hidden: hidden ?? this.hidden,
    ratingAvg: ratingAvg ?? this.ratingAvg,
    ratingCount: ratingCount ?? this.ratingCount,
    members: members ?? this.members,
  );
}

enum JobStatus { open, filled, closed }

class LabourJob {
  const LabourJob({
    required this.id,
    required this.planterId,
    required this.planterName,
    required this.workType,
    required this.workersNeeded,
    required this.startDate,
    required this.days,
    required this.wage,
    this.food = false,
    this.stay = false,
    this.transport = false,
    required this.place,
    this.lat,
    this.lon,
    this.note,
    this.status = JobStatus.open,
    this.planterRating,
    this.customWork,
  });

  final String id;
  final String planterId;
  final String planterName;
  final String workType;
  final int workersNeeded;
  final DateTime startDate;
  final int days;
  final int wage;
  final bool food;
  final bool stay;
  final bool transport;
  final String place;
  final double? lat;
  final double? lon;
  final String? note;
  final JobStatus status;
  final double? planterRating;

  /// The planter's own name for the work when [workType] is [otherWork].
  final String? customWork;

  DateTime get endDate => startDate.add(Duration(days: days - 1));

  LabourJob copyWith({JobStatus? status}) => LabourJob(
    id: id,
    planterId: planterId,
    planterName: planterName,
    workType: workType,
    workersNeeded: workersNeeded,
    startDate: startDate,
    days: days,
    wage: wage,
    food: food,
    stay: stay,
    transport: transport,
    place: place,
    lat: lat,
    lon: lon,
    note: note,
    status: status ?? this.status,
    planterRating: planterRating,
    customWork: customWork,
  );
}

/// What a new job needs from the planter.
class JobDraft {
  const JobDraft({
    required this.workType,
    required this.workersNeeded,
    required this.startDate,
    required this.days,
    required this.wage,
    this.food = false,
    this.stay = false,
    this.transport = false,
    required this.place,
    this.lat,
    this.lon,
    this.note,
    this.customWork,
  });
  final String workType;
  final int workersNeeded;
  final DateTime startDate;
  final int days;
  final int wage;
  final bool food;
  final bool stay;
  final bool transport;
  final String place;
  final double? lat;
  final double? lon;
  final String? note;
  final String? customWork;
}

/// A group profile as the leader fills it in.
class GroupDraft {
  const GroupDraft({
    required this.name,
    required this.homeState,
    required this.size,
    required this.skills,
    required this.expectedWage,
    this.needsFood = false,
    this.needsStay = false,
    required this.basePlace,
    this.lat,
    this.lon,
    this.travelKm = 30,
    this.availableFrom,
    this.availableTo,
    this.languages = const [],
  });
  final String name;
  final String homeState;
  final int size;
  final List<String> skills;
  final int expectedWage;
  final bool needsFood;
  final bool needsStay;
  final String basePlace;
  final double? lat;
  final double? lon;
  final int travelKm;
  final DateTime? availableFrom;
  final DateTime? availableTo;
  final List<String> languages;
}

enum OfferStatus { sent, countered, accepted, declined }

class LabourOffer {
  const LabourOffer({
    required this.id,
    required this.jobId,
    required this.groupId,
    required this.fromPlanter,
    required this.wage,
    required this.workers,
    this.counterWage,
    this.status = OfferStatus.sent,
  });
  final String id;
  final String jobId;
  final String groupId;
  final bool fromPlanter;
  final int wage;
  final int workers;
  final int? counterWage;
  final OfferStatus status;

  int get finalWage => counterWage ?? wage;

  /// Whose move it is: true = the planter, false = the leader, null = none.
  bool? get planterToAct => switch (status) {
    OfferStatus.sent => !fromPlanter,
    OfferStatus.countered => fromPlanter,
    _ => null,
  };

  LabourOffer copyWith({OfferStatus? status, int? counterWage}) => LabourOffer(
    id: id,
    jobId: jobId,
    groupId: groupId,
    fromPlanter: fromPlanter,
    wage: wage,
    workers: workers,
    counterWage: counterWage ?? this.counterWage,
    status: status ?? this.status,
  );
}

enum BookingStatus { booked, done, cancelled }

class LabourBooking {
  const LabourBooking({
    required this.id,
    required this.job,
    required this.group,
    required this.wage,
    required this.workers,
    this.status = BookingStatus.booked,
    this.paidMarked = false,
    this.paidConfirmed = false,
    this.attendance = const {},
    this.myRating,
  });
  final String id;
  final LabourJob job;
  final LabourGroup group;
  final int wage;
  final int workers;
  final BookingStatus status;
  final bool paidMarked;
  final bool paidConfirmed;

  /// Day (date only) → workers present.
  final Map<DateTime, int> attendance;

  /// Stars the signed-in user gave, if any.
  final int? myRating;

  int get workerDays => attendance.values.fold(0, (s, v) => s + v);

  /// Wage total from the attendance so far (day-rate jobs).
  int get amountDue => workerDays * wage;

  LabourBooking copyWith({
    BookingStatus? status,
    bool? paidMarked,
    bool? paidConfirmed,
    Map<DateTime, int>? attendance,
    int? myRating,
  }) => LabourBooking(
    id: id,
    job: job,
    group: group,
    wage: wage,
    workers: workers,
    status: status ?? this.status,
    paidMarked: paidMarked ?? this.paidMarked,
    paidConfirmed: paidConfirmed ?? this.paidConfirmed,
    attendance: attendance ?? this.attendance,
    myRating: myRating ?? this.myRating,
  );
}

class LabourReport {
  const LabourReport({
    required this.id,
    required this.reporterName,
    required this.reason,
    this.bookingId,
    this.targetId,
    this.open = true,
    required this.createdAt,
  });
  final String id;
  final String reporterName;
  final String reason;
  final String? bookingId;
  final String? targetId;
  final bool open;
  final DateTime createdAt;
}

/// Raised for a rule the app checks before saving (also checked by the
/// database). [key] is a string key; [value] goes into its {n}.
class LabourRuleError implements Exception {
  const LabourRuleError(this.key, [this.value]);
  final String key;
  final int? value;
  @override
  String toString() => 'LabourRuleError($key, $value)';
}

// Matching -------------------------------------------------------------------

enum WageFit { fits, close, low }

/// How the job's wage compares with what the group asks.
WageFit wageFit(int offered, int expected) {
  if (offered >= expected) return WageFit.fits;
  if (offered * 10 >= expected * 9) return WageFit.close;
  return WageFit.low;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

bool datesOverlap(LabourJob job, LabourGroup g) {
  final from = g.availableFrom, to = g.availableTo;
  if (from != null && _day(job.endDate).isBefore(_day(from))) return false;
  if (to != null && _day(job.startDate).isAfter(_day(to))) return false;
  return true;
}

double? jobDistanceKm(LabourJob job, LabourGroup g) {
  if (job.lat == null || job.lon == null || g.lat == null || g.lon == null) {
    return null;
  }
  return distanceKm(job.lat!, job.lon!, g.lat!, g.lon!);
}

/// The job is a match for the group: right skill, dates fit, within the
/// distance the group travels.
bool isMatch(LabourJob job, LabourGroup g) {
  if (g.hidden) return false;
  if (job.workType != otherWork && !g.skills.contains(job.workType)) {
    return false;
  }
  if (!datesOverlap(job, g)) return false;
  final km = jobDistanceKm(job, g);
  if (km != null && km > g.travelKm) return false;
  return true;
}

class GroupMatch {
  const GroupMatch(this.group, this.fit, this.km);
  final LabourGroup group;
  final WageFit fit;
  final double? km;
}

class JobMatch {
  const JobMatch(this.job, this.fit, this.km);
  final LabourJob job;
  final WageFit fit;
  final double? km;
}

int _compareCommon(
  WageFit fa,
  WageFit fb,
  bool va,
  bool vb,
  double? ra,
  double? rb,
  double? ka,
  double? kb,
) {
  final c = fa.index.compareTo(fb.index);
  if (c != 0) return c;
  if (va != vb) return va ? -1 : 1;
  final r = (rb ?? 0).compareTo(ra ?? 0);
  if (r != 0) return r;
  return (ka ?? 9999).compareTo(kb ?? 9999);
}

/// Groups for a planter's job: wage fit first, then verified, rating, nearest.
List<GroupMatch> matchGroups(LabourJob job, Iterable<LabourGroup> groups) {
  final out = [
    for (final g in groups)
      if (isMatch(job, g))
        GroupMatch(g, wageFit(job.wage, g.expectedWage), jobDistanceKm(job, g)),
  ];
  out.sort(
    (a, b) => _compareCommon(
      a.fit,
      b.fit,
      a.group.verified,
      b.group.verified,
      a.group.ratingAvg,
      b.group.ratingAvg,
      a.km,
      b.km,
    ),
  );
  return out;
}

/// Open jobs for a group, same order.
List<JobMatch> matchJobs(LabourGroup g, Iterable<LabourJob> jobs) {
  final out = [
    for (final j in jobs)
      if (j.status == JobStatus.open && isMatch(j, g))
        JobMatch(j, wageFit(j.wage, g.expectedWage), jobDistanceKm(j, g)),
  ];
  out.sort((a, b) {
    final c = a.fit.index.compareTo(b.fit.index);
    if (c != 0) return c;
    final r = (b.job.planterRating ?? 0).compareTo(a.job.planterRating ?? 0);
    if (r != 0) return r;
    final k = (a.km ?? 9999).compareTo(b.km ?? 9999);
    if (k != 0) return k;
    return a.job.startDate.compareTo(b.job.startDate);
  });
  return out;
}

/// Open jobs a planter may have at once.
int jobLimit({required bool paid}) => paid ? 3 : 1;

/// Throws [LabourRuleError] when the job breaks a rule.
void checkJob(
  JobDraft d,
  List<WorkType> types, {
  required int openJobs,
  required int limit,
}) {
  final wt = types.firstWhere(
    (t) => t.code == d.workType,
    orElse: () => throw const LabourRuleError('lab.err.type'),
  );
  final custom = d.customWork?.trim() ?? '';
  if (d.workType == otherWork && (custom.length < 2 || custom.length > 60)) {
    throw const LabourRuleError('lab.err.customWork');
  }
  if (wt.payBasis == PayBasis.day && d.wage < wt.minWage) {
    throw LabourRuleError('lab.err.minWage', wt.minWage);
  }
  if (d.workersNeeded < 1 || d.days < 1) {
    throw const LabourRuleError('lab.err.numbers');
  }
  if (openJobs >= limit) throw LabourRuleError('lab.err.limit', limit);
}

// Repository -----------------------------------------------------------------

abstract class LabourRepository {
  Future<List<WorkType>> workTypes();
  Future<void> setMinWage(String code, int wage);

  // Planter
  Future<List<LabourJob>> myJobs(String planterId);
  Future<LabourJob> postJob(
    Profile planter,
    JobDraft draft, {
    required int limit,
  });
  Future<void> closeJob(String jobId);
  Future<List<LabourGroup>> groups();

  // Leader
  Future<LabourGroup?> myGroup(String leaderId);
  Future<LabourGroup> saveGroup(Profile leader, GroupDraft draft);
  Future<void> addMember(String groupId, GroupMember m);
  Future<void> removeMember(String groupId, String memberId);
  Future<List<LabourJob>> openJobs();

  // Both sides
  Future<List<LabourOffer>> offersForJob(String jobId);
  Future<List<LabourOffer>> offersForGroup(String groupId);
  Future<LabourJob?> job(String jobId);
  Future<LabourGroup?> group(String groupId);

  /// Planter → group or leader → job. The caller's side is worked out from
  /// [me]. Throws [LabourRuleError] for a wage under the minimum.
  Future<LabourOffer> makeOffer(
    Profile me,
    String jobId,
    String groupId,
    int wage,
    int workers,
  );

  /// 'accept', 'decline' or 'counter' (with [wage]). Accept returns the
  /// new booking id.
  Future<String?> respond(
    Profile me,
    String offerId,
    String action, {
    int? wage,
  });

  Future<List<LabourBooking>> bookingsForPlanter(String planterId);
  Future<List<LabourBooking>> bookingsForGroup(String groupId);
  Future<LabourBooking?> booking(String id, String meId);
  Future<void> setAttendance(String bookingId, DateTime day, int present);

  /// 'paid' (planter), 'received' (leader) or 'cancel'.
  Future<void> bookingStep(Profile me, String bookingId, String step);
  Future<void> rate(Profile me, String bookingId, int stars);

  /// The other side's name and phone; null unless booked.
  Future<Contact?> contact(Profile me, String bookingId);
  Future<void> report(
    Profile me,
    String reason, {
    String? bookingId,
    String? targetId,
  });

  // Admin
  Future<List<LabourGroup>> allGroups();
  Future<void> verifyGroup(
    String groupId, {
    required bool verified,
    bool hidden = false,
  });
  Future<List<LabourReport>> reports();
  Future<void> closeReport(String id);
}

/// Demo data: three groups near Kumily and one open job from another planter.
class DemoLabourRepository implements LabourRepository {
  DemoLabourRepository({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final DateTime Function() _clock;
  bool _seeded = false;
  int _next = 1;
  final List<WorkType> _types = [...defaultWorkTypes];
  final List<LabourGroup> _groups = [];
  final List<LabourJob> _jobs = [];
  final List<LabourOffer> _offers = [];
  final List<LabourBooking> _bookings = [];
  final Map<(String, String), int> _ratings = {};
  final List<LabourReport> _reports = [];

  String _id(String p) => '$p${_next++}';
  DateTime get _today => _day(_clock());

  void _seed() {
    if (_seeded) return;
    _seeded = true;
    final t = _today;
    _groups.addAll([
      LabourGroup(
        id: 'demo-grp-odisha',
        leaderId: 'demo-leader-1',
        leaderName: 'Bikash Nayak',
        name: 'Ganjam team',
        homeState: 'odisha',
        languages: const ['or', 'hi'],
        size: 40,
        skills: const ['harvest', 'manure', 'weed'],
        expectedWage: 550,
        needsStay: true,
        basePlace: 'Kumily',
        lat: 9.605,
        lon: 77.164,
        travelKm: 40,
        availableFrom: t,
        availableTo: t.add(const Duration(days: 60)),
        verified: true,
        ratingAvg: 4.6,
        ratingCount: 9,
      ),
      LabourGroup(
        id: 'demo-grp-bengal',
        leaderId: 'demo-leader-2',
        leaderName: 'Rafiq Sheikh',
        name: 'Murshidabad group',
        homeState: 'west_bengal',
        languages: const ['bn', 'hi'],
        size: 25,
        skills: const ['harvest', 'shade', 'trash'],
        expectedWage: 600,
        basePlace: 'Vandanmedu',
        lat: 9.704,
        lon: 77.155,
        travelKm: 30,
        ratingAvg: 4.1,
        ratingCount: 3,
      ),
      LabourGroup(
        id: 'demo-grp-theni',
        leaderId: 'demo-leader-3',
        leaderName: 'Murugan',
        name: 'Bodi workers',
        homeState: 'tamil_nadu',
        languages: const ['ta'],
        size: 15,
        skills: const ['harvest', 'dryer', 'spray'],
        expectedWage: 500,
        basePlace: 'Bodinayakanur',
        lat: 10.011,
        lon: 77.349,
        travelKm: 60,
        verified: true,
      ),
    ]);
    _jobs.add(
      LabourJob(
        id: 'demo-job-1',
        planterId: 'demo-thomas',
        planterName: 'Thomas (Vandanmedu)',
        workType: 'harvest',
        workersNeeded: 20,
        startDate: t.add(const Duration(days: 3)),
        days: 6,
        wage: 600,
        food: true,
        place: 'Vandanmedu',
        lat: 9.704,
        lon: 77.155,
        planterRating: 4.4,
      ),
    );
  }

  @override
  Future<List<WorkType>> workTypes() async =>
      [..._types]..sort((a, b) => a.sort.compareTo(b.sort));

  @override
  Future<void> setMinWage(String code, int wage) async {
    final i = _types.indexWhere((t) => t.code == code);
    _types[i] = _types[i].copyWith(minWage: wage);
  }

  @override
  Future<List<LabourJob>> myJobs(String planterId) async {
    _seed();
    return [
      for (final j in _jobs.reversed)
        if (j.planterId == planterId) j,
    ];
  }

  @override
  Future<LabourJob> postJob(
    Profile planter,
    JobDraft d, {
    required int limit,
  }) async {
    _seed();
    final open = _jobs
        .where((j) => j.planterId == planter.id && j.status == JobStatus.open)
        .length;
    checkJob(d, _types, openJobs: open, limit: limit);
    final job = LabourJob(
      id: _id('job'),
      planterId: planter.id,
      planterName: planter.name,
      workType: d.workType,
      customWork: d.workType == otherWork ? d.customWork?.trim() : null,
      workersNeeded: d.workersNeeded,
      startDate: _day(d.startDate),
      days: d.days,
      wage: d.wage,
      food: d.food,
      stay: d.stay,
      transport: d.transport,
      place: d.place,
      lat: d.lat,
      lon: d.lon,
      note: d.note,
    );
    _jobs.add(job);
    return job;
  }

  @override
  Future<void> closeJob(String jobId) async {
    final i = _jobs.indexWhere((j) => j.id == jobId);
    _jobs[i] = _jobs[i].copyWith(status: JobStatus.closed);
  }

  @override
  Future<List<LabourGroup>> groups() async {
    _seed();
    return [
      for (final g in _groups)
        if (!g.hidden) g,
    ];
  }

  @override
  Future<LabourGroup?> myGroup(String leaderId) async {
    _seed();
    for (final g in _groups) {
      if (g.leaderId == leaderId) return g;
    }
    return null;
  }

  @override
  Future<LabourGroup> saveGroup(Profile leader, GroupDraft d) async {
    _seed();
    final old = await myGroup(leader.id);
    final g = LabourGroup(
      id: old?.id ?? _id('grp'),
      leaderId: leader.id,
      leaderName: leader.name,
      name: d.name,
      homeState: d.homeState,
      languages: d.languages,
      size: d.size,
      skills: d.skills,
      expectedWage: d.expectedWage,
      needsFood: d.needsFood,
      needsStay: d.needsStay,
      basePlace: d.basePlace,
      lat: d.lat,
      lon: d.lon,
      travelKm: d.travelKm,
      availableFrom: d.availableFrom,
      availableTo: d.availableTo,
      // A changed name or size must be checked again (as in the database).
      verified:
          old != null &&
          old.verified &&
          old.name == d.name &&
          old.size == d.size,
      hidden: old?.hidden ?? false,
      ratingAvg: old?.ratingAvg,
      ratingCount: old?.ratingCount ?? 0,
      members: old?.members ?? const [],
    );
    _groups.removeWhere((x) => x.id == g.id);
    _groups.add(g);
    return g;
  }

  int _g(String id) => _groups.indexWhere((g) => g.id == id);

  @override
  Future<void> addMember(String groupId, GroupMember m) async {
    final i = _g(groupId);
    _groups[i] = _groups[i].copyWith(
      members: [
        ..._groups[i].members,
        GroupMember(
          id: _id('m'),
          name: m.name,
          homeState: m.homeState,
          aadhaarLast4: m.aadhaarLast4,
          athidhiId: m.athidhiId,
        ),
      ],
    );
  }

  @override
  Future<void> removeMember(String groupId, String memberId) async {
    final i = _g(groupId);
    _groups[i] = _groups[i].copyWith(
      members: [
        for (final m in _groups[i].members)
          if (m.id != memberId) m,
      ],
    );
  }

  @override
  Future<List<LabourJob>> openJobs() async {
    _seed();
    return [
      for (final j in _jobs)
        if (j.status == JobStatus.open) j,
    ];
  }

  @override
  Future<List<LabourOffer>> offersForJob(String jobId) async => [
    for (final o in _offers.reversed)
      if (o.jobId == jobId) o,
  ];

  @override
  Future<List<LabourOffer>> offersForGroup(String groupId) async => [
    for (final o in _offers.reversed)
      if (o.groupId == groupId) o,
  ];

  @override
  Future<LabourJob?> job(String jobId) async {
    _seed();
    for (final j in _jobs) {
      if (j.id == jobId) return j;
    }
    return null;
  }

  @override
  Future<LabourGroup?> group(String groupId) async {
    _seed();
    final i = _g(groupId);
    return i < 0 ? null : _groups[i];
  }

  WorkType _type(String code) => _types.firstWhere((t) => t.code == code);

  @override
  Future<LabourOffer> makeOffer(
    Profile me,
    String jobId,
    String groupId,
    int wage,
    int workers,
  ) async {
    final j = (await job(jobId))!;
    if (j.status != JobStatus.open) {
      throw const LabourRuleError('lab.err.closed');
    }
    final wt = _type(j.workType);
    if (wt.payBasis == PayBasis.day && wage < wt.minWage) {
      throw LabourRuleError('lab.err.minWage', wt.minWage);
    }
    final i = _offers.indexWhere(
      (o) => o.jobId == jobId && o.groupId == groupId,
    );
    if (i >= 0 && _offers[i].status != OfferStatus.declined) {
      throw const LabourRuleError('lab.err.offerExists');
    }
    final o = LabourOffer(
      id: i >= 0 ? _offers[i].id : _id('off'),
      jobId: jobId,
      groupId: groupId,
      fromPlanter: me.id == j.planterId,
      wage: wage,
      workers: workers,
    );
    if (i >= 0) _offers.removeAt(i);
    _offers.add(o);
    _autoReply(o);
    return o;
  }

  /// Demo only: the sample groups and planter answer by themselves, so a
  /// single phone can try the whole flow.
  void _autoReply(LabourOffer o) {
    final g = _groups[_g(o.groupId)];
    final j = _jobs.firstWhere((x) => x.id == o.jobId);
    final demoOther = o.fromPlanter
        ? g.leaderId.startsWith('demo-')
        : j.planterId.startsWith('demo-');
    if (!demoOther) return;
    final i = _offers.indexOf(o);
    if (o.fromPlanter && o.wage < g.expectedWage) {
      _offers[i] = o.copyWith(
        status: OfferStatus.countered,
        counterWage: g.expectedWage,
      );
    } else {
      _accept(_offers[i]);
    }
  }

  String _accept(LabourOffer o) {
    final i = _offers.indexWhere((x) => x.id == o.id);
    _offers[i] = o.copyWith(status: OfferStatus.accepted);
    final j = _jobs.firstWhere((x) => x.id == o.jobId);
    final b = LabourBooking(
      id: _id('bk'),
      job: j,
      group: _groups[_g(o.groupId)],
      wage: o.finalWage,
      workers: o.workers,
    );
    _bookings.add(b);
    final booked = _bookings
        .where((x) => x.job.id == j.id && x.status != BookingStatus.cancelled)
        .fold(0, (s, x) => s + x.workers);
    if (booked >= j.workersNeeded) {
      final k = _jobs.indexOf(j);
      _jobs[k] = j.copyWith(status: JobStatus.filled);
    }
    return b.id;
  }

  @override
  Future<String?> respond(
    Profile me,
    String offerId,
    String action, {
    int? wage,
  }) async {
    final i = _offers.indexWhere((o) => o.id == offerId);
    final o = _offers[i];
    final j = (await job(o.jobId))!;
    final g = (await group(o.groupId))!;
    final amPlanter = me.id == j.planterId;
    if (!amPlanter && me.id != g.leaderId) {
      throw const LabourRuleError('lab.err.notAllowed');
    }
    if (o.planterToAct != amPlanter) {
      throw const LabourRuleError('lab.err.notAllowed');
    }
    switch (action) {
      case 'decline':
        _offers[i] = o.copyWith(status: OfferStatus.declined);
        return null;
      case 'counter':
        if (o.status != OfferStatus.sent) {
          throw const LabourRuleError('lab.err.oneCounter');
        }
        final wt = _type(j.workType);
        if (wage == null ||
            (wt.payBasis == PayBasis.day && wage < wt.minWage)) {
          throw LabourRuleError('lab.err.minWage', wt.minWage);
        }
        _offers[i] = o.copyWith(
          status: OfferStatus.countered,
          counterWage: wage,
        );
        return null;
      case 'accept':
        if (j.status != JobStatus.open) {
          throw const LabourRuleError('lab.err.closed');
        }
        return _accept(o);
    }
    throw ArgumentError(action);
  }

  LabourBooking _fresh(LabourBooking b, String meId) =>
      b.copyWith(myRating: _ratings[(b.id, meId)]);

  @override
  Future<List<LabourBooking>> bookingsForPlanter(String planterId) async => [
    for (final b in _bookings.reversed)
      if (b.job.planterId == planterId) _fresh(b, planterId),
  ];

  @override
  Future<List<LabourBooking>> bookingsForGroup(String groupId) async {
    final g = await group(groupId);
    return [
      for (final b in _bookings.reversed)
        if (b.group.id == groupId) _fresh(b, g?.leaderId ?? ''),
    ];
  }

  @override
  Future<LabourBooking?> booking(String id, String meId) async {
    for (final b in _bookings) {
      if (b.id == id) return _fresh(b, meId);
    }
    return null;
  }

  int _b(String id) => _bookings.indexWhere((b) => b.id == id);

  @override
  Future<void> setAttendance(
    String bookingId,
    DateTime day,
    int present,
  ) async {
    final i = _b(bookingId);
    _bookings[i] = _bookings[i].copyWith(
      attendance: {..._bookings[i].attendance, _day(day): present},
    );
  }

  @override
  Future<void> bookingStep(Profile me, String bookingId, String step) async {
    final i = _b(bookingId);
    final b = _bookings[i];
    final amPlanter = me.id == b.job.planterId;
    if (step == 'paid' && amPlanter) {
      _bookings[i] = b.copyWith(paidMarked: true, status: BookingStatus.done);
    } else if (step == 'received' && me.id == b.group.leaderId) {
      _bookings[i] = b.copyWith(paidConfirmed: true);
    } else if (step == 'cancel' && b.status == BookingStatus.booked) {
      _bookings[i] = b.copyWith(status: BookingStatus.cancelled);
      final k = _jobs.indexWhere((j) => j.id == b.job.id);
      if (_jobs[k].status == JobStatus.filled) {
        _jobs[k] = _jobs[k].copyWith(status: JobStatus.open);
      }
    } else {
      throw const LabourRuleError('lab.err.notAllowed');
    }
  }

  @override
  Future<void> rate(Profile me, String bookingId, int stars) async {
    final b = _bookings[_b(bookingId)];
    if (b.status != BookingStatus.done) {
      throw const LabourRuleError('lab.err.notAllowed');
    }
    _ratings[(bookingId, me.id)] = stars;
  }

  @override
  Future<Contact?> contact(Profile me, String bookingId) async {
    final b = _bookings[_b(bookingId)];
    if (b.status == BookingStatus.cancelled) return null;
    return me.id == b.job.planterId
        ? Contact(name: b.group.leaderName, phone: '+919000000120')
        : Contact(name: b.job.planterName, phone: '+919000000121');
  }

  @override
  Future<void> report(
    Profile me,
    String reason, {
    String? bookingId,
    String? targetId,
  }) async {
    _reports.add(
      LabourReport(
        id: _id('rep'),
        reporterName: me.name,
        reason: reason,
        bookingId: bookingId,
        targetId: targetId,
        createdAt: _clock(),
      ),
    );
  }

  @override
  Future<List<LabourGroup>> allGroups() async {
    _seed();
    return [..._groups];
  }

  @override
  Future<void> verifyGroup(
    String groupId, {
    required bool verified,
    bool hidden = false,
  }) async {
    final i = _g(groupId);
    _groups[i] = _groups[i].copyWith(verified: verified, hidden: hidden);
  }

  @override
  Future<List<LabourReport>> reports() async => [
    for (final r in _reports.reversed)
      if (r.open) r,
  ];

  @override
  Future<void> closeReport(String id) async {
    final i = _reports.indexWhere((r) => r.id == id);
    final r = _reports[i];
    _reports[i] = LabourReport(
      id: r.id,
      reporterName: r.reporterName,
      reason: r.reason,
      bookingId: r.bookingId,
      targetId: r.targetId,
      open: false,
      createdAt: r.createdAt,
    );
  }
}

// Supabase -------------------------------------------------------------------

/// Turns a database error into the app's rule error where one fits.
Never _rethrow(Object e) {
  if (e is PostgrestException) {
    final m = e.message;
    final n = int.tryParse(e.hint ?? '');
    if (m.contains('below_min_wage')) {
      throw LabourRuleError('lab.err.minWage', n);
    }
    if (m.contains('job_limit')) throw LabourRuleError('lab.err.limit', n);
    if (m.contains('job_closed')) throw const LabourRuleError('lab.err.closed');
    if (m.contains('offer_exists')) {
      throw const LabourRuleError('lab.err.offerExists');
    }
    if (m.contains('one_counter_only')) {
      throw const LabourRuleError('lab.err.oneCounter');
    }
    if (m.contains('not_allowed')) {
      throw const LabourRuleError('lab.err.notAllowed');
    }
  }
  throw e;
}

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);
String _dateStr(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Tables and functions from migration 0023.
class SupabaseLabourRepository implements LabourRepository {
  SupabaseLabourRepository(this._db);
  final SupabaseClient _db;

  Future<Map<String, (double, int)>> _stats(Iterable<String> ids) async {
    final list = ids.toSet().toList();
    if (list.isEmpty) return {};
    final rows = await _db
        .from('labour_rating_stats')
        .select()
        .inFilter('ratee_id', list);
    return {
      for (final r in rows)
        r['ratee_id'] as String: (
          (r['avg_stars'] as num).toDouble(),
          r['ratings'] as int,
        ),
    };
  }

  LabourGroup _group(Map<String, dynamic> r, [Map<String, (double, int)>? s]) {
    final st = s?[r['leader_id']];
    return LabourGroup(
      id: r['id'] as String,
      leaderId: r['leader_id'] as String,
      leaderName: (r['leader_name'] as String?) ?? '',
      name: r['name'] as String,
      homeState: r['home_state'] as String,
      languages: List<String>.from(r['languages'] as List? ?? const []),
      size: r['size'] as int,
      skills: List<String>.from(r['skills'] as List? ?? const []),
      expectedWage: r['expected_wage'] as int,
      needsFood: r['needs_food'] as bool? ?? false,
      needsStay: r['needs_stay'] as bool? ?? false,
      basePlace: r['base_place'] as String,
      lat: (r['lat'] as num?)?.toDouble(),
      lon: (r['lon'] as num?)?.toDouble(),
      travelKm: r['travel_km'] as int? ?? 30,
      availableFrom: _date(r['available_from']),
      availableTo: _date(r['available_to']),
      verified: r['verified_at'] != null,
      hidden: r['hidden'] as bool? ?? false,
      ratingAvg: st?.$1,
      ratingCount: st?.$2 ?? 0,
      members: [
        for (final m in (r['labour_group_members'] as List? ?? const []))
          GroupMember(
            id: m['id'] as String,
            name: m['name'] as String,
            homeState: m['home_state'] as String?,
            aadhaarLast4: m['aadhaar_last4'] as String?,
            athidhiId: m['athidhi_id'] as String?,
          ),
      ],
    );
  }

  LabourJob _job(Map<String, dynamic> r, [Map<String, (double, int)>? s]) =>
      LabourJob(
        id: r['id'] as String,
        planterId: r['planter_id'] as String,
        planterName: (r['planter_name'] as String?) ?? '',
        workType: r['work_type'] as String,
        customWork: r['custom_work'] as String?,
        workersNeeded: r['workers_needed'] as int,
        startDate: DateTime.parse(r['start_date'] as String),
        days: r['days'] as int,
        wage: r['wage'] as int,
        food: r['food'] as bool? ?? false,
        stay: r['stay'] as bool? ?? false,
        transport: r['transport'] as bool? ?? false,
        place: r['place'] as String,
        lat: (r['lat'] as num?)?.toDouble(),
        lon: (r['lon'] as num?)?.toDouble(),
        note: r['note'] as String?,
        status: JobStatus.values.byName(r['status'] as String),
        planterRating: s?[r['planter_id']]?.$1,
      );

  LabourOffer _offer(Map<String, dynamic> r) => LabourOffer(
    id: r['id'] as String,
    jobId: r['job_id'] as String,
    groupId: r['group_id'] as String,
    fromPlanter: r['from_planter'] as bool,
    wage: r['wage'] as int,
    workers: r['workers'] as int,
    counterWage: r['counter_wage'] as int?,
    status: OfferStatus.values.byName(r['status'] as String),
  );

  @override
  Future<List<WorkType>> workTypes() async {
    final rows = await _db
        .from('labour_work_types')
        .select()
        .eq('active', true)
        .order('sort');
    return [
      for (final r in rows)
        WorkType(
          code: r['code'] as String,
          names: WorkType.namesFromJson(r['names'] as Map<String, dynamic>),
          payBasis: PayBasis.values.byName(r['pay_basis'] as String),
          minWage: r['min_wage'] as int,
          sort: r['sort'] as int,
        ),
    ];
  }

  @override
  Future<void> setMinWage(String code, int wage) =>
      _db.from('labour_work_types').update({'min_wage': wage}).eq('code', code);

  @override
  Future<List<LabourJob>> myJobs(String planterId) async {
    final rows = await _db
        .from('labour_jobs')
        .select()
        .eq('planter_id', planterId)
        .order('created_at', ascending: false);
    return rows.map(_job).toList();
  }

  @override
  Future<LabourJob> postJob(
    Profile planter,
    JobDraft d, {
    required int limit,
  }) async {
    try {
      final row = await _db
          .from('labour_jobs')
          .insert({
            'planter_id': planter.id,
            'work_type': d.workType,
            if (d.workType == otherWork) 'custom_work': d.customWork?.trim(),
            'workers_needed': d.workersNeeded,
            'start_date': _dateStr(d.startDate),
            'days': d.days,
            'wage': d.wage,
            'food': d.food,
            'stay': d.stay,
            'transport': d.transport,
            'place': d.place,
            'lat': d.lat,
            'lon': d.lon,
            'note': d.note,
          })
          .select()
          .single();
      return _job(row);
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<void> closeJob(String jobId) =>
      _db.from('labour_jobs').update({'status': 'closed'}).eq('id', jobId);

  @override
  Future<List<LabourGroup>> groups() async {
    final rows = await _db
        .from('labour_groups')
        .select()
        .eq('hidden', false)
        .order('updated_at', ascending: false)
        .limit(300);
    final s = await _stats(rows.map((r) => r['leader_id'] as String));
    return [for (final r in rows) _group(r, s)];
  }

  @override
  Future<LabourGroup?> myGroup(String leaderId) async {
    final rows = await _db
        .from('labour_groups')
        .select('*, labour_group_members(*)')
        .eq('leader_id', leaderId);
    if (rows.isEmpty) return null;
    final s = await _stats([leaderId]);
    return _group(rows.first, s);
  }

  @override
  Future<LabourGroup> saveGroup(Profile leader, GroupDraft d) async {
    final row = await _db
        .from('labour_groups')
        .upsert({
          'leader_id': leader.id,
          'name': d.name,
          'home_state': d.homeState,
          'languages': d.languages,
          'size': d.size,
          'skills': d.skills,
          'expected_wage': d.expectedWage,
          'needs_food': d.needsFood,
          'needs_stay': d.needsStay,
          'base_place': d.basePlace,
          'lat': d.lat,
          'lon': d.lon,
          'travel_km': d.travelKm,
          'available_from': d.availableFrom == null
              ? null
              : _dateStr(d.availableFrom!),
          'available_to': d.availableTo == null
              ? null
              : _dateStr(d.availableTo!),
        }, onConflict: 'leader_id')
        .select('*, labour_group_members(*)')
        .single();
    return _group(row);
  }

  @override
  Future<void> addMember(String groupId, GroupMember m) =>
      _db.from('labour_group_members').insert({
        'group_id': groupId,
        'name': m.name,
        'home_state': m.homeState,
        'adult': true,
        'aadhaar_last4': m.aadhaarLast4,
        'athidhi_id': m.athidhiId,
      });

  @override
  Future<void> removeMember(String groupId, String memberId) => _db
      .from('labour_group_members')
      .delete()
      .eq('id', memberId)
      .eq('group_id', groupId);

  @override
  Future<List<LabourJob>> openJobs() async {
    final rows = await _db
        .from('labour_jobs')
        .select()
        .eq('status', 'open')
        .order('start_date')
        .limit(300);
    final s = await _stats(rows.map((r) => r['planter_id'] as String));
    return [for (final r in rows) _job(r, s)];
  }

  @override
  Future<List<LabourOffer>> offersForJob(String jobId) async {
    final rows = await _db
        .from('labour_offers')
        .select()
        .eq('job_id', jobId)
        .order('updated_at', ascending: false);
    return rows.map(_offer).toList();
  }

  @override
  Future<List<LabourOffer>> offersForGroup(String groupId) async {
    final rows = await _db
        .from('labour_offers')
        .select()
        .eq('group_id', groupId)
        .order('updated_at', ascending: false);
    return rows.map(_offer).toList();
  }

  @override
  Future<LabourJob?> job(String jobId) async {
    final rows = await _db.from('labour_jobs').select().eq('id', jobId);
    if (rows.isEmpty) return null;
    final s = await _stats([rows.first['planter_id'] as String]);
    return _job(rows.first, s);
  }

  @override
  Future<LabourGroup?> group(String groupId) async {
    final rows = await _db
        .from('labour_groups')
        .select('*, labour_group_members(*)')
        .eq('id', groupId);
    if (rows.isEmpty) return null;
    final s = await _stats([rows.first['leader_id'] as String]);
    return _group(rows.first, s);
  }

  @override
  Future<LabourOffer> makeOffer(
    Profile me,
    String jobId,
    String groupId,
    int wage,
    int workers,
  ) async {
    try {
      final id = await _db.rpc(
        'labour_make_offer',
        params: {
          'p_job': jobId,
          'p_group': groupId,
          'p_wage': wage,
          'p_workers': workers,
        },
      );
      final row = await _db
          .from('labour_offers')
          .select()
          .eq('id', id as String)
          .single();
      return _offer(row);
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<String?> respond(
    Profile me,
    String offerId,
    String action, {
    int? wage,
  }) async {
    try {
      final r = await _db.rpc(
        'labour_respond_offer',
        params: {'p_offer': offerId, 'p_action': action, 'p_wage': wage},
      );
      return r as String?;
    } catch (e) {
      _rethrow(e);
    }
  }

  static const _bookingSelect =
      '*, labour_jobs!inner(*), labour_groups!inner(*, labour_group_members(*)), labour_attendance(*)';

  Future<List<LabourBooking>> _bookings(
    List<Map<String, dynamic>> rows,
    String meId,
  ) async {
    final ids = [for (final r in rows) r['id'] as String];
    final mine = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : await _db
              .from('labour_ratings')
              .select('booking_id, stars')
              .eq('rater_id', meId)
              .inFilter('booking_id', ids);
    final stars = {
      for (final m in mine) m['booking_id'] as String: m['stars'] as int,
    };
    return [
      for (final r in rows)
        LabourBooking(
          id: r['id'] as String,
          job: _job(r['labour_jobs'] as Map<String, dynamic>),
          group: _group(r['labour_groups'] as Map<String, dynamic>),
          wage: r['wage'] as int,
          workers: r['workers'] as int,
          status: BookingStatus.values.byName(r['status'] as String),
          paidMarked: r['paid_marked_at'] != null,
          paidConfirmed: r['paid_confirmed_at'] != null,
          attendance: {
            for (final a in (r['labour_attendance'] as List? ?? const []))
              DateTime.parse(a['day'] as String): a['present'] as int,
          },
          myRating: stars[r['id']],
        ),
    ];
  }

  @override
  Future<List<LabourBooking>> bookingsForPlanter(String planterId) async {
    final rows = await _db
        .from('labour_bookings')
        .select(_bookingSelect)
        .eq('labour_jobs.planter_id', planterId)
        .order('created_at', ascending: false);
    return _bookings(rows, planterId);
  }

  @override
  Future<List<LabourBooking>> bookingsForGroup(String groupId) async {
    final rows = await _db
        .from('labour_bookings')
        .select(_bookingSelect)
        .eq('group_id', groupId)
        .order('created_at', ascending: false);
    final leader = rows.isEmpty
        ? ''
        : (rows.first['labour_groups'] as Map)['leader_id'] as String;
    return _bookings(rows, leader);
  }

  @override
  Future<LabourBooking?> booking(String id, String meId) async {
    final rows = await _db
        .from('labour_bookings')
        .select(_bookingSelect)
        .eq('id', id);
    if (rows.isEmpty) return null;
    return (await _bookings(rows, meId)).first;
  }

  @override
  Future<void> setAttendance(String bookingId, DateTime day, int present) =>
      _db.from('labour_attendance').upsert({
        'booking_id': bookingId,
        'day': _dateStr(day),
        'present': present,
      });

  @override
  Future<void> bookingStep(Profile me, String bookingId, String step) async {
    try {
      await _db.rpc(
        'labour_booking_step',
        params: {'p_booking': bookingId, 'p_step': step},
      );
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<void> rate(Profile me, String bookingId, int stars) async {
    try {
      await _db.rpc(
        'labour_rate',
        params: {'p_booking': bookingId, 'p_stars': stars},
      );
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<Contact?> contact(Profile me, String bookingId) async {
    final rows = await _db.rpc(
      'labour_contact',
      params: {'p_booking': bookingId},
    ) as List;
    if (rows.isEmpty) return null;
    final r = rows.first as Map<String, dynamic>;
    return Contact(name: r['name'] as String, phone: r['phone'] as String);
  }

  @override
  Future<void> report(
    Profile me,
    String reason, {
    String? bookingId,
    String? targetId,
  }) => _db.from('labour_reports').insert({
    'reporter_id': me.id,
    'reason': reason,
    'booking_id': bookingId,
    'target_id': targetId,
  });

  @override
  Future<List<LabourGroup>> allGroups() async {
    final rows = await _db
        .from('labour_groups')
        .select('*, labour_group_members(*)')
        .order('created_at', ascending: false);
    final s = await _stats(rows.map((r) => r['leader_id'] as String));
    return [for (final r in rows) _group(r, s)];
  }

  @override
  Future<void> verifyGroup(
    String groupId, {
    required bool verified,
    bool hidden = false,
  }) => _db.rpc(
    'admin_verify_labour_group',
    params: {'p_group': groupId, 'p_verified': verified, 'p_hidden': hidden},
  );

  @override
  Future<List<LabourReport>> reports() async {
    final rows = await _db
        .from('labour_reports')
        .select('*, profiles!labour_reports_reporter_id_fkey(full_name)')
        .eq('status', 'open')
        .order('created_at', ascending: false);
    return [
      for (final r in rows)
        LabourReport(
          id: r['id'] as String,
          reporterName:
              ((r['profiles'] as Map?)?['full_name'] as String?) ?? '',
          reason: r['reason'] as String,
          bookingId: r['booking_id'] as String?,
          targetId: r['target_id'] as String?,
          createdAt: DateTime.parse(r['created_at'] as String),
        ),
    ];
  }

  @override
  Future<void> closeReport(String id) =>
      _db.from('labour_reports').update({'status': 'closed'}).eq('id', id);
}
