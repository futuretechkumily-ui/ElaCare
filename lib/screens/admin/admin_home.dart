import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../help/help_screen.dart';
import '../dryer/dryer_planter.dart';
import '../media/media_admin_screen.dart';

import '../labour/labour_admin_screen.dart';
import '../../admin/admin.dart';
import '../../advisory/crop_calendar.dart';
import '../../auction/auction.dart';
import '../../l10n/strings.dart';
import '../../offline/offline.dart';
import '../../state/app_state.dart';
import 'test_mode_screen.dart';
import '../../state/user_role.dart';
import '../../util/format.dart';
import '../advisor/advisor_home.dart';
import '../common/brand.dart';
import '../notify/notifications_screen.dart';
import '../account/account_screen.dart';
import '../guide/guide_editor_screen.dart';
import '../plan/plan_screen.dart';
import '../support/support_screens.dart';
import '../auction/price_tools_screens.dart';
import '../posts/posts_screens.dart';
import '../trust/admin_reports_screen.dart';
import '../common/app_theme.dart';

final _admin = UserRole.admin.color;

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

AppBar _bar(BuildContext context, String title) => AppBar(
  backgroundColor: _admin,
  foregroundColor: Colors.white,
  title: Text(title),
);

/// New users, plans, trade and open jobs at a glance.
class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.stats});
  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      key: const Key('admin-activity'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              app.t('admin.activity'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in adminExtraStats)
                  if (stats.extra[k] != null)
                    SizedBox(
                      width: 104,
                      child: Column(
                        key: Key('act-$k'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k == 'deal_value_30d'
                                ? formatInr(stats.extra[k]!)
                                : k == 'deal_kg_30d'
                                ? '${stats.extra[k]!.round()} kg'
                                : '${stats.extra[k]!.round()}',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: context.ink(_admin),
                            ),
                          ),
                          Text(
                            app.t('admin.x.$k'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Admin control panel: numbers on top, then one tile per job.
class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  Future<AdminStats>? _stats;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stats ??= AppScope.of(context).admin.stats();
  }

  Future<void> _go(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (!mounted) return;
    final next = AppScope.of(context).admin.stats();
    setState(() {
      _stats = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile!;
    Widget tile(
      String key,
      IconData icon,
      String title,
      String sub,
      Widget screen, {
      int badge = 0,
    }) => Card(
      child: ListTile(
        key: Key('admin-$key'),
        leading: CircleAvatar(
          backgroundColor: _admin.withValues(alpha: 0.1),
          child: Icon(icon, color: context.ink(_admin)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sub),
        trailing: badge > 0
            ? Badge(
                label: Text('$badge'),
                child: const Icon(Icons.chevron_right),
              )
            : const Icon(Icons.chevron_right),
        onTap: () => _go(screen),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _admin,
        foregroundColor: Colors.white,
        titleSpacing: 8,
        title: Row(
          children: [
            const ElaLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(app.t('admin.title')),
                  Text(
                    p.name,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          const NotificationBell(),
          const AccountButton(),
          const LogoutButton(),
        ],
      ),
      bottomNavigationBar: OfflineBanner(status: app.offline, lang: app.lang),
      body: FutureBuilder<AdminStats>(
        future: _stats,
        builder: (context, snap) {
          final s = snap.data;
          Widget stat(String key, int? n, IconData icon) => Expanded(
            child: Card(
              key: Key('stat-$key'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 6,
                ),
                child: Column(
                  children: [
                    Icon(icon, color: context.ink(_admin), size: 20),
                    Text(
                      n == null ? '–' : '$n',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      app.t('admin.stat.$key'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Row(
                children: [
                  stat('users', s?.users, Icons.people_outline),
                  stat('cases', s?.openCases, Icons.forum_outlined),
                  stat('stores', s?.pendingStores, Icons.storefront_outlined),
                  stat('blocked', s?.blocked, Icons.block),
                ],
              ),
              if (s != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final r in UserRole.values)
                        if ((s.byRole[r] ?? 0) > 0)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              r.icon,
                              size: 16,
                              color: context.ink(r.color),
                            ),
                            label: Text('${app.t(r.labelKey)} ${s.byRole[r]}'),
                          ),
                    ],
                  ),
                ),
              if (s != null && s.extra.isNotEmpty) _ActivityCard(stats: s),
              tile(
                'users',
                Icons.manage_accounts_outlined,
                app.t('admin.users'),
                app.t('admin.usersSub'),
                const UsersScreen(),
              ),
              const SupportWatcher(),
              tile(
                'support',
                Icons.chat_outlined,
                app.t('sup.inbox'),
                app.t('sup.inboxSub'),
                const AdminSupportScreen(),
              ),
              tile(
                'gst',
                Icons.verified_outlined,
                app.t('gst.adminTitle'),
                app.t('gst.adminSub'),
                const AdminGstScreen(),
                badge: (s?.extra['gst_pending'] ?? 0).toInt(),
              ),
              tile(
                'reports',
                Icons.report_outlined,
                app.t('report.adminTitle'),
                app.t('report.adminSub'),
                const AdminReportsScreen(),
                badge: (s?.extra['reports_open'] ?? 0).toInt(),
              ),
              tile(
                'testmode',
                Icons.science_outlined,
                app.t('tm.title'),
                app.t('tm.sub'),
                const TestModeScreen(),
              ),
              tile(
                'staff',
                Icons.support_agent_outlined,
                app.t('admin.staff'),
                app.t('admin.staffSub'),
                const StaffScreen(),
              ),
              tile(
                'stores',
                Icons.storefront_outlined,
                app.t('admin.stores'),
                app.t('admin.storesSub'),
                const StoreApprovalScreen(),
                badge: s?.pendingStores ?? 0,
              ),
              tile(
                'inbox',
                Icons.forum_outlined,
                app.t('admin.inbox'),
                app.t('adv.open'),
                Scaffold(
                  appBar: _bar(context, app.t('admin.inbox')),
                  body: const CaseInbox(),
                ),
                badge: s?.openCases ?? 0,
              ),
              tile(
                'auction',
                Icons.show_chart,
                app.t('admin.auction'),
                app.t('admin.auctionSub'),
                const AuctionEntryScreen(),
              ),
              tile(
                'auction-schedule',
                Icons.event_outlined,
                app.t('sched.admin'),
                app.t('sched.adminSub'),
                const AuctionScheduleAdminScreen(),
              ),
              tile(
                'posts',
                Icons.newspaper_outlined,
                app.t('post.title'),
                app.t('post.adminSub'),
                const PostsScreen(),
              ),
              tile(
                'guide',
                Icons.medication_outlined,
                app.t('ge.title'),
                app.t('ge.tile'),
                const GuideEditorScreen(),
              ),
              tile(
                'dryer-approvals',
                Icons.local_fire_department_outlined,
                app.t('dry.adminTitle'),
                app.t('dry.adminSub'),
                const DryerApprovalsScreen(),
              ),
              tile(
                'media-library',
                Icons.photo_library_outlined,
                app.t('media.admin'),
                app.t('media.adminSub'),
                const MediaAdminScreen(),
              ),
              tile(
                'help-videos',
                Icons.video_library_outlined,
                app.t('help.videos'),
                app.t('help.videosSub'),
                const HelpVideosAdminScreen(),
              ),
              tile(
                'announce',
                Icons.campaign_outlined,
                app.t('admin.announce'),
                app.t('admin.announceSub'),
                const AnnounceScreen(),
              ),
              tile(
                'labour',
                Icons.engineering_outlined,
                app.t('lab.adminTitle'),
                app.t('lab.adminSub'),
                const LabourAdminScreen(),
              ),
              tile(
                'payments',
                Icons.currency_rupee,
                app.t('admin.payments'),
                app.t('admin.paymentsSub'),
                const PaymentsScreen(),
              ),
              const SizedBox(height: 8),
              Card(
                color: context.tint(Color(0xFFEFF4F7)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: context.ink(_admin)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          app.t('admin.howUpdates'),
                          key: const Key('admin-how'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const PoweredBy(),
            ],
          );
        },
      ),
    );
  }
}

/// Every user: search, filter by role, block or unblock.
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> with LoadGuard<UsersScreen> {
  List<AdminUser>? _users;
  UserRole? _role;
  String _q = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_users == null) _load();
  }

  Future<void> _load() => guard(() async {
    final list = await AppScope.of(context).admin.users();
    if (mounted) setState(() => _users = list);
  });

  Future<void> _toggle(AppState app, AdminUser u) async {
    final block = !u.blocked;
    if (block) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          content: Text(
            tr('admin.blockConfirm', app.lang).replaceAll('{name}', u.name),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(app.t('admin.cancel')),
            ),
            FilledButton(
              key: const Key('confirm-yes'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.red[700],
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(app.t('admin.yes')),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await app.admin.setBlocked(u, block, me: app.profile!.id);
    } on AdminException {
      if (mounted) _toast(context, app.t('admin.cannotSelf'));
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final q = _q.toLowerCase();
    final shown = [
      for (final u in _users ?? const <AdminUser>[])
        if ((_role == null || u.role == _role) &&
            (q.isEmpty ||
                u.name.toLowerCase().contains(q) ||
                u.phone.contains(q) ||
                (u.place ?? '').toLowerCase().contains(q)))
          u,
    ];
    return Scaffold(
      appBar: _bar(context, app.t('admin.users')),
      body: _users == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                TextField(
                  key: const Key('user-search'),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: app.t('admin.search'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _q = v.trim()),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final r in <UserRole?>[null, ...UserRole.values])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: Key('filter-${r?.dbValue ?? 'all'}'),
                            label: Text(
                              r == null
                                  ? app.t('admin.all')
                                  : app.t(r.labelKey),
                            ),
                            selected: _role == r,
                            onSelected: (_) => setState(() => _role = r),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                for (final u in shown)
                  Card(
                    color: u.blocked ? context.tint(Color(0xFFFBECEC)) : null,
                    child: ListTile(
                      key: Key('user-${u.id}'),
                      leading: CircleAvatar(
                        backgroundColor: u.role.color.withValues(alpha: 0.12),
                        child: Icon(
                          u.role.icon,
                          color: context.ink(u.role.color),
                        ),
                      ),
                      title: Text(u.name),
                      subtitle: Text(
                        [
                          app.t(u.role.labelKey),
                          u.phone,
                          if (u.place != null) u.place!,
                          if (u.blocked) app.t('admin.blocked'),
                        ].join(' · '),
                      ),
                      trailing: u.id == app.profile!.id
                          ? Text(app.t('admin.you'))
                          : TextButton(
                              key: Key('block-${u.id}'),
                              style: TextButton.styleFrom(
                                foregroundColor: u.blocked
                                    ? _admin
                                    : Colors.red[700],
                              ),
                              onPressed: () => _toggle(app, u),
                              child: Text(
                                u.blocked
                                    ? app.t('admin.unblock')
                                    : app.t('admin.block'),
                              ),
                            ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Advisors and admins, people waiting for first login, and the add form.
class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> with LoadGuard<StaffScreen> {
  List<AdminUser>? _staff;
  List<StaffInvite> _invites = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_staff == null) _load();
  }

  Future<void> _load() => guard(() async {
    final admin = AppScope.of(context).admin;
    final users = await admin.users();
    final inv = await admin.invites();
    if (!mounted) return;
    setState(() {
      _staff = [
        for (final u in users)
          if (u.role.isStaff) u,
      ];
      _invites = inv;
    });
  });

  Future<void> _add(AppState app) async {
    final added = await showModalBottomSheet<StaffAdded>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppScope(state: app, child: const _AddStaffSheet()),
    );
    if (added == null || !mounted) return;
    _toast(
      context,
      app.t(
        added == StaffAdded.updated
            ? 'admin.staffUpdated'
            : 'admin.staffInvited',
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: _bar(context, app.t('admin.staff')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('staff-add'),
        backgroundColor: _admin,
        foregroundColor: Colors.white,
        onPressed: () => _add(app),
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(app.t('admin.add')),
      ),
      body: _staff == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              children: [
                Text(
                  app.t('admin.staffHelp'),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Text(app.t('admin.current'), style: theme.textTheme.titleSmall),
                for (final u in _staff!)
                  Card(
                    child: ListTile(
                      key: Key('staff-${u.id}'),
                      leading: Icon(
                        u.role.icon,
                        color: context.ink(u.role.color),
                      ),
                      title: Text(u.name),
                      subtitle: Text(
                        '${app.t(u.role.labelKey)} · ${u.phone}'
                        '${u.blocked ? ' · ${app.t('admin.blocked')}' : ''}',
                      ),
                    ),
                  ),
                if (_invites.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    app.t('admin.waiting'),
                    style: theme.textTheme.titleSmall,
                  ),
                  for (final i in _invites)
                    Card(
                      child: ListTile(
                        key: Key('invite-${i.phone}'),
                        leading: Icon(
                          Icons.hourglass_top,
                          color: context.ink(i.role.color),
                        ),
                        title: Text(i.name ?? '+91 ${i.phone}'),
                        subtitle: Text(
                          '${app.t(i.role.labelKey)} · +91 ${i.phone}',
                        ),
                        trailing: TextButton(
                          key: Key('invite-remove-${i.phone}'),
                          onPressed: () async {
                            await app.admin.removeInvite(i.phone);
                            await _load();
                          },
                          child: Text(app.t('admin.remove')),
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

class _AddStaffSheet extends StatefulWidget {
  const _AddStaffSheet();

  @override
  State<_AddStaffSheet> createState() => _AddStaffSheetState();
}

class _AddStaffSheetState extends State<_AddStaffSheet> {
  final _phone = TextEditingController();
  final _name = TextEditingController();
  UserRole _role = UserRole.advisor;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(AppState app) async {
    try {
      final r = await app.admin.addStaff(_phone.text, _name.text, _role);
      if (mounted) Navigator.pop(context, r);
    } on AdminException {
      setState(() => _error = app.t('admin.badPhone'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            app.t('admin.addStaff'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          SegmentedButton<UserRole>(
            segments: [
              for (final r in [
                UserRole.advisor,
                UserRole.officer,
                UserRole.admin,
              ])
                ButtonSegment(
                  value: r,
                  icon: Icon(r.icon),
                  label: Text(
                    app.t(r.labelKey),
                    key: Key('staff-role-${r.dbValue}'),
                  ),
                ),
            ],
            selected: {_role},
            onSelectionChanged: (s) => setState(() => _role = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('staff-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            decoration: InputDecoration(
              labelText: app.t('admin.phone'),
              prefixText: '+91 ',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('staff-name'),
            controller: _name,
            decoration: InputDecoration(labelText: app.t('admin.name')),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('staff-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _admin,
            ),
            onPressed: () => _save(app),
            child: Text(app.t('admin.add')),
          ),
        ],
      ),
    );
  }
}

/// New agri stores wait here until the admin approves them.
class StoreApprovalScreen extends StatefulWidget {
  const StoreApprovalScreen({super.key});

  @override
  State<StoreApprovalScreen> createState() => _StoreApprovalScreenState();
}

class _StoreApprovalScreenState extends State<StoreApprovalScreen> {
  Future<List<PendingStore>>? _stores;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stores ??= AppScope.of(context).admin.pendingStores();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: _bar(context, app.t('admin.stores')),
      body: FutureBuilder<List<PendingStore>>(
        future: _stores,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.data!.isEmpty) {
            return Center(child: Text(app.t('admin.noStores')));
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Text(app.t('admin.storesSub')),
              const SizedBox(height: 8),
              for (final s in snap.data!)
                Card(
                  child: ListTile(
                    key: Key('store-${s.id}'),
                    leading: Icon(
                      Icons.storefront_outlined,
                      color: context.ink(UserRole.storeOwner.color),
                    ),
                    title: Text(s.name),
                    subtitle: Text(
                      '${s.place}\n${s.ownerName} · ${s.ownerPhone}',
                    ),
                    isThreeLine: true,
                    trailing: FilledButton(
                      key: Key('approve-${s.id}'),
                      style: FilledButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: _admin,
                        minimumSize: const Size(0, 40),
                      ),
                      onPressed: () async {
                        await app.admin.approveStore(s.id);
                        if (!context.mounted) return;
                        _toast(context, app.t('admin.approved'));
                        final next = app.admin.pendingStores();
                        setState(() {
                          _stores = next;
                        });
                      },
                      child: Text(app.t('admin.approve')),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Enter or correct one day's auction price.
class AuctionEntryScreen extends StatefulWidget {
  const AuctionEntryScreen({super.key, this.today});

  /// For tests.
  final DateTime? today;

  @override
  State<AuctionEntryScreen> createState() => _AuctionEntryScreenState();
}

class _AuctionEntryScreenState extends State<AuctionEntryScreen> {
  Crop _crop = Crop.cardamom;
  late DateTime _day = () {
    final t = widget.today ?? DateTime.now();
    return DateTime(t.year, t.month, t.day);
  }();
  final _avg = TextEditingController();
  final _max = TextEditingController();
  final _lots = TextEditingController();
  final _qty = TextEditingController();
  String? _error;

  @override
  void dispose() {
    for (final c in [_avg, _max, _lots, _qty]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(AppState app) async {
    final avg = parseNumber(_avg.text);
    if (avg == null || avg <= 0) {
      setState(() => _error = app.t('admin.badPrice'));
      return;
    }
    await app.auction.save(
      AuctionPrice(
        day: _day,
        crop: _crop,
        avgPrice: avg,
        maxPrice: parseNumber(_max.text),
        lotsSold: parseNumber(_lots.text)?.round(),
        quantityKg: parseNumber(_qty.text),
        source: 'admin',
      ),
    );
    if (!mounted) return;
    _toast(context, app.t('admin.saved'));
    Navigator.pop(context);
  }

  Future<void> _importNow(AppState app) async {
    var ok = false;
    try {
      ok = await app.auction.importNow();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    _toast(context, app.t(ok ? 'admin.importStarted' : 'admin.importOff'));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    InputDecoration dec(String key) => InputDecoration(
      labelText: app.t(key),
      border: const OutlineInputBorder(),
    );
    return Scaffold(
      appBar: _bar(context, app.t('admin.auction')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              key: const Key('auction-import-now'),
              leading: const Icon(Icons.cloud_download_outlined),
              title: Text(app.t('admin.importNow')),
              subtitle: Text(app.t('admin.importNowSub')),
              onTap: () => _importNow(app),
            ),
          ),
          const SizedBox(height: 12),
          Text(app.t('admin.auctionSub')),
          const SizedBox(height: 12),
          SegmentedButton<Crop>(
            segments: [
              for (final c in Crop.values)
                ButtonSegment(
                  value: c,
                  label: Text(
                    app.t('crop.${c.name}'),
                    key: Key('auc-crop-${c.name}'),
                  ),
                ),
            ],
            selected: {_crop},
            onSelectionChanged: (s) => setState(() => _crop = s.first),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('auc-date'),
            icon: const Icon(Icons.event),
            label: Text(
              '${app.t('admin.date')}: ${_day.day}/${_day.month}/${_day.year}',
            ),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _day,
                firstDate: _day.subtract(const Duration(days: 60)),
                lastDate: _day.add(const Duration(days: 1)),
              );
              if (d != null) setState(() => _day = d);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('auc-avg'),
            controller: _avg,
            keyboardType: TextInputType.number,
            decoration: dec('admin.avg').copyWith(errorText: _error),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('auc-max'),
            controller: _max,
            keyboardType: TextInputType.number,
            decoration: dec('admin.max'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('auc-lots'),
                  controller: _lots,
                  keyboardType: TextInputType.number,
                  decoration: dec('admin.lots'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const Key('auc-qty'),
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  decoration: dec('admin.qty'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('auc-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _admin,
            ),
            onPressed: () => _save(app),
            child: Text(app.t('admin.save')),
          ),
        ],
      ),
    );
  }
}

/// One message to every phone, or to chosen roles.
class AnnounceScreen extends StatefulWidget {
  const AnnounceScreen({super.key});

  @override
  State<AnnounceScreen> createState() => _AnnounceScreenState();
}

class _AnnounceScreenState extends State<AnnounceScreen> {
  final _text = TextEditingController();
  final Set<UserRole> _to = {};
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(AppState app) async {
    setState(() => _busy = true);
    try {
      final n = await app.admin.announce(_text.text.trim(), _to);
      if (!mounted) return;
      _toast(context, tr('admin.sentTo', app.lang).replaceAll('{n}', '$n'));
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: _bar(context, app.t('admin.announce')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('ann-text'),
            controller: _text,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: app.t('admin.message'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text(app.t('admin.to')),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final r in UserRole.values.where((r) => r != UserRole.admin))
                FilterChip(
                  key: Key('ann-${r.dbValue}'),
                  avatar: Icon(r.icon, size: 16, color: context.ink(r.color)),
                  label: Text(app.t(r.labelKey)),
                  selected: _to.contains(r),
                  onSelected: (on) =>
                      setState(() => on ? _to.add(r) : _to.remove(r)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('ann-send'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _admin,
            ),
            onPressed: _busy || _text.text.trim().isEmpty
                ? null
                : () => _send(app),
            icon: const Icon(Icons.campaign),
            label: Text(app.t('admin.send')),
          ),
        ],
      ),
    );
  }
}
