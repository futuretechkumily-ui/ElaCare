import 'package:supabase_flutter/supabase_flutter.dart';

/// One photo / video in the online library (table `media`, migration 0034).
/// Files live in Cloudflare R2 (thumbnail, medium, full); long videos on
/// YouTube. All carry the Ela-Care watermark (tool/media-upload).
class MediaItem {
  const MediaItem({
    required this.id,
    required this.topic,
    required this.kind,
    required this.thumbUrl,
    required this.fullUrl,
    this.mediumUrl,
    this.part,
    this.stage,
    this.captions = const {},
    this.seconds,
    this.sort = 0,
    this.active = true,
    this.paidOnly = false,
  });

  final String id;

  /// Folder name: a cardamom problem id without "cd_", or _general, _tutorials.
  final String topic;

  /// photo | video | youtube
  final String kind;
  final String thumbUrl;
  final String? mediumUrl;
  final String fullUrl;
  final String? part;
  final String? stage;
  final Map<String, String> captions;
  final num? seconds;
  final int sort;
  final bool active;
  final bool paidOnly;

  bool get isPhoto => kind == 'photo';
  bool get isVideo => kind == 'video' || kind == 'youtube';

  /// Caption in [lang], else Malayalam, else English.
  String? caption(String lang) =>
      captions[lang] ?? captions['ml'] ?? captions['en'];

  factory MediaItem.fromJson(Map<String, dynamic> j) => MediaItem(
    id: j['id'] as String,
    topic: j['topic'] as String,
    kind: j['kind'] as String,
    thumbUrl: j['thumb_url'] as String,
    mediumUrl: j['medium_url'] as String?,
    fullUrl: j['full_url'] as String,
    part: j['part'] as String?,
    stage: j['stage'] as String?,
    captions: {
      for (final e in ((j['captions'] as Map?) ?? const {}).entries)
        if (e.value is String && (e.value as String).isNotEmpty)
          e.key as String: e.value as String,
    },
    seconds: j['seconds'] as num?,
    sort: (j['sort'] as num?)?.toInt() ?? 0,
    active: j['active'] as bool? ?? true,
    paidOnly: j['paid_only'] as bool? ?? false,
  );

  MediaItem copyWith({
    Map<String, String>? captions,
    bool? active,
    bool? paidOnly,
    int? sort,
  }) => MediaItem(
    id: id,
    topic: topic,
    kind: kind,
    thumbUrl: thumbUrl,
    mediumUrl: mediumUrl,
    fullUrl: fullUrl,
    part: part,
    stage: stage,
    captions: captions ?? this.captions,
    seconds: seconds,
    sort: sort ?? this.sort,
    active: active ?? this.active,
    paidOnly: paidOnly ?? this.paidOnly,
  );
}

/// Library topic for a crop-doctor problem id (cd_capsule_rot -> capsule_rot).
String mediaTopic(String diseaseId) => diseaseId.replaceFirst('cd_', '');

abstract class MediaRepository {
  /// Active items of a topic (admins also see hidden ones when [all]).
  Future<List<MediaItem>> forTopic(String topic, {bool all = false});

  /// Every item (admin).
  Future<List<MediaItem>> everything();

  /// Admin: caption, hide/show, paid-only, order.
  Future<void> update(MediaItem m);
}

int _order(MediaItem a, MediaItem b) =>
    a.sort != b.sort ? a.sort.compareTo(b.sort) : a.id.compareTo(b.id);

/// No network: holds what tests or the demo put in.
class DemoMediaRepository implements MediaRepository {
  DemoMediaRepository([List<MediaItem> items = const []]) : _items = [...items];
  final List<MediaItem> _items;

  @override
  Future<List<MediaItem>> forTopic(String topic, {bool all = false}) async =>
      _items.where((m) => m.topic == topic && (all || m.active)).toList()
        ..sort(_order);

  @override
  Future<List<MediaItem>> everything() async => [..._items]..sort(_order);

  @override
  Future<void> update(MediaItem m) async {
    final i = _items.indexWhere((x) => x.id == m.id);
    if (i >= 0) _items[i] = m;
  }
}

class SupabaseMediaRepository implements MediaRepository {
  SupabaseMediaRepository(this._db);
  final SupabaseClient _db;
  final _cache = <String, List<MediaItem>>{};

  @override
  Future<List<MediaItem>> forTopic(String topic, {bool all = false}) async {
    if (!all && _cache[topic] != null) return _cache[topic]!;
    var q = _db.from('media').select().eq('topic', topic);
    if (!all) q = q.eq('active', true);
    final rows = await q.order('sort').order('created_at');
    final list = [for (final r in rows) MediaItem.fromJson(r)];
    if (!all) _cache[topic] = list;
    return list;
  }

  @override
  Future<List<MediaItem>> everything() async {
    final rows = await _db
        .from('media')
        .select()
        .order('topic')
        .order('sort')
        .limit(5000);
    return [for (final r in rows) MediaItem.fromJson(r)];
  }

  @override
  Future<void> update(MediaItem m) async {
    await _db
        .from('media')
        .update({
          'captions': m.captions,
          'active': m.active,
          'paid_only': m.paidOnly,
          'sort': m.sort,
        })
        .eq('id', m.id);
    _cache.remove(m.topic);
  }
}
