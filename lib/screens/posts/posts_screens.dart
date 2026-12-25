import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../../posts/posts.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/call_buttons.dart' show openLink;
import '../common/future_load.dart';
import '../common/photo_viewer.dart';
import '../common/voice_widgets.dart';
import '../market/lot_widgets.dart' show formatDate;
import '../support/support_screens.dart' show pickSupportFile;
import '../common/app_theme.dart';

const _official = Color(0xFF1B5E7A);
const _tip = Color(0xFF1E5B3A);

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// "Official" badge with where it came from (Spices Board / Krishi Bhavan).
class PostBadge extends StatelessWidget {
  const PostBadge({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final color = post.official ? _official : _tip;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            post.official ? Icons.verified : Icons.lightbulb_outline,
            size: 14,
            color: context.ink(color),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              post.official
                  ? '${app.t('post.official')} · ${app.t('post.src.${post.source}')}'
                  : app.t('post.tip'),
              style: TextStyle(
                color: context.ink(color),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Knowledge and official notices: two tabs, newest first.
class PostsScreen extends StatelessWidget {
  const PostsScreen({super.key, this.initialOfficial = false});
  final bool initialOfficial;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.profile!.role;
    return DefaultTabController(
      length: 2,
      initialIndex: initialOfficial ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.t('post.title')),
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('tab-tips'), text: app.t('post.tips')),
              Tab(key: const Key('tab-official'), text: app.t('post.notices')),
            ],
          ),
        ),
        floatingActionButton: canPost(role)
            ? FloatingActionButton.extended(
                key: const Key('post-new'),
                icon: const Icon(Icons.add),
                label: Text(app.t('post.new')),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PostEditorScreen()),
                ),
              )
            : null,
        body: const TabBarView(
          children: [
            PostList(kind: postKindTip),
            PostList(kind: postKindOfficial),
          ],
        ),
      ),
    );
  }
}

/// Posts of one kind (or by one author, for "my notices").
class PostList extends StatefulWidget {
  const PostList({super.key, this.kind, this.authorId});
  final String? kind;
  final String? authorId;

  @override
  State<PostList> createState() => _PostListState();
}

class _PostListState extends State<PostList> {
  Future<List<Post>>? _load;

  Future<List<Post>> _fetch(AppState app) =>
      app.posts.list(kind: widget.kind, authorId: widget.authorId);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= _fetch(AppScope.of(context));
  }

  void _reload() {
    final next = _fetch(AppScope.of(context));
    setState(() {
      _load = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureLoad<List<Post>>(
      future: _load!,
      onRetry: _reload,
      builder: (context, posts) {
        if (posts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(app.t('post.none'), key: const Key('post-none')),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            children: [
              for (final p in posts) PostCard(post: p, onChanged: _reload),
            ],
          ),
        );
      },
    );
  }
}

/// Card with title, badge, first lines; tap opens the full post.
class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post, this.onChanged});
  final Post post;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      key: Key('post-${post.id}'),
      child: InkWell(
        onTap: () async {
          final changed = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => PostScreen(post: post)),
          );
          if (changed == true) onChanged?.call();
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: PostBadge(post: post)),
                  const SizedBox(width: 8),
                  const Spacer(),
                  Text(
                    formatDate(post.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                post.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (post.body.isNotEmpty)
                Text(post.body, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (post.area != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${app.t('post.area')}: ${post.area}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The whole post with read-aloud, photo and link.
class PostScreen extends StatelessWidget {
  const PostScreen({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final me = app.profile!;
    final mine = post.authorId == me.id || me.role == UserRole.admin;
    final ImageProvider? photo = post.fileBytes != null
        ? MemoryImage(post.fileBytes!)
        : post.fileUrl != null
        ? NetworkImage(post.fileUrl!)
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t(post.official ? 'post.notice' : 'post.tip')),
        actions: [
          SpeakButton(
            key: const Key('speak-post'),
            text: () => '${post.title}. ${post.body}',
          ),
          if (mine)
            IconButton(
              key: const Key('post-delete'),
              tooltip: app.t('post.delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    content: Text(app.t('post.deleteAsk')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: Text(app.t('cancel.short')),
                      ),
                      FilledButton(
                        key: const Key('post-delete-yes'),
                        onPressed: () => Navigator.pop(c, true),
                        child: Text(app.t('post.delete')),
                      ),
                    ],
                  ),
                );
                if (ok != true || !context.mounted) return;
                try {
                  await app.posts.delete(post);
                  if (context.mounted) Navigator.of(context).pop(true);
                } catch (_) {
                  if (context.mounted) _toast(context, app.t('error.generic'));
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [Flexible(child: PostBadge(post: post))],
          ),
          const SizedBox(height: 8),
          Text(
            post.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            [
              formatDate(post.createdAt),
              if (post.authorName != null) post.authorName!,
              if (post.office != null) post.office!,
              if (post.area != null) '${app.t('post.area')}: ${post.area}',
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (photo != null)
            GestureDetector(
              key: const Key('post-photo'),
              onTap: () => PhotoViewerScreen.openImages(context, [photo]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image(image: photo, fit: BoxFit.cover),
              ),
            ),
          if (photo != null) const SizedBox(height: 12),
          SelectableText(post.body, style: const TextStyle(fontSize: 16)),
          if (post.link != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('post-link'),
              icon: const Icon(Icons.open_in_new),
              label: Text(app.t('post.openLink')),
              onPressed: () => openLink(Uri.parse(post.link!)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Advisors write knowledge posts; officers and admins also official notices.
class PostEditorScreen extends StatefulWidget {
  const PostEditorScreen({super.key});

  @override
  State<PostEditorScreen> createState() => _PostEditorScreenState();
}

class _PostEditorScreenState extends State<PostEditorScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _link = TextEditingController();
  final _area = TextEditingController();
  late String _kind;
  late String _source;
  Uint8List? _photo;
  String? _photoName;
  bool _busy = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final role = AppScope.of(context).profile!.role;
    _kind = role == UserRole.officer ? postKindOfficial : postKindTip;
    _source = role == UserRole.officer ? 'spices_board' : 'elacare';
  }

  @override
  void dispose() {
    for (final c in [_title, _body, _link, _area]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(ImageSource src) async {
    final app = AppScope.of(context);
    final picked = await pickSupportFile(src);
    if (picked == null || !mounted) return;
    if (picked.$1.length > postMaxFile) {
      _toast(context, app.t('sup.tooBig'));
      return;
    }
    setState(() {
      _photo = picked.$1;
      _photoName = picked.$2;
    });
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    if (_title.text.trim().length < 3) {
      _toast(context, app.t('post.needTitle'));
      return;
    }
    final link = cleanLink(_link.text);
    if (_link.text.trim().isNotEmpty && link == null) {
      _toast(context, app.t('post.badLink'));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.posts.create(
        app.profile!,
        PostDraft(
          kind: _kind,
          source: _kind == postKindTip ? 'elacare' : _source,
          title: _title.text,
          body: _body.text,
          link: link,
          area: _area.text,
          photo: _photo,
          photoName: _photoName,
        ),
      );
      if (!mounted) return;
      _toast(context, app.t('post.sent'));
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.profile!.role;
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('post.new'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (canPostOfficial(role)) ...[
            SegmentedButton<String>(
              key: const Key('post-kind'),
              segments: [
                ButtonSegment(
                  value: postKindOfficial,
                  label: Text(app.t('post.notice')),
                  icon: const Icon(Icons.verified_outlined),
                ),
                ButtonSegment(
                  value: postKindTip,
                  label: Text(app.t('post.tip')),
                  icon: const Icon(Icons.lightbulb_outline),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (v) => setState(() => _kind = v.first),
            ),
            gap,
          ],
          if (_kind == postKindOfficial) ...[
            DropdownButtonFormField<String>(
              isExpanded: true,
              key: const Key('post-source'),
              initialValue: _source,
              decoration: InputDecoration(
                labelText: app.t('post.source'),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final s in postSources)
                  DropdownMenuItem(value: s, child: Text(app.t('post.src.$s'))),
              ],
              onChanged: (v) => setState(() => _source = v ?? _source),
            ),
            gap,
          ],
          TextField(
            key: const Key('post-title'),
            controller: _title,
            maxLength: 140,
            decoration: InputDecoration(
              labelText: app.t('post.titleField'),
              border: const OutlineInputBorder(),
            ),
          ),
          TextField(
            key: const Key('post-body'),
            controller: _body,
            minLines: 5,
            maxLines: 12,
            maxLength: 6000,
            decoration: InputDecoration(
              labelText: app.t('post.body'),
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          TextField(
            key: const Key('post-link-field'),
            controller: _link,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: app.t('post.link'),
              hintText: 'https://…',
              border: const OutlineInputBorder(),
            ),
          ),
          gap,
          TextField(
            key: const Key('post-area'),
            controller: _area,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: app.t('post.areaField'),
              helperText: app.t('post.areaHelp'),
              border: const OutlineInputBorder(),
              // Pick a panchayat or town instead of typing it.
              suffixIcon: PopupMenuButton<String>(
                key: const Key('post-area-pick'),
                icon: const Icon(Icons.arrow_drop_down),
                onSelected: (v) => setState(() => _area.text = v),
                itemBuilder: (_) => [
                  for (final p in placesSorted(app.lang.name))
                    PopupMenuItem(
                      value: placeLabel(p.name, app.lang.name),
                      child: Text(placeLabel(p.name, app.lang.name)),
                    ),
                ],
              ),
            ),
          ),
          gap,
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                key: const Key('post-photo-pick'),
                icon: const Icon(Icons.photo_outlined),
                label: Text(app.t('post.photo')),
                onPressed: () => _pick(ImageSource.gallery),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: app.t('post.camera'),
                icon: const Icon(Icons.photo_camera_outlined),
                onPressed: () => _pick(ImageSource.camera),
              ),
              if (_photo != null) ...[
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.memory(
                    _photo!,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _photo = null;
                    _photoName = null;
                  }),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('post-send'),
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.send),
            label: Text(app.t('post.send')),
          ),
        ],
      ),
    );
  }
}

/// Newest notice / knowledge card for the home screens. Hidden when empty.
class LatestPostCard extends StatefulWidget {
  const LatestPostCard({super.key});

  @override
  State<LatestPostCard> createState() => _LatestPostCardState();
}

class _LatestPostCardState extends State<LatestPostCard> {
  Future<List<Post>>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= AppScope.of(context).posts.list(limit: 1);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<List<Post>>(
      future: _load,
      builder: (context, snap) {
        final p = snap.data?.firstOrNull;
        if (p == null) return const SizedBox.shrink();
        final color = p.official ? _official : _tip;
        return Card(
          key: const Key('latest-post'),
          color: color.withValues(alpha: 0.06),
          child: ListTile(
            leading: Icon(
              p.official ? Icons.campaign_outlined : Icons.lightbulb_outline,
              color: context.ink(color),
            ),
            title: Text(
              p.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              p.official
                  ? '${app.t('post.official')} · ${app.t('post.src.${p.source}')}'
                  : app.t('post.newTip'),
            ),
            trailing: TextButton(
              key: const Key('latest-post-all'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PostsScreen(initialOfficial: p.official),
                ),
              ),
              child: Text(app.t('post.all')),
            ),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => PostScreen(post: p))),
          ),
        );
      },
    );
  }
}
