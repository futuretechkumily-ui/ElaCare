import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../state/user_role.dart';

/// Short farming knowledge from ElaCare experts.
const postKindTip = 'tip';

/// Official notice from Spices Board / Krishi Bhavan (badge "official").
const postKindOfficial = 'official';

/// Who a notice comes from (migration 0043 `posts.source`).
const postSources = ['elacare', 'spices_board', 'krishi_bhavan', 'other'];

/// Largest photo on a post (bytes).
const postMaxFile = 5 * 1024 * 1024;

/// A knowledge post or an official notice.
class Post {
  const Post({
    required this.id,
    required this.kind,
    required this.source,
    required this.title,
    required this.body,
    required this.createdAt,
    this.authorId,
    this.authorName,
    this.office,
    this.link,
    this.fileUrl,
    this.fileBytes,
    this.area,
  });
  final String id;
  final String kind;
  final String source;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? authorId;
  final String? authorName;
  final String? office;

  /// Web page or PDF link.
  final String? link;

  /// Photo (public URL), or [fileBytes] in the demo.
  final String? fileUrl;
  final Uint8List? fileBytes;

  /// Panchayat / district the notice is for (null = everyone).
  final String? area;

  bool get official => kind == postKindOfficial;
  bool get hasPhoto => fileUrl != null || fileBytes != null;
}

class PostDraft {
  const PostDraft({
    required this.kind,
    required this.source,
    required this.title,
    this.body = '',
    this.link,
    this.area,
    this.photo,
    this.photoName,
  });
  final String kind;
  final String source;
  final String title;
  final String body;
  final String? link;
  final String? area;
  final Uint8List? photo;
  final String? photoName;
}

/// Only advisors, officers and admins post; official notices only officers
/// and admins (same rule as the database).
bool canPost(UserRole r) =>
    r == UserRole.advisor || r == UserRole.officer || r == UserRole.admin;
bool canPostOfficial(UserRole r) =>
    r == UserRole.officer || r == UserRole.admin;

/// A link must start with http:// or https:// (the database checks too).
String? cleanLink(String s) {
  final t = s.trim();
  if (t.isEmpty) return null;
  final withScheme = t.startsWith(RegExp('https?://')) ? t : 'https://$t';
  final u = Uri.tryParse(withScheme);
  if (u == null || u.host.isEmpty || !u.host.contains('.')) return null;
  return withScheme;
}

abstract class PostsRepository {
  /// Newest first. [kind] null = both kinds.
  Future<List<Post>> list({String? kind, String? authorId, int limit = 50});
  Future<Post> create(Profile me, PostDraft d);
  Future<void> delete(Post p);
}

class DemoPostsRepository implements PostsRepository {
  DemoPostsRepository({bool seed = true}) {
    if (seed) _seed();
  }

  final List<Post> _posts = [];
  int _next = 1;

  void _seed() {
    final now = DateTime.now();
    _posts.addAll([
      Post(
        id: 'p${_next++}',
        kind: postKindOfficial,
        source: 'spices_board',
        title: 'Replanting subsidy: applications open (sample)',
        body:
            'Spices Board field office, Puttady: cardamom replanting '
            'subsidy applications are open till 31 January. Bring land tax '
            'receipt, Aadhaar and bank passbook. (Sample notice for the demo.)',
        authorName: 'Field Officer',
        office: 'Spices Board, Puttady',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      Post(
        id: 'p${_next++}',
        kind: postKindTip,
        source: 'elacare',
        title: 'Lime before the first fertiliser',
        body:
            'Test soil pH. If it is below 5.0, apply dolomite or lime in '
            'April-May and wait two weeks before NPK.',
        authorName: 'ElaCare advisor',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ]);
  }

  @override
  Future<List<Post>> list({
    String? kind,
    String? authorId,
    int limit = 50,
  }) async => [
    for (final p in _posts)
      if ((kind == null || p.kind == kind) &&
          (authorId == null || p.authorId == authorId))
        p,
  ].take(limit).toList();

  @override
  Future<Post> create(Profile me, PostDraft d) async {
    if (!canPost(me.role)) throw StateError('not_allowed');
    if (d.kind == postKindOfficial && !canPostOfficial(me.role)) {
      throw StateError('not_allowed');
    }
    final p = Post(
      id: 'p${_next++}',
      kind: d.kind,
      source: d.source,
      title: d.title.trim(),
      body: d.body.trim(),
      link: d.link,
      area: (d.area ?? '').trim().isEmpty ? null : d.area!.trim(),
      fileBytes: d.photo,
      authorId: me.id,
      authorName: me.name,
      createdAt: DateTime.now(),
    );
    _posts.insert(0, p);
    return p;
  }

  @override
  Future<void> delete(Post p) async => _posts.removeWhere((x) => x.id == p.id);
}

class SupabasePostsRepository implements PostsRepository {
  SupabasePostsRepository(this._db);
  final SupabaseClient _db;
  static const _bucket = 'post-files';

  Post _post(Map<String, dynamic> r) {
    final path = r['file_path'] as String?;
    return Post(
      id: r['id'] as String,
      kind: (r['kind'] as String?) ?? postKindTip,
      source: (r['source'] as String?) ?? 'elacare',
      title: (r['title'] as String?) ?? '',
      body: (r['body'] as String?) ?? '',
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      authorId: r['author_id'] as String?,
      authorName: r['author_name'] as String?,
      office: r['office'] as String?,
      link: r['link'] as String?,
      area: r['area'] as String?,
      fileUrl: path == null
          ? null
          : _db.storage.from(_bucket).getPublicUrl(path),
    );
  }

  @override
  Future<List<Post>> list({
    String? kind,
    String? authorId,
    int limit = 50,
  }) async {
    var q = _db.from('posts').select().eq('hidden', false);
    if (kind != null) q = q.eq('kind', kind);
    if (authorId != null) q = q.eq('author_id', authorId);
    final rows = await q.order('created_at', ascending: false).limit(limit);
    return [for (final r in rows) _post(r)];
  }

  @override
  Future<Post> create(Profile me, PostDraft d) async {
    String? path;
    if (d.photo != null) {
      if (d.photo!.length > postMaxFile) throw StateError('file too big');
      final safe = (d.photoName ?? 'photo.jpg')
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
          .toLowerCase();
      path = '${me.id}/${DateTime.now().millisecondsSinceEpoch}_$safe';
      await _db.storage.from(_bucket).uploadBinary(path, d.photo!);
    }
    final row = await _db
        .from('posts')
        .insert({
          'author_id': me.id,
          'kind': d.kind,
          'source': d.source,
          'title': d.title.trim(),
          'body': d.body.trim(),
          'link': d.link,
          'area': (d.area ?? '').trim().isEmpty ? null : d.area!.trim(),
          'file_path': path,
          'file_name': d.photoName,
        })
        .select()
        .single();
    return _post(row);
  }

  @override
  Future<void> delete(Post p) => _db.from('posts').delete().eq('id', p.id);
}
