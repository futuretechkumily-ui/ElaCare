import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../market/buyer_lots_screen.dart';
import '../market/my_lots_screen.dart';
import '../market/my_quotes_screen.dart';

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
    UserRole.planter: [
      HomeFeature(Icons.wb_cloudy_outlined, {'ml': 'കാലാവസ്ഥ & സ്പ്രേ അലർട്ട്', 'en': 'Weather & spray alerts'}),
      HomeFeature(Icons.document_scanner_outlined, {'ml': 'ക്രോപ്പ് ഡോക്ടർ', 'en': 'Crop doctor'}),
      HomeFeature(Icons.storefront_outlined, {'ml': 'വളം / മരുന്ന് വില', 'en': 'Input prices'}),
      HomeFeature(Icons.sell_outlined, {'ml': 'ഏലം വിൽക്കുക', 'ta': 'ஏலக்காய் விற்க', 'hi': 'इलायची बेचें', 'en': 'Sell cardamom'}, route: 'myLots'),
      HomeFeature(Icons.translate, {'ml': 'തൊഴിലാളി നിർദേശം', 'en': 'Worker translator'}),
    ],
    UserRole.buyer: [
      HomeFeature(Icons.inventory_2_outlined, {'en': 'Lots near you', 'ml': 'അടുത്തുള്ള ലോട്ടുകൾ', 'ta': 'அருகிலுள்ள லாட்டுகள்', 'hi': 'आस-पास के लॉट'}, route: 'buyerLots'),
      HomeFeature(Icons.request_quote_outlined, {'en': 'My quotes', 'ml': 'എന്റെ ക്വോട്ടുകൾ', 'ta': 'என் மேற்கோள்கள்', 'hi': 'मेरे भाव'}, route: 'myQuotes'),
      HomeFeature(Icons.show_chart, {'en': 'Auction prices', 'ml': 'ലേല വില'}),
    ],
    UserRole.storeOwner: [
      HomeFeature(Icons.event_available_outlined, {'en': 'Bookings', 'ml': 'ബുക്കിംഗുകൾ'}),
      HomeFeature(Icons.science_outlined, {'en': 'Products by chemical', 'ml': 'ഉൽപ്പന്നങ്ങൾ'}),
      HomeFeature(Icons.receipt_long_outlined, {'en': 'Closed sales', 'ml': 'വിൽപ്പന'}),
    ],
    UserRole.worker: [
      HomeFeature(Icons.checklist, {'hi': 'आज के काम', 'en': "Today's tasks", 'ml': 'ഇന്നത്തെ ജോലികൾ'}),
      HomeFeature(Icons.mic_none, {'hi': 'बोलकर जवाब दें', 'en': 'Reply by voice', 'ml': 'ശബ്ദ മറുപടി'}),
      HomeFeature(Icons.how_to_reg_outlined, {'hi': 'हाज़िरी', 'en': 'Attendance', 'ml': 'ഹാജർ'}),
    ],
  };

  static Widget? _screen(String? route) => switch (route) {
        'myLots' => const MyLotsScreen(),
        'buyerLots' => const BuyerLotsScreen(),
        'myQuotes' => const MyQuotesScreen(),
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile!;
    final color = p.role.color;
    final items = features[p.role]!;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        title: Text(p.name),
        actions: [
          IconButton(
            key: const Key('logout'),
            tooltip: app.t('logout'),
            icon: const Icon(Icons.logout),
            onPressed: app.signOut,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(app.t(p.role.labelKey), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          for (final f in items)
            Card(
              child: ListTile(
                key: Key('feature-${f.route ?? f.titles['en']}'),
                leading: Icon(f.icon, color: color),
                title: Text(f.titles[app.lang.code] ?? f.titles['en']!),
                subtitle: f.route == null ? Text(app.t('comingSoon')) : null,
                trailing: f.route == null ? null : const Icon(Icons.chevron_right),
                onTap: f.route == null
                    ? null
                    : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _screen(f.route)!)),
              ),
            ),
        ],
      ),
    );
  }
}
