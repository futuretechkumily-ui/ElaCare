import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../auction/auction_screen.dart';
import '../market/buyer_lots_screen.dart';
import '../market/my_lots_screen.dart';
import '../market/my_quotes_screen.dart';
import '../inputs/store_portal_screen.dart';
import '../admin/admin_home.dart';
import '../advisor/advisor_home.dart';
import '../common/brand.dart';
import '../planter/planter_home.dart';
import '../workforce/worker_home.dart';
import '../dryer/dryer_home.dart';
import '../notify/notifications_screen.dart';
import '../../offline/offline.dart';
import '../account/account_screen.dart';
import '../plan/plan_screen.dart';
import '../../billing/billing.dart';
import '../family/family_screen.dart';
import '../account/extras_screens.dart';
import '../../market/models.dart' show lotKindB2b;
import '../officer/officer_home.dart';
import '../posts/posts_screens.dart';
import 'walkthrough_screen.dart';
import '../notify/notification_routes.dart';

/// One feature tile on a role's home screen.
class HomeFeature {
  const HomeFeature(this.icon, this.titles, {this.route});
  final IconData icon;

  /// Screen to open, or null while the feature is not built yet.
  final String? route;

  /// Title per language code; falls back to English.
  final Map<String, String> titles;
}

/// Home screen shell shared by the four roles. Features are placeholders
/// that later steps replace with real screens.
class RoleHome extends StatelessWidget {
  const RoleHome({super.key});

  static const Map<UserRole, List<HomeFeature>> features = {
    UserRole.planter: [], // planter has its own home: PlanterHome
    UserRole.buyer: [
      HomeFeature(Icons.inventory_2_outlined, {
        'en': 'Lots near you',
        'ml': 'അടുത്തുള്ള ലോട്ടുകൾ',
        'ta': 'அருகிலுள்ள லாட்டுகள்',
        'hi': 'आस-पास के लॉट',
      }, route: 'buyerLots'),
      HomeFeature(Icons.history, {
        'en': 'My quotes & history',
        'ml': 'എന്റെ ക്വോട്ടുകൾ, ഹിസ്റ്ററി',
        'ta': 'என் மேற்கோள்கள், வரலாறு',
        'hi': 'मेरे भाव और इतिहास',
      }, route: 'myQuotes'),
      HomeFeature(Icons.show_chart, {
        'en': 'Auction prices',
        'ml': 'ലേല വില',
        'ta': 'ஏல விலை',
        'hi': 'नीलामी भाव',
      }, route: 'auction'),
      HomeFeature(Icons.local_shipping_outlined, {
        'en': 'B2B lots (other-state buyers)',
        'ml': 'B2B ലോട്ടുകൾ (മറ്റു സംസ്ഥാന ബയർമാർക്ക്)',
        'ta': 'B2B லாட்டுகள் (வெளி மாநில வாங்குபவர்கள்)',
        'hi': 'B2B लॉट (दूसरे राज्य के खरीदार)',
      }, route: 'myB2bLots'),
      HomeFeature(Icons.campaign_outlined, {
        'en': 'News & official notices',
        'ml': 'അറിവുകളും ഔദ്യോഗിക അറിയിപ്പുകളും',
        'ta': 'செய்திகள், அதிகாரப்பூர்வ அறிவிப்புகள்',
        'hi': 'जानकारी और सरकारी सूचनाएं',
      }, route: 'posts'),
    ],
    UserRole.b2b: [
      HomeFeature(Icons.inventory_2_outlined, {
        'en': 'B2B lots from Kerala dealers',
        'ml': 'കേരള ഡീലർമാരുടെ B2B ലോട്ടുകൾ',
        'ta': 'கேரள வியாபாரிகளின் B2B லாட்டுகள்',
        'hi': 'केरल डीलरों के B2B लॉट',
      }, route: 'b2bLots'),
      HomeFeature(Icons.history, {
        'en': 'My quotes & history',
        'ml': 'എന്റെ ക്വോട്ടുകൾ, ഹിസ്റ്ററി',
        'ta': 'என் மேற்கோள்கள், வரலாறு',
        'hi': 'मेरे भाव और इतिहास',
      }, route: 'myQuotes'),
      HomeFeature(Icons.show_chart, {
        'en': 'Auction prices',
        'ml': 'ലേല വില',
        'ta': 'ஏல விலை',
        'hi': 'नीलामी भाव',
      }, route: 'auction'),
      HomeFeature(Icons.campaign_outlined, {
        'en': 'News & official notices',
        'ml': 'അറിവുകളും ഔദ്യോഗിക അറിയിപ്പുകളും',
        'ta': 'செய்திகள், அதிகாரப்பூர்வ அறிவிப்புகள்',
        'hi': 'जानकारी और सरकारी सूचनाएं',
      }, route: 'posts'),
    ],
    UserRole.storeOwner: [], // store owner has its own home: StorePortalScreen
    UserRole.worker: [], // worker has its own home: WorkerHome
    UserRole.dryer: [], // DryerHome
    UserRole.advisor: [], // AdvisorHome
    UserRole.admin: [], // AdminHome
    UserRole.officer: [], // OfficerHome
  };

  static Widget? _screen(String? route) => switch (route) {
    'myLots' => const MyLotsScreen(),
    'buyerLots' => const BuyerLotsScreen(),
    'myQuotes' => const MyQuotesScreen(),
    'auction' => const AuctionScreen(),
    'myB2bLots' => const MyLotsScreen(kind: lotKindB2b),
    'b2bLots' => const BuyerLotsScreen(kind: lotKindB2b),
    'posts' => const PostsScreen(),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.access == Access.expired) {
      return const ActingFrame(child: PlanLockedHome());
    }
    final role = app.profile!.role;
    if (!app.acting && app.needsWalkthrough(role)) {
      return WalkthroughScreen(role: role);
    }
    return PushOpener(
      child: ActingFrame(child: TrialFrame(child: _home(context, app))),
    );
  }

  Widget _home(BuildContext context, AppState app) {
    final p = app.profile!;
    if (p.role == UserRole.planter) return const PlanterHome();
    if (app.planterView) {
      return const PlanterViewFrame(child: PlanterHome());
    }
    if (p.role == UserRole.storeOwner) return const StorePortalScreen();
    if (p.role == UserRole.worker) return const WorkerHome();
    if (p.role == UserRole.dryer) return const DryerHome();
    if (p.role == UserRole.advisor) return const AdvisorHome();
    if (p.role == UserRole.admin) return const AdminHome();
    if (p.role == UserRole.officer) return const OfficerHome();
    final color = p.role.color;
    final items = features[p.role]!;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        title: Text(p.name),
        actions: [
          const PlanterViewButton(),
          const NotificationBell(),
          const AccountButton(),
          IconButton(
            key: const Key('logout'),
            tooltip: app.t('logout'),
            icon: const Icon(Icons.logout),
            onPressed: app.signOut,
          ),
        ],
      ),
      bottomNavigationBar: OfflineBanner(status: app.offline, lang: app.lang),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            app.t(p.role.labelKey),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const GstBanner(),
          for (final f in items)
            Card(
              child: ListTile(
                key: Key('feature-${f.route ?? f.titles['en']}'),
                leading: Icon(f.icon, color: color),
                title: Text(f.titles[app.lang.code] ?? f.titles['en']!),
                subtitle: f.route == null ? Text(app.t('comingSoon')) : null,
                trailing: f.route == null
                    ? null
                    : const Icon(Icons.chevron_right),
                onTap: f.route == null
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => _screen(f.route)!),
                      ),
              ),
            ),
          const PoweredBy(),
        ],
      ),
    );
  }
}
