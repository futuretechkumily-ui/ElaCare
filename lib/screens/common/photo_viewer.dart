import 'package:material_ui/material_ui.dart';

/// Full-screen photo viewer: pinch or double-tap to zoom, drag to pan,
/// swipe left/right for the next photo.
class PhotoViewerScreen extends StatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.title,
  });

  /// Photos: assets, network or in-memory images.
  final List<ImageProvider> images;
  final int initialIndex;
  final String? title;

  /// Opens the viewer over the current screen.
  static Future<void> open(
    BuildContext context,
    List<String> photos, {
    int index = 0,
    String? title,
  }) => openImages(
    context,
    [for (final p in photos) AssetImage(p)],
    index: index,
    title: title,
  );

  static Future<void> openImages(
    BuildContext context,
    List<ImageProvider> images, {
    int index = 0,
    String? title,
  }) => Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          PhotoViewerScreen(images: images, initialIndex: index, title: title),
    ),
  );

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.images.length;
    return Scaffold(
      key: const Key('photo-viewer'),
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: const CloseButton(key: Key('photo-viewer-close')),
        title: widget.title == null
            ? null
            : Text(widget.title!, overflow: TextOverflow.ellipsis),
        actions: [
          if (n > 1)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  '${_index + 1} / $n',
                  key: const Key('photo-viewer-count'),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
        ],
      ),
      body: PageView.builder(
        controller: _pages,
        // While zoomed in, a drag pans the photo instead of changing it.
        physics: _zoomed
            ? const NeverScrollableScrollPhysics()
            : const PageScrollPhysics(),
        itemCount: n,
        onPageChanged: (i) => setState(() {
          _index = i;
          _zoomed = false;
        }),
        itemBuilder: (_, i) => _ZoomablePhoto(
          key: Key('photo-viewer-$i'),
          image: widget.images[i],
          onZoomChanged: (z) {
            if (z != _zoomed) setState(() => _zoomed = z);
          },
        ),
      ),
    );
  }
}

class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    super.key,
    required this.image,
    required this.onZoomChanged,
  });
  final ImageProvider image;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto>
    with SingleTickerProviderStateMixin {
  final _ctrl = TransformationController();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Animation<Matrix4>? _tween;
  Offset _tapAt = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      if (_tween != null) _ctrl.value = _tween!.value;
    });
    _ctrl.addListener(() {
      final z = _ctrl.value.getMaxScaleOnAxis() > 1.01;
      if (z == _zoomed) return;
      setState(() => _zoomed = z);
      widget.onZoomChanged(z);
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    final zoomed = _ctrl.value.getMaxScaleOnAxis() > 1.01;
    const s = 2.5;
    final end = zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_tapAt.dx * (s - 1),
              -_tapAt.dy * (s - 1),
              0,
              1,
            )
            ..scaleByDouble(s, s, 1, 1));
    _tween = Matrix4Tween(
      begin: _ctrl.value,
      end: end,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _tapAt = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _ctrl,
        // At normal size a one-finger drag swipes to the next photo.
        panEnabled: _zoomed,
        minScale: 1,
        maxScale: 5,
        child: SizedBox.expand(
          child: Image(
            image: widget.image,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 64,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
