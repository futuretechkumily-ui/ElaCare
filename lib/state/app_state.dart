import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../admin/admin.dart';
import '../billing/billing.dart';
import '../billing/play_store.dart';
import '../advisory/farm.dart';
import '../auction/auction.dart';
import '../security/app_lock.dart';
import '../advisory/weather.dart';
import '../diary/diary.dart';
import '../doctor/advisory_cases.dart';
import '../doctor/photo_diagnosis.dart';
import '../groups/group_orders.dart';
import '../inputs/inputs_repository.dart';
import '../l10n/strings.dart';
import '../market/market_repository.dart';
import '../notify/notifications.dart';
import '../offline/offline.dart';
import '../services/auth_service.dart';
import '../soil/soil.dart';
import '../workforce/speaker.dart';
import '../workforce/workforce.dart';
import '../admin/test_mode.dart';
import '../history/ai_compare.dart';
import '../staff/pay.dart';
import '../history/crop_history.dart';
import '../history/history_share.dart';
import '../history/my_advisor.dart';
import '../worksheet/worksheet.dart';
import '../contact/contact.dart';
import '../doctor/guide_overrides.dart';
import '../notify/push.dart';
import '../labour/labour.dart';
import '../help/help.dart';
import '../media/media.dart';
import '../dryer/repository.dart';
import '../diagnostics/crash_report.dart';
import '../voice/voice_input.dart';
import '../family/family.dart';
import '../account/extras.dart';
import 'user_role.dart';
import '../support/support.dart';
import '../posts/posts.dart';
import '../todo/todo.dart';
import '../auction/price_tools.dart';
import '../trust/trust.dart';
import '../staff/staff.dart';

/// App-wide state: chosen language and the signed-in profile.
class AppState extends ChangeNotifier {
  AppState({
    required this.auth,
    required this.market,
    required this.isDemo,
    FarmRepository? farms,
    WeatherSource? weather,
    InputsRepository? inputs,
    AdvisoryRepository? advisory,
    WorkforceRepository? workforce,
    Speaker? speaker,
    AuctionRepository? auction,
    DiagnosisService? diagnosis,
    NotificationRepository? notifications,
    OfflineStatus? offline,
    DiaryRepository? diary,
    SoilRepository? soil,
    GroupOrderRepository? groups,
    WorksheetRepository? worksheet,
    HistoryRepository? history,
    AiCompareService? aiCompare,
    TestModeRepository? testMode,
    PayRepository? pay,
    this._historyShare,
    this._myAdvisor,
    AdminRepository? admin,
    ContactRepository? contacts,
    GuideRepository? guide,
    PushService? push,
    BillingRepository? billing,
    LabourRepository? labour,
    HelpRepository? help,
    MediaRepository? media,
    DryerRepository? dryer,
    AppLock? lock,
    VoiceInput? voice,
    FamilyRepository? family,
    ExtrasRepository? extras,
    SupportRepository? support,
    PostsRepository? posts,
    TodoRepository? todo,
    PriceToolsRepository? priceTools,
    TrustRepository? trust,
    StaffRepository? staff,
    this.prefs,
    bool simpleHome = false,
    this.play,
    DateTime Function()? clock,
  }) : farms = farms ?? DemoFarmRepository(),
       workforce = workforce ?? DemoWorkforceRepository(),
       speaker = speaker ?? TtsSpeaker(),
       auction = auction ?? DemoAuctionRepository(),
       diagnosis = diagnosis ?? DemoDiagnosisService(),
       notifications = notifications ?? DemoNotificationRepository(),
       offline = offline ?? OfflineStatus(),
       diary = diary ?? DemoDiaryRepository(),
       soil = soil ?? DemoSoilRepository(),
       worksheet = worksheet ?? DemoWorksheetRepository(),
       history = history ?? DemoHistoryRepository(),
       aiCompare = aiCompare ?? DemoAiCompareService(),
       testAccounts = testMode ?? DemoTestModeRepository(),
       pay = pay ?? DemoPayRepository(),
       contacts = contacts ?? DemoContactRepository(),
       guide = guide ?? DemoGuideRepository(),
       push = push ?? NoPushService(),
       lock = lock ?? AppLock(),
       voice = voice ?? FakeVoiceInput(),
       family = family ?? DemoFamilyRepository(),
       extras = extras ?? DemoExtrasRepository(),
       support = support ?? DemoSupportRepository(),
       posts = posts ?? DemoPostsRepository(),
       todo = todo ?? DemoTodoRepository(),
       priceTools = priceTools ?? DemoPriceToolsRepository(),
       trust = trust ?? DemoTrustRepository(),
       staff = staff ?? DemoStaffRepository(clock: clock),
       // ignore: prefer_initializing_formals
       _simpleHome = simpleHome,
       help = help ?? DemoHelpRepository(),
       media = media ?? DemoMediaRepository(),
       _dryerArg = dryer,
       billing = billing ?? DemoBillingRepository(),
       clock = clock ?? DateTime.now,
       _groupsArg = groups,
       _labourArg = labour,
       _adminArg = admin,
       advisory = advisory ?? DemoAdvisoryRepository(),
       inputs = inputs ?? DemoInputsRepository(),
       weather = weather ?? OpenMeteoSource() {
    _playSub = play?.purchases.listen(_onPlayPurchase);
  }

  final AuthService auth;
  final MarketRepository market;
  final FarmRepository farms;
  final WeatherSource weather;
  final InputsRepository inputs;
  final AdvisoryRepository advisory;
  final WorkforceRepository workforce;
  final Speaker speaker;
  final AuctionRepository auction;
  final DiagnosisService diagnosis;
  final NotificationRepository notifications;
  final OfflineStatus offline;
  final DiaryRepository diary;
  final SoilRepository soil;
  final WorksheetRepository worksheet;
  final HistoryRepository history;

  /// AI says what changed between two photo sets of a history.
  final AiCompareService aiCompare;

  /// Admin test mode: test accounts of each role (migration 0052).
  final TestModeRepository testAccounts;

  /// Store staff salary, advances and pay slips (migration 0053).
  final PayRepository pay;

  /// Sharing a history with an advisor.
  late final HistoryShareRepository historyShare =
      _historyShare ?? DemoHistoryShareRepository(history, farms);
  final HistoryShareRepository? _historyShare;

  /// The planter's permanent advisor, and the advisor's planters.
  late final MyAdvisorRepository myAdvisor =
      _myAdvisor ?? DemoMyAdvisorRepository(historyShare, history, farms, todo);
  final MyAdvisorRepository? _myAdvisor;
  final ContactRepository contacts;
  final GuideRepository guide;
  final PushService push;

  /// The app's navigator and snack bar host, so a tapped push can open
  /// its screen from outside the widget tree.
  final navigatorKey = GlobalKey<NavigatorState>();
  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  /// Last push the user tapped in the phone's notification shade; the
  /// home screen opens it and sets this back to null.
  final pushOpened = ValueNotifier<PushTap?>(null);

  /// Last push that arrived while the app was open (shown as a snack bar).
  final pushArrived = ValueNotifier<PushTap?>(null);

  /// Optional PIN / fingerprint lock.
  final AppLock lock;

  /// Speech to text for the mic buttons.
  final VoiceInput voice;

  /// Family helpers (a son or supervisor manages the account).
  final FamilyRepository family;

  /// Notification settings, GST, refer-a-friend, dealers near me.
  final ExtrasRepository extras;

  /// Chat with the ElaCare support team (admins).
  final SupportRepository support;

  /// Knowledge posts and official notices (Batch 8).
  final PostsRepository posts;

  /// The planter's work plan / to-do calendar.
  final TodoRepository todo;

  /// Price alerts and the auction schedule.
  final PriceToolsRepository priceTools;

  /// Ratings, complaints and B2B tax invoices.
  final TrustRepository trust;
  final StaffRepository staff;

  bool _planterView = false;

  /// Dealers, dryers and store owners may also use the planter screens
  /// for free (Jinu, 2026-12-20). Planters cannot switch the other way.
  bool get canUsePlanterView => switch (_profile?.role) {
    UserRole.buyer || UserRole.dryer || UserRole.storeOwner => true,
    _ => false,
  };

  /// True while a dealer / dryer / store owner looks at the planter screens.
  bool get planterView => _planterView && canUsePlanterView;

  void setPlanterView(bool on) {
    _planterView = on;
    notifyListeners();
    unawaited(prefs?.write('planter_view', on ? '1' : '0') ?? Future.value());
  }

  int? _radiusKm;

  /// Planter's distance limit for dryers, stores and dealers (null = any).
  int? get radiusKm => _radiusKm;

  void setRadiusKm(int? km) {
    _radiusKm = km;
    notifyListeners();
    unawaited(prefs?.write('radius_km', '${km ?? 0}') ?? Future.value());
  }

  /// The helper's own profile while they manage someone else's account.
  Profile? _ownProfile;

  /// True while a helper manages someone else's account.
  bool get acting => _ownProfile != null;

  /// The helper's own profile while acting, else null.
  Profile? get ownProfile => _ownProfile;

  /// True while the admin has a test account open (admin test mode).
  bool get testMode => _testMode;
  bool _testMode = false;

  /// Opens [ownerId]'s account on this phone as their helper.
  Future<void> actFor(String ownerId) => _actFor(ownerId, test: false);

  /// The admin opens a test account (admin test mode).
  Future<void> openTestAccount(TestAccount a) async {
    await testAccounts.logOpen(a.id);
    final f = family;
    if (f is DemoFamilyRepository) {
      f.rememberOwner(
        Profile(id: a.id, name: a.name, phone: '', role: a.role, lang: 'ml'),
      );
    }
    await _actFor(a.id, test: true);
  }

  Future<void> _actFor(String ownerId, {required bool test}) async {
    final me = _ownProfile ?? _profile;
    final owner = await family.startActing(ownerId);
    _ownProfile = me;
    _testMode = test;
    setProfile(owner);
  }

  /// Back to the helper's own account.
  Future<void> stopActing() async {
    final me = _ownProfile;
    if (me == null) return;
    await family.stopActing();
    _ownProfile = null;
    _testMode = false;
    setProfile(me);
  }

  /// Saved settings of this phone (simple home etc.). Null in tests.
  final KeyValueStore? prefs;

  bool _simpleHome;

  /// Big-button planter home with the rest under "More".
  bool get simpleHome => _simpleHome;

  void setSimpleHome(bool on) {
    _simpleHome = on;
    notifyListeners();
    unawaited(prefs?.write('simple_home', on ? '1' : '0') ?? Future.value());
  }

  ThemeMode _themeMode = ThemeMode.light;

  /// Light (default), dark, or as the phone is set.
  ThemeMode get themeMode => _themeMode;

  void setThemeMode(ThemeMode m) {
    _themeMode = m;
    notifyListeners();
    unawaited(prefs?.write('theme', m.name) ?? Future.value());
  }

  /// Reads saved settings; the simple home is on unless turned off.
  Future<void> loadPrefs() async {
    try {
      final v = await prefs?.read('simple_home');
      _simpleHome = v != '0';
      _planterView = await prefs?.read('planter_view') == '1';
      final theme = await prefs?.read('theme');
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == theme,
        orElse: () => ThemeMode.light,
      );
      final km = int.tryParse(await prefs?.read('radius_km') ?? '');
      _radiusKm = km == null || km <= 0 ? null : km;
      final seen = await prefs?.read('walk_seen') ?? '';
      _walkSeen = seen.split(',').where((r) => r.isNotEmpty).toSet();
      _walkReady = prefs != null;
    } catch (_) {}
  }

  /// Roles whose first-run tour this phone has already shown.
  Set<String> _walkSeen = {};

  /// False in tests (no saved settings), so the tour never shows there.
  bool _walkReady = false;

  /// True when [role]'s first-run tour should open before the home screen.
  bool needsWalkthrough(UserRole role) =>
      _walkReady && !_walkSeen.contains(role.dbValue);

  /// Marks [role]'s tour as seen on this phone.
  void finishWalkthrough(UserRole role) {
    _walkSeen = {..._walkSeen, role.dbValue};
    notifyListeners();
    unawaited(prefs?.write('walk_seen', _walkSeen.join(',')) ?? Future.value());
  }

  /// Shows [role]'s tour again the next time the home screen builds.
  void replayWalkthrough(UserRole role) {
    _walkSeen = {..._walkSeen}..remove(role.dbValue);
    _walkReady = true;
    notifyListeners();
    unawaited(prefs?.write('walk_seen', _walkSeen.join(',')) ?? Future.value());
  }

  /// Tutorial video links for Help & Tutorials.
  final HelpRepository help;
  final MediaRepository media;
  final DryerRepository? _dryerArg;

  /// Cardamom drying units (dryer ERP + planter finder).
  late final DryerRepository dryer =
      _dryerArg ?? DemoDryerRepository(clock: clock);
  final BillingRepository billing;

  /// Google Play Billing; set only in Play Store builds (PLAY_BILLING).
  final PlayStore? play;
  StreamSubscription<PlayPurchase>? _playSub;

  /// Result of the last Play purchase, for the plan screen:
  /// 'plan.playPending', 'plan.playOk', 'plan.playFailed' or null.
  String? playNotice;

  /// Current time; tests replace it.
  final DateTime Function() clock;
  final GroupOrderRepository? _groupsArg;
  final LabourRepository? _labourArg;

  /// Labour marketplace (jobs, worker groups, bookings).
  late final LabourRepository labour =
      _labourArg ?? DemoLabourRepository(clock: clock);
  final AdminRepository? _adminArg;

  /// Admin control panel. The demo one shares the demo login's staff list
  /// and delivers announcements to the demo notifications.
  late final AdminRepository admin =
      _adminArg ??
      DemoAdminRepository(
        directory: switch (auth) {
          DemoAuthService(:final staff) => staff,
          _ => null,
        },
        openCases: () async => (await advisory.inbox(answered: false)).length,
        onAnnounce: switch (notifications) {
          DemoNotificationRepository n => n.broadcast,
          _ => null,
        },
      );
  late final GroupOrderRepository groups =
      _groupsArg ?? DemoGroupOrderRepository(inputs);
  final bool isDemo;

  AppLang? _lang;
  AppLang get lang => _lang ?? AppLang.ml;
  bool get hasChosenLanguage => _lang != null;

  Profile? _profile;
  Profile? get profile => _profile;

  Subscription? _subscription;

  /// The signed-in user's plan; null until loaded (or when offline).
  Subscription? get subscription => _subscription;

  /// What the user may open now. Unknown (not loaded yet, offline) counts
  /// as allowed, so a farmer in a field without signal is never locked out.
  Access get access => _subscription?.accessAt(clock()) ?? Access.free;

  Future<void> refreshSubscription() async {
    final p = _profile;
    if (p == null) return;
    try {
      var s = await billing.mine(p);
      // A Play subscription may have renewed since we last looked.
      if (play != null && s.accessAt(clock()) == Access.expired) {
        await billing.refreshPlay();
        s = await billing.mine(p);
      }
      if (_profile?.id != p.id) return;
      _subscription = s;
      notifyListeners();
    } catch (_) {}
  }

  String t(String key) => tr(key, lang);

  void setLanguage(AppLang l) {
    _lang = l;
    notifyListeners();
  }

  void setProfile(Profile? p) {
    final changed = p?.id != _profile?.id;
    if (changed && _profile != null) _planterView = false;
    _profile = p;
    if (changed) _subscription = null;
    if (changed) CrashReport.setUser(p?.id, p?.role.name);
    notifyListeners();
    if (p != null && changed) unawaited(refreshSubscription());
    // Register this phone for push once per login.
    if (p != null && changed) {
      unawaited(
        push.start(
          p,
          onMessage: notifyListeners,
          onForeground: (t) => pushArrived.value = t,
          onOpen: (t) => pushOpened.value = t,
        ),
      );
      // Delivers any Play purchase that was paid but not yet confirmed.
      if (play != null) unawaited(play!.restore().catchError((_) {}));
    }
  }

  Future<void> signOut() async {
    if (_ownProfile != null) {
      await family.stopActing();
      _ownProfile = null;
    }
    await push.stop();
    await auth.signOut();
    if (_planterView) setPlanterView(false);
    _profile = null;
    _subscription = null;
    notifyListeners();
  }

  /// Opens Google Play's payment sheet for the user's yearly plan.
  Future<void> buyOnPlay() async {
    final p = _profile;
    final id = p == null ? null : playProductId(p.role);
    if (play == null || p == null || id == null) return;
    playNotice = null;
    notifyListeners();
    await play!.buy(id, p.id);
  }

  Future<void> _onPlayPurchase(PlayPurchase u) async {
    final p = _profile;
    switch (u.status) {
      case PlayPurchaseStatus.pending:
        playNotice = 'plan.playPending';
      case PlayPurchaseStatus.canceled:
        playNotice = null;
      case PlayPurchaseStatus.error:
        playNotice = 'plan.playFailed';
        await play!.complete(u);
      case PlayPurchaseStatus.purchased:
        // Keep it unconfirmed until someone is signed in; Google sends it
        // again on the next restore.
        if (p == null) return;
        try {
          await billing.verifyPlay(p, u.productId, u.token);
          await play!.complete(u);
          playNotice = 'plan.playOk';
          await refreshSubscription();
        } catch (_) {
          playNotice = 'plan.playFailed';
        }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _playSub?.cancel();
    super.dispose();
  }

  /// Staff saved a guide correction: redraw every screen.
  void guideChanged() => notifyListeners();

  /// Deletes the account for good and returns to the login screen.
  Future<void> deleteAccount() async {
    await auth.deleteAccount();
    await push.stop();
    _profile = null;
    _subscription = null;
    notifyListeners();
  }
}

/// Makes [AppState] available to every screen.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Without listening; safe in initState.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
