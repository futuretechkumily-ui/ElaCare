import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../billing/billing.dart';
import '../../media/media.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../common/call_buttons.dart';
import '../common/app_theme.dart';

/// Network images with a disk cache (seen once = works offline later).
/// Tests replace this so no network is touched.
ImageProvider Function(String url) mediaImage = (u) =>
    CachedNetworkImageProvider(u);

/// A thumbnail strip of the online photos / videos for one topic.
/// Shows nothing when the topic has none, so screens can always add it.
class MediaGallery extends StatefulWidget {
  const MediaGallery({
    super.key,
    required this.topic,
    this.title,
    this.height = 96,
  });
  final String topic;
  final String? title;
  final double height;

  @override
  State<MediaGallery> createState() => _MediaGalleryState();
}

class _MediaGalleryState extends State<MediaGallery> {
  Future<List<MediaItem>>? _items;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _items ??= AppScope.read(context).media
        .forTopic(widget.topic)
        .catchError((_) => <MediaItem>[]);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<List<MediaItem>>(
      future: _items,
      builder: (context, snap) {
        final items = snap.data ?? const <MediaItem>[];
        if (items.isEmpty) return const SizedBox.shrink();
        final h = widget.height;
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${app.t('media.title')} (${items.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: h,
                child: ListView.separated(
                  key: Key('media-${widget.topic}'),
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) => _Thumb(
                    item: items[i],
                    size: h,
                    onTap: () =>
                        openMedia(context, items, i, title: widget.title),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Paid-only items stay locked during the trial.
bool mediaLocked(AppState app, MediaItem m) =>
    m.paidOnly && app.access == Access.trial;

/// Opens a photo (viewer with zoom/HD) or a video (player / YouTube).
Future<void> openMedia(
  BuildContext context,
  List<MediaItem> items,
  int index, {
  String? title,
}) async {
  final app = AppScope.of(context);
  final m = items[index];
  if (mediaLocked(app, m)) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(app.t('media.locked'))));
    return;
  }
  if (m.kind == 'youtube') {
    await openLink(Uri.parse(m.fullUrl));
    return;
  }
  if (m.kind == 'video') {
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MediaVideoScreen(item: m, title: title),
      ),
    );
    return;
  }
  final photos = [
    for (final x in items)
      if (x.isPhoto && !mediaLocked(app, x)) x,
  ];
  await Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => MediaViewerScreen(
        items: photos,
        initialIndex: photos.indexOf(m).clamp(0, photos.length - 1),
        title: title,
      ),
    ),
  );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.item, required this.size, required this.onTap});
  final MediaItem item;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = mediaLocked(AppScope.of(context), item);
    return GestureDetector(
      key: Key('media-item-${item.id}'),
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image(
              image: mediaImage(item.thumbUrl),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: size,
                height: size,
                color: context.tint(Color(0xFFDCE7DA)),
                child: const Icon(Icons.image_outlined),
              ),
            ),
            if (item.isVideo)
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(6),
                child: const Icon(Icons.play_arrow, color: Colors.white),
              ),
            if (locked)
              Container(
                width: size,
                height: size,
                color: Colors.black38,
                child: const Icon(Icons.lock_outline, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen photos: medium size first; zoom in (or tap HD) loads the
/// full-quality file. Swipe for the next photo.
class MediaViewerScreen extends StatefulWidget {
  const MediaViewerScreen({
    super.key,
    required this.items,
    this.initialIndex = 0,
    this.title,
  });
  final List<MediaItem> items;
  final int initialIndex;
  final String? title;

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  final _hd = <String>{};
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final m = widget.items[_index];
    final caption = m.caption(app.lang.code);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${widget.title ?? ''}  ${_index + 1}/${widget.items.length}'.trim(),
        ),
        actions: [
          TextButton.icon(
            key: const Key('media-hd'),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: _hd.contains(m.id)
                ? null
                : () => setState(() => _hd.add(m.id)),
            icon: Icon(
              _hd.contains(m.id) ? Icons.hd : Icons.hd_outlined,
              color: Colors.white,
            ),
            label: Text(app.t('media.hd')),
          ),
        ],
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            physics: _zoomed
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() {
              _index = i;
              _zoomed = false;
            }),
            itemBuilder: (_, i) => _ZoomPhoto(
              key: Key('media-page-$i'),
              item: widget.items[i],
              hd: _hd.contains(widget.items[i].id),
              onZoom: (z) {
                if (z && !_hd.contains(widget.items[i].id)) {
                  _hd.add(widget.items[i].id);
                }
                if (z != _zoomed) setState(() => _zoomed = z);
              },
            ),
          ),
          if (caption != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.all(12),
                child: Text(
                  caption,
                  key: const Key('media-caption'),
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ZoomPhoto extends StatefulWidget {
  const _ZoomPhoto({
    super.key,
    required this.item,
    required this.hd,
    required this.onZoom,
  });
  final MediaItem item;
  final bool hd;
  final ValueChanged<bool> onZoom;

  @override
  State<_ZoomPhoto> createState() => _ZoomPhotoState();
}

class _ZoomPhotoState extends State<_ZoomPhoto> {
  final _t = TransformationController();

  @override
  void initState() {
    super.initState();
    _t.addListener(() {
      final zoomed = _t.value.getMaxScaleOnAxis() > 1.4;
      widget.onZoom(zoomed);
    });
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.item;
    final medium = mediaImage(m.mediumUrl ?? m.fullUrl);
    return InteractiveViewer(
      transformationController: _t,
      maxScale: 6,
      child: Center(
        child: Image(
          // Medium stays underneath while the full file loads.
          image: widget.hd ? mediaImage(m.fullUrl) : medium,
          key: Key(widget.hd ? 'media-full' : 'media-medium'),
          fit: BoxFit.contain,
          gaplessPlayback: true,
          frameBuilder: (_, child, frame, _) => frame == null && widget.hd
              ? Image(image: medium, fit: BoxFit.contain)
              : child,
          loadingBuilder: (_, child, progress) => progress == null
              ? child
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    child,
                    const CircularProgressIndicator(color: Colors.white),
                  ],
                ),
          errorBuilder: (_, _, _) => const Icon(
            Icons.cloud_off_outlined,
            color: Colors.white54,
            size: 48,
          ),
        ),
      ),
    );
  }
}

/// Plays a short clip streamed from the library (not downloaded first).
class MediaVideoScreen extends StatefulWidget {
  const MediaVideoScreen({super.key, required this.item, this.title});
  final MediaItem item;
  final String? title;

  @override
  State<MediaVideoScreen> createState() => _MediaVideoScreenState();
}

class _MediaVideoScreenState extends State<MediaVideoScreen> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.item.fullUrl));
    _c = c;
    c
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() {});
          c.play();
        })
        .catchError((_) {
          if (mounted) setState(() => _failed = true);
        });
    c.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = _c!;
    final ready = c.value.isInitialized;
    final caption = widget.item.caption(app.lang.code);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title ?? app.t('media.video')),
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _failed
                  ? Text(
                      app.t('media.failed'),
                      style: const TextStyle(color: Colors.white70),
                    )
                  : !ready
                  ? const CircularProgressIndicator(color: Colors.white)
                  : GestureDetector(
                      onTap: () => c.value.isPlaying ? c.pause() : c.play(),
                      child: AspectRatio(
                        aspectRatio: c.value.aspectRatio,
                        child: VideoPlayer(c),
                      ),
                    ),
            ),
          ),
          if (ready)
            VideoProgressIndicator(
              c,
              allowScrubbing: true,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          if (ready)
            IconButton(
              key: const Key('media-play'),
              color: Colors.white,
              iconSize: 40,
              icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow),
              onPressed: () => c.value.isPlaying ? c.pause() : c.play(),
            ),
          if (caption != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                caption,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
        ],
      ),
    );
  }
}
