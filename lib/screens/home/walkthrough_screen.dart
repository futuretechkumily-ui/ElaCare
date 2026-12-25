import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/voice_widgets.dart';
import '../common/app_theme.dart';

/// Icons of the three tour pages of each role.
const Map<UserRole, List<IconData>> walkIcons = {
  UserRole.planter: [Icons.show_chart, Icons.healing, Icons.sell_outlined],
  UserRole.storeOwner: [
    Icons.storefront,
    Icons.shopping_bag_outlined,
    Icons.badge_outlined,
  ],
  UserRole.buyer: [
    Icons.inventory_2_outlined,
    Icons.request_quote_outlined,
    Icons.verified_outlined,
  ],
  UserRole.worker: [
    Icons.work_outline,
    Icons.payments_outlined,
    Icons.badge_outlined,
  ],
  UserRole.dryer: [
    Icons.scale_outlined,
    Icons.location_on_outlined,
    Icons.summarize_outlined,
  ],
  UserRole.b2b: [
    Icons.local_shipping_outlined,
    Icons.request_quote_outlined,
    Icons.verified_outlined,
  ],
  UserRole.advisor: [
    Icons.question_answer_outlined,
    Icons.menu_book_outlined,
    Icons.bolt_outlined,
  ],
  UserRole.admin: [
    Icons.fact_check_outlined,
    Icons.support_agent,
    Icons.bar_chart,
  ],
  UserRole.officer: [
    Icons.account_balance_outlined,
    Icons.campaign_outlined,
    Icons.question_answer_outlined,
  ],
};

/// String key of a tour page part: `walk.<role>.<page>.<t|b>`.
String walkKey(UserRole role, int page, String part) =>
    'walk.${role.name}.$page.$part';

/// First-run tour of a role: three pages, skip, next, read aloud.
class WalkthroughScreen extends StatefulWidget {
  const WalkthroughScreen({super.key, required this.role});
  final UserRole role;

  @override
  State<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends State<WalkthroughScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _done() => AppScope.of(context).finishWalkthrough(widget.role);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = widget.role;
    final icons = walkIcons[role]!;
    final color = role.color;
    final last = _page == icons.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const Key('walk-skip'),
                onPressed: _done,
                child: Text(app.t('walk.skip')),
              ),
            ),
            Expanded(
              child: PageView(
                key: const Key('walk-pages'),
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (var i = 0; i < icons.length; i++)
                    _WalkPage(
                      key: Key('walk-page-${i + 1}'),
                      icon: icons[i],
                      color: color,
                      title: app.t(walkKey(role, i + 1, 't')),
                      body: app.t(walkKey(role, i + 1, 'b')),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < icons.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? color : Colors.black26,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('walk-next'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: color,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: last
                      ? _done
                      : () => _pages.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                  child: Text(app.t(last ? 'walk.start' : 'walk.next')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalkPage extends StatelessWidget {
  const _WalkPage({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: Column(
        children: [
          const SizedBox(height: 24),
          CircleAvatar(
            radius: 56,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, size: 56, color: context.ink(color)),
          ),
          const SizedBox(height: 28),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Text(body, textAlign: TextAlign.center, style: theme.titleMedium),
          const SizedBox(height: 12),
          SpeakButton(text: () => '$title.\n$body', color: color),
        ],
      ),
    );
  }
}
