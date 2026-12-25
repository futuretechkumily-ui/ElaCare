import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'contact/contact.dart';
import 'help/help.dart';
import 'media/media.dart';
import 'dryer/repository.dart';
import 'doctor/guide_overrides.dart';
import 'admin/admin.dart';
import 'billing/billing.dart';
import 'billing/play_store.dart';
import 'advisory/farm.dart';
import 'auction/auction.dart';
import 'diary/diary.dart';
import 'doctor/advisory_cases.dart';
import 'doctor/photo_diagnosis.dart';
import 'groups/group_orders.dart';
import 'inputs/inputs_repository.dart';
import 'market/market_repository.dart';
import 'notify/notifications.dart';
import 'notify/push.dart';
import 'diagnostics/crash_report.dart';
import 'voice/voice_input.dart';
import 'family/family.dart';
import 'account/extras.dart';
import 'support/support.dart';
import 'posts/posts.dart';
import 'todo/todo.dart';
import 'auction/price_tools.dart';
import 'trust/trust.dart';
import 'staff/staff.dart';
import 'offline/offline.dart';
import 'advisory/weather.dart';
import 'services/auth_service.dart';
import 'soil/soil.dart';
import 'workforce/workforce.dart';
import 'admin/test_mode.dart';
import 'history/ai_compare.dart';
import 'staff/pay.dart';
import 'history/crop_history.dart';
import 'history/history_offline.dart';
import 'history/history_share.dart';
import 'history/my_advisor.dart';
import 'worksheet/worksheet.dart';
import 'labour/labour.dart';
import 'state/app_state.dart';
import 'state/session.dart';
import 'security/app_lock.dart';

/// Run with real backend:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
/// Without them the app runs in demo mode (OTP 123456, nothing saved).
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CrashReport.init();
  final AuthService auth;
  final MarketRepository market;
  final FarmRepository farms;
  final InputsRepository inputs;
  final AdvisoryRepository advisory;
  final WorkforceRepository workforce;
  final AuctionRepository auction;
  final DiagnosisService diagnosis;
  final NotificationRepository notifications;
  final DiaryRepository diary;
  final SoilRepository soil;
  final WorksheetRepository worksheet;
  HistoryRepository? history;
  AiCompareService? aiCompare;
  TestModeRepository? testMode;
  PayRepository? pay;
  HistoryShareRepository? historyShare;
  MyAdvisorRepository? myAdvisor;
  GroupOrderRepository? groups;
  AdminRepository? admin;
  ContactRepository? contacts;
  HelpRepository? help;
  MediaRepository? media;
  DryerRepository? dryer;
  GuideRepository? guide;
  FamilyRepository? family;
  ExtrasRepository? extras;
  SupportRepository? support;
  PostsRepository? posts;
  TodoRepository? todo;
  PriceToolsRepository? priceTools;
  TrustRepository? trust;
  StaffRepository? staff;
  PushService? push;
  BillingRepository? billing;
  LabourRepository? labour;
  final store = PrefsStore();
  final offline = OfflineStatus();
  final isDemo = _supabaseUrl.isEmpty || _supabaseKey.isEmpty;
  if (isDemo) {
    auth = DemoAuthService();
    market = DemoMarketRepository();
    farms = DemoFarmRepository();
    inputs = DemoInputsRepository();
    advisory = DemoAdvisoryRepository();
    workforce = DemoWorkforceRepository();
    auction = DemoAuctionRepository();
    diagnosis = DemoDiagnosisService();
    notifications = DemoNotificationRepository();
    diary = DemoDiaryRepository();
    soil = DemoSoilRepository();
    worksheet = DemoWorksheetRepository();
  } else {
    await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
    auth = SupabaseAuthService(Supabase.instance.client);
    market = SupabaseMarketRepository(Supabase.instance.client);
    farms = SupabaseFarmRepository(Supabase.instance.client);
    final supaInputs = SupabaseInputsRepository(Supabase.instance.client);
    inputs = supaInputs;
    groups = SupabaseGroupOrderRepository(Supabase.instance.client, supaInputs);
    advisory = SupabaseAdvisoryRepository(Supabase.instance.client);
    workforce = CachedWorkforceRepository(
      SupabaseWorkforceRepository(Supabase.instance.client),
      store,
      offline,
    );
    auction = CachedAuctionRepository(
      SupabaseAuctionRepository(Supabase.instance.client),
      store,
      offline,
    );
    diagnosis = SupabaseDiagnosisService(Supabase.instance.client);
    notifications = SupabaseNotificationRepository(Supabase.instance.client);
    diary = SupabaseDiaryRepository(Supabase.instance.client);
    soil = SupabaseSoilRepository(Supabase.instance.client);
    worksheet = SupabaseWorksheetRepository(Supabase.instance.client);
    historyShare = SupabaseHistoryShareRepository(Supabase.instance.client);
    myAdvisor = SupabaseMyAdvisorRepository(Supabase.instance.client);
    aiCompare = SupabaseAiCompareService(Supabase.instance.client);
    testMode = SupabaseTestModeRepository(Supabase.instance.client);
    pay = SupabasePayRepository(Supabase.instance.client);
    history = OfflineHistoryRepository(
      SupabaseHistoryRepository(Supabase.instance.client),
      store,
      DiskPhotoFiles(),
    );
    admin = SupabaseAdminRepository(Supabase.instance.client);
    contacts = SupabaseContactRepository(Supabase.instance.client);
    help = SupabaseHelpRepository(Supabase.instance.client);
    media = SupabaseMediaRepository(Supabase.instance.client);
    dryer = SupabaseDryerRepository(Supabase.instance.client);
    billing = SupabaseBillingRepository(Supabase.instance.client);
    labour = SupabaseLabourRepository(Supabase.instance.client);
    family = SupabaseFamilyRepository(Supabase.instance.client);
    extras = SupabaseExtrasRepository(Supabase.instance.client);
    support = SupabaseSupportRepository(Supabase.instance.client);
    posts = SupabasePostsRepository(Supabase.instance.client);
    todo = SupabaseTodoRepository(Supabase.instance.client);
    priceTools = SupabasePriceToolsRepository(Supabase.instance.client);
    trust = SupabaseTrustRepository(Supabase.instance.client);
    staff = SupabaseStaffRepository(Supabase.instance.client);
    guide = CachedGuideRepository(
      SupabaseGuideRepository(Supabase.instance.client),
      store,
    );
    if (FirebaseSettings.present) {
      push = FirebasePushService(
        SupabasePushTokenStore(Supabase.instance.client),
      );
    }
    // Advisor corrections to the guide; the saved copy is used offline.
    try {
      await guide.load().timeout(const Duration(seconds: 6));
    } catch (_) {}
  }
  final lock = AppLock(store: store, device: LocalDeviceAuth());
  await lock.load();
  final state = AppState(
    lock: lock,
    auth: auth,
    market: market,
    farms: farms,
    inputs: inputs,
    advisory: advisory,
    workforce: workforce,
    auction: auction,
    diagnosis: diagnosis,
    notifications: notifications,
    offline: offline,
    diary: diary,
    soil: soil,
    worksheet: worksheet,
    history: history,
    aiCompare: aiCompare,
    testMode: testMode,
    pay: pay,
    historyShare: historyShare,
    myAdvisor: myAdvisor,
    groups: groups,
    admin: admin,
    contacts: contacts,
    help: help,
    media: media,
    dryer: dryer,
    guide: guide,
    push: push,
    billing: billing,
    labour: labour,
    play: playBilling ? GooglePlayStore() : null,
    voice: PhoneVoiceInput(),
    family: family,
    extras: extras,
    support: support,
    posts: posts,
    todo: todo,
    priceTools: priceTools,
    trust: trust,
    staff: staff,
    prefs: store,
    weather: CachedWeatherSource(OpenMeteoSource(), store, offline),
    isDemo: isDemo,
  );
  await state.loadPrefs();
  await restoreSession(state, store);
  runApp(HighRangeApp(state: state));
}
