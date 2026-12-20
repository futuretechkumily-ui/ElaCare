import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../offline/offline.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../account/account_screen.dart';
import '../advisor/advisor_home.dart' show CaseInbox;
import '../common/brand.dart';
import '../common/future_load.dart';
import '../notify/notifications_screen.dart';
import '../posts/posts_screens.dart';

/// Questions from one place about one crop part, in the last days.
class AreaCount {
  const AreaCount(this.place, this.crop, this.part, this.n);
  final String place;
  final String crop;
  final String part;
  final int n;
}

/// Officer's numbers. Tests and the demo use [demoAreaCounts].
Future<List<AreaCount>> Function(AppState app, int days) loadAreaCounts =
    (app, days) async {
      if (app.isDemo) return demoAreaCounts;
      final rows = await Supabase.instance.client.rpc(
        'officer_case_counts',
        params: {'p_days': days},
      );
      return [
        for (final r in rows as List)
          AreaCount(
            '${r['place'] ?? '-'}',
            '${r['crop'] ?? ''}',
            '${r['part'] ?? ''}',
            (r['n'] as num?)?.toInt() ?? 0,
          ),
      ];
    };

String? _demoOffice;

/// The officer's office shown on their notices ("Spices Board, Puttady").
Future<String?> Function(AppState app) loadOffice = (app) async {
  if (app.isDemo) return _demoOffice;
  final row = await Supabase.instance.client
      .from('profiles')
      .select('office')
      .eq('id', app.profile!.id)
      .maybeSingle();
  return row?['office'] as String?;
};

Future<void> Function(AppState app, String office) saveOffice =
    (app, office) async {
      final v = office.trim().isEmpty ? null : office.trim();
      if (app.isDemo) {
        _demoOffice = v;
        return;
      }
      await Supabase.instance.client
          .from('profiles')
          .update({'office': v})
          .eq('id', app.profile!.id);
    };

const demoAreaCounts = [
  AreaCount('Kumily', 'cardamom', 'capsule', 7),
  AreaCount('Vandanmedu', 'cardamom', 'leaf', 4),
  AreaCount('Nedumkandam', 'pepper', 'leaf', 2),
];

/// Officer (Spices Board / Krishi Bhavan): post notices, answer farmers'
/// questions, see how many questions come from each area (no names).
class OfficerHome extends StatelessWidget {
  const OfficerHome({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile!;
    final color = UserRole.officer.color;
    Widget tile(
      String key,
      IconData icon,
      String title,
      String sub,
      Widget screen,
    ) => Card(
      child: ListTile(
        key: Key('officer-$key'),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sub),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => screen)),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: color,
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
                  Text(p.name, overflow: TextOverflow.ellipsis),
                  Text(
                    app.t('role.officer'),
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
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
        padding: const EdgeInsets.all(12),
        children: [
          const _OfficeCard(),
          tile(
            'post',
            Icons.campaign_outlined,
            app.t('off.post'),
            app.t('off.postSub'),
            const PostEditorScreen(),
          ),
          tile(
            'mine',
            Icons.article_outlined,
            app.t('off.mine'),
            app.t('off.mineSub'),
            Scaffold(
              appBar: AppBar(title: Text(app.t('off.mine'))),
              body: PostList(authorId: p.id),
            ),
          ),
          tile(
            'questions',
            Icons.forum_outlined,
            app.t('off.questions'),
            app.t('off.questionsSub'),
            Scaffold(
              appBar: AppBar(title: Text(app.t('off.questions'))),
              body: const CaseInbox(),
            ),
          ),
          tile(
            'areas',
            Icons.map_outlined,
            app.t('off.areas'),
            app.t('off.areasSub'),
            const AreaCountsScreen(),
          ),
          tile(
            'notices',
            Icons.newspaper_outlined,
            app.t('post.title'),
            app.t('off.allSub'),
            const PostsScreen(initialOfficial: true),
          ),
          const PoweredBy(),
        ],
      ),
    );
  }
}

/// Shows and edits the office name printed on the officer's notices.
class _OfficeCard extends StatefulWidget {
  const _OfficeCard();

  @override
  State<_OfficeCard> createState() => _OfficeCardState();
}

class _OfficeCardState extends State<_OfficeCard> {
  Future<String?>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= loadOffice(AppScope.of(context));
  }

  Future<void> _edit(String? now) async {
    final app = AppScope.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _OfficeDialog(initial: now ?? ''),
    );
    if (text == null || !mounted) return;
    try {
      await saveOffice(app, text);
      if (!mounted) return;
      setState(() {
        _load = loadOffice(app);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<String?>(
      future: _load,
      builder: (context, snap) {
        final office = snap.data;
        final missing = (office ?? '').isEmpty;
        return Card(
          color: missing ? const Color(0xFFFFF4E0) : null,
          child: ListTile(
            key: const Key('officer-office'),
            leading: const Icon(Icons.account_balance_outlined),
            title: Text(app.t('off.office')),
            subtitle: Text(missing ? app.t('off.officeHint') : office!),
            trailing: const Icon(Icons.edit_outlined),
            onTap: snap.connectionState == ConnectionState.done
                ? () => _edit(office)
                : null,
          ),
        );
      },
    );
  }
}

class _OfficeDialog extends StatefulWidget {
  const _OfficeDialog({required this.initial});
  final String initial;

  @override
  State<_OfficeDialog> createState() => _OfficeDialogState();
}

class _OfficeDialogState extends State<_OfficeDialog> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('off.office')),
      content: TextField(
        key: const Key('officer-office-field'),
        controller: _c,
        maxLength: 80,
        decoration: InputDecoration(
          hintText: app.t('off.officeHint'),
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(app.t('cancel.short')),
        ),
        FilledButton(
          key: const Key('officer-office-save'),
          onPressed: () => Navigator.pop(context, _c.text),
          child: Text(app.t('todo.save')),
        ),
      ],
    );
  }
}

/// How many questions came from each place (last 30 days), counts only.
class AreaCountsScreen extends StatefulWidget {
  const AreaCountsScreen({super.key});

  @override
  State<AreaCountsScreen> createState() => _AreaCountsScreenState();
}

class _AreaCountsScreenState extends State<AreaCountsScreen> {
  Future<List<AreaCount>>? _load;
  int _days = 30;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= loadAreaCounts(AppScope.of(context), _days);
  }

  void _set(int days) {
    final next = loadAreaCounts(AppScope.of(context), days);
    setState(() {
      _days = days;
      _load = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('off.areas'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 6,
              children: [
                for (final d in const [7, 30, 90])
                  ChoiceChip(
                    key: Key('area-days-$d'),
                    label: Text(app.t('off.days').replaceAll('{n}', '$d')),
                    selected: _days == d,
                    onSelected: (_) => _set(d),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureLoad<List<AreaCount>>(
              future: _load!,
              onRetry: () => _set(_days),
              builder: (context, list) {
                if (list.isEmpty) {
                  return Center(child: Text(app.t('off.noCases')));
                }
                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Text(
                      app.t('off.privacy'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    for (final c in list)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(child: Text('${c.n}')),
                        title: Text(c.place),
                        subtitle: Text(
                          [
                            app.t('crop.${c.crop}'),
                            if (c.part.isNotEmpty) app.t('part.${c.part}'),
                          ].join(' · '),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
