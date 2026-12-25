import 'package:material_ui/material_ui.dart';

import '../media/media_widgets.dart';

import '../../help/help.dart';
import '../../help/help_guides.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/brand.dart';
import '../common/call_buttons.dart';
import '../common/app_theme.dart';

/// Help & Tutorials: a full walkthrough video for the user's role, then
/// step-by-step guides, all in the user's language.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  List<HelpVideo> _videos = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppScope.of(context).help
        .videos()
        .then((v) {
          if (mounted) setState(() => _videos = v);
        })
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.profile?.role ?? UserRole.planter;
    final walk = pickVideo(_videos, walkthroughId(role.dbValue), app.lang);
    final guides = guidesFor(role);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('help.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const MediaGallery(topic: '_tutorials'),
          Card(
            key: const Key('help-walkthrough'),
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: role.color.withValues(alpha: 0.12),
                child: Icon(
                  walk == null ? Icons.menu_book_outlined : Icons.play_arrow,
                  color: context.ink(role.color),
                  size: 30,
                ),
              ),
              title: Text(
                app.t('help.walkthrough'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                walk == null
                    ? '${app.t('help.walkthroughSub')}\n${app.t('help.noVideo')}'
                    : app.t('help.walkthroughSub'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: walk == null ? null : () => openLink(Uri.parse(walk)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            app.t('help.guides'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: [
                for (final (i, g) in guides.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _GuideTile(
                    guide: g,
                    video: pickVideo(_videos, g.id, app.lang),
                    color: role.color,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            key: const Key('help-website'),
            leading: const Icon(Icons.language),
            title: Text(app.t('web.help')),
            subtitle: const Text('elacare.in/help'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => openLink(Uri.parse(helpWebUrl)),
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: Text(app.t('help.contact')),
            subtitle: const Text(supportEmail),
            onTap: () => openLink(Uri(scheme: 'mailto', path: supportEmail)),
          ),
        ],
      ),
    );
  }
}

class _GuideTile extends StatelessWidget {
  const _GuideTile({required this.guide, this.video, required this.color});
  final HelpGuide guide;
  final String? video;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final (title, sub, _) = guide.of(app.lang);
    return ListTile(
      key: Key('guide-${guide.id}'),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.1),
        child: Icon(guide.icon, color: context.ink(color)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(sub),
      trailing: Icon(
        video == null ? Icons.chevron_right : Icons.play_circle_outline,
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => GuideScreen(guide: guide, video: video),
        ),
      ),
    );
  }
}

/// One guide: video button (when there is one) and the numbered steps.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key, required this.guide, this.video});
  final HelpGuide guide;
  final String? video;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final (title, sub, steps) = guide.of(app.lang);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(sub, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
          if (video != null)
            FilledButton.icon(
              key: const Key('guide-video'),
              onPressed: () => openLink(Uri.parse(video!)),
              icon: const Icon(Icons.play_arrow),
              label: Text(app.t('help.watch')),
            )
          else
            Text(
              app.t('help.noVideo'),
              style: TextStyle(color: context.ink(Colors.grey.shade700)),
            ),
          const SizedBox(height: 16),
          Text(
            app.t('help.steps'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final (i, s) in steps.indexed)
            ListTile(
              key: Key('step-$i'),
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
              title: Text(s),
            ),
        ],
      ),
    );
  }
}

/// Admin: paste a video link per guide and language.
class HelpVideosAdminScreen extends StatefulWidget {
  const HelpVideosAdminScreen({super.key});

  @override
  State<HelpVideosAdminScreen> createState() => _HelpVideosAdminScreenState();
}

class _HelpVideosAdminScreenState extends State<HelpVideosAdminScreen> {
  List<HelpVideo> _videos = const [];
  AppLang _lang = AppLang.ml;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _reload();
  }

  Future<void> _reload() async {
    final v = await AppScope.of(context).help.videos();
    if (mounted) setState(() => _videos = v);
  }

  String? _link(String guide) {
    for (final v in _videos) {
      if (v.guide == guide && v.lang == _lang) return v.url;
    }
    return null;
  }

  Future<void> _edit(String guide, String title) async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final c = TextEditingController(text: _link(guide) ?? '');
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$title · ${_lang.name}'),
        content: TextField(
          key: const Key('video-url'),
          controller: c,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(labelText: app.t('help.link')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(app.t('store.cancel')),
          ),
          FilledButton(
            key: const Key('video-save'),
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(app.t('farm.save')),
          ),
        ],
      ),
    );
    if (url == null) return;
    if (url.isNotEmpty && !validVideoUrl(url)) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('help.badLink'))));
      return;
    }
    await app.help.saveVideo(guide, _lang, url);
    await _reload();
    messenger.showSnackBar(SnackBar(content: Text(app.t('help.saved'))));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final rows = <(String, String, String)>[
      for (final r in UserRole.values)
        (
          walkthroughId(r.dbValue),
          '${app.t('help.walkthrough')} · ${app.t(r.labelKey)}',
          '',
        ),
      for (final g in helpGuides)
        (
          g.id,
          g.of(app.lang).$1,
          g.roles.isEmpty
              ? ''
              : g.roles.map((r) => app.t(r.labelKey)).join(', '),
        ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(app.t('help.videos'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<AppLang>(
            key: const Key('video-lang'),
            initialValue: _lang,
            items: [
              for (final l in const [
                AppLang.ml,
                AppLang.ta,
                AppLang.hi,
                AppLang.en,
              ])
                DropdownMenuItem(value: l, child: Text(l.name)),
            ],
            onChanged: (v) => setState(() => _lang = v!),
          ),
          const SizedBox(height: 8),
          for (final (id, title, roles) in rows)
            ListTile(
              key: Key('video-$id'),
              contentPadding: EdgeInsets.zero,
              title: Text(title),
              subtitle: Text(
                [
                  if (roles.isNotEmpty) '${app.t('help.forRole')}: $roles',
                  _link(id) ?? '—',
                ].join('\n'),
              ),
              trailing: Icon(
                _link(id) == null ? Icons.add_link : Icons.edit_outlined,
              ),
              onTap: () => _edit(id, title),
            ),
        ],
      ),
    );
  }
}
