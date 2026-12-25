import 'package:material_ui/material_ui.dart';

import '../../advisory/crop_calendar.dart' show Crop;
import '../../doctor/advisory_cases.dart';
import '../../l10n/strings.dart';
import '../../offline/offline.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/brand.dart';
import '../guide/farm_guide_screen.dart';
import '../history/history_screens.dart';
import '../market/lot_widgets.dart';
import '../notify/notifications_screen.dart';
import '../account/account_screen.dart';
import '../guide/guide_editor_screen.dart';
import '../common/app_theme.dart';

/// "5 min" / "3 h" / "2 d" since [t].
String sinceLabel(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inMinutes < 60) return '${d.inMinutes.clamp(0, 59)} min';
  if (d.inHours < 24) return '${d.inHours} h';
  return '${d.inDays} d';
}

/// Advisor's home: planters' questions to answer.
class AdvisorHome extends StatelessWidget {
  const AdvisorHome({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile!;
    final color = UserRole.advisor.color;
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
                    app.t('role.advisor'),
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('advisor-guide'),
            tooltip: app.t('adv.guide'),
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const FarmGuideScreen(lat: 9.6, lon: 77.16),
              ),
            ),
          ),
          IconButton(
            key: const Key('advisor-edit-guide'),
            tooltip: app.t('ge.title'),
            icon: const Icon(Icons.medication_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GuideEditorScreen()),
            ),
          ),
          const NotificationBell(),
          const AccountButton(),
        ],
      ),
      bottomNavigationBar: OfflineBanner(status: app.offline, lang: app.lang),
      body: const CaseInbox(),
    );
  }
}

/// Open / answered tabs of planters' questions. Used by advisors and admins.
class CaseInbox extends StatefulWidget {
  const CaseInbox({super.key});

  @override
  State<CaseInbox> createState() => _CaseInboxState();
}

class _CaseInboxState extends State<CaseInbox> {
  bool _answered = false;
  Future<List<AdvisoryCase>>? _cases;

  void _load() {
    _cases = AppScope.of(context).advisory.inbox(answered: _answered);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cases ?? _load();
  }

  Future<void> _open(AdvisoryCase c) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CaseReplyScreen(item: c)));
    if (mounted) setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Column(
      children: [
        if (app.profile!.role == UserRole.advisor)
          ListTile(
            key: const Key('my-planters'),
            leading: const Icon(Icons.groups_outlined),
            title: Text(app.t('myadv.planters')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const MyPlantersScreen()),
            ),
          ),
        ListTile(
          key: const Key('shared-histories'),
          leading: const Icon(Icons.timeline),
          title: Text(app.t('hist.sharedTitle')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const SharedHistoriesScreen()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(app.t('adv.open'), key: const Key('tab-open')),
                icon: const Icon(Icons.mark_email_unread_outlined),
              ),
              ButtonSegment(
                value: true,
                label: Text(
                  app.t('adv.answered'),
                  key: const Key('tab-answered'),
                ),
                icon: const Icon(Icons.done_all),
              ),
            ],
            selected: {_answered},
            onSelectionChanged: (s) => setState(() {
              _answered = s.first;
              _load();
            }),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<AdvisoryCase>>(
            future: _cases,
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = snap.data!;
              if (list.isEmpty) {
                return Center(child: Text(app.t('adv.none')));
              }
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (final c in list)
                    _CaseCard(item: c, onTap: () => _open(c)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

String _caseTitle(AppState app, AdvisoryCase c) => [
  app.t('crop.${c.crop.name}'),
  if (c.part != null) app.t('part.${c.part!.name}'),
].join(' · ');

class _CaseCard extends StatelessWidget {
  const _CaseCard({required this.item, required this.onTap});
  final AdvisoryCase item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final who = [item.planterName, item.place].whereType<String>().join(', ');
    return Card(
      child: InkWell(
        key: Key('case-${item.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.photos.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: LotPhotoView(photo: item.photos.first, size: 64),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: CircleAvatar(
                    backgroundColor: UserRole.advisor.color.withValues(
                      alpha: 0.12,
                    ),
                    child: Icon(
                      Icons.eco,
                      color: context.ink(UserRole.advisor.color),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            who.isEmpty ? _caseTitle(app, item) : who,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          sinceLabel(item.createdAt, DateTime.now()),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    if (who.isNotEmpty)
                      Text(
                        _caseTitle(app, item),
                        style: theme.textTheme.bodySmall,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      item.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.reply != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '↳ ${item.reply}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.ink(UserRole.advisor.color),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One question in full, with the reply box.
class CaseReplyScreen extends StatefulWidget {
  const CaseReplyScreen({super.key, required this.item});
  final AdvisoryCase item;

  @override
  State<CaseReplyScreen> createState() => _CaseReplyScreenState();
}

class _CaseReplyScreenState extends State<CaseReplyScreen> {
  final _reply = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  void _useTemplate(String text) {
    final cur = _reply.text.trim();
    _reply.text = cur.isEmpty ? text : '$cur\n$text';
    setState(() {});
  }

  Future<void> _send(AppState app) async {
    setState(() => _busy = true);
    try {
      await app.advisory.answer(
        widget.item.id,
        _reply.text.trim(),
        app.profile!.name,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('adv.sent'))));
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = widget.item;
    final theme = Theme.of(context);
    final who = [c.planterName, c.place].whereType<String>().join(', ');
    final answered = c.status == CaseStatus.answered;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: UserRole.advisor.color,
        foregroundColor: Colors.white,
        title: Text(who.isEmpty ? app.t('adv.question') : who),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${_caseTitle(app, c)} · ${sinceLabel(c.createdAt, DateTime.now())}',
            style: theme.textTheme.titleSmall,
          ),
          if (c.photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final ph in c.photos)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: LotPhotoView(photo: ph, size: 160),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(app.t('adv.question'), style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Container(
            key: const Key('case-note'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.tint(Color(0xFFF1F5F0)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(c.note.isEmpty ? '—' : c.note),
          ),
          if (c.crop == Crop.cardamom) ...[
            const SizedBox(height: 8),
            RequestHistoryButton(caseId: c.id),
          ],
          const SizedBox(height: 16),
          if (answered) ...[
            Text(
              tr('adv.by', app.lang).replaceAll('{name}', c.advisorName ?? ''),
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(c.reply ?? '', key: const Key('case-reply')),
          ] else ...[
            Wrap(
              spacing: 8,
              children: [
                for (final k in ['photo', 'visit'])
                  ActionChip(
                    key: Key('tpl-$k'),
                    avatar: const Icon(Icons.add, size: 16),
                    label: Text(app.t('adv.tpl.label.$k')),
                    onPressed: () => _useTemplate(app.t('adv.tpl.$k')),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('reply-text'),
              controller: _reply,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: app.t('adv.reply'),
                hintText: app.t('adv.replyHint'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('reply-send'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: UserRole.advisor.color,
              ),
              onPressed: _busy || _reply.text.trim().isEmpty
                  ? null
                  : () => _send(app),
              icon: const Icon(Icons.send),
              label: Text(app.t('adv.send')),
            ),
          ],
        ],
      ),
    );
  }
}
