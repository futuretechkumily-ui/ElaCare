import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../state/user_role.dart';

/// One message in a support conversation (migration 0041).
class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.fromStaff,
    required this.body,
    required this.at,
    this.senderName,
    this.filePath,
    this.fileName,
    this.fileBytes,
  });
  final String id;
  final bool fromStaff;
  final String body;
  final DateTime at;
  final String? senderName;
  final String? filePath;
  final String? fileName;

  /// Demo only: the attachment kept in memory.
  final Uint8List? fileBytes;

  bool get hasFile => filePath != null || fileBytes != null;

  bool get isImage {
    final n = (fileName ?? filePath ?? '').toLowerCase();
    return n.endsWith('.jpg') ||
        n.endsWith('.jpeg') ||
        n.endsWith('.png') ||
        n.endsWith('.webp');
  }
}

/// A conversation as the admin sees it in the support inbox.
class SupportThread {
  const SupportThread({
    required this.userId,
    required this.name,
    required this.open,
    required this.lastAt,
    this.role,
    this.unread = 0,
    this.lastText = '',
  });
  final String userId;
  final String name;
  final UserRole? role;
  final bool open;
  final DateTime lastAt;
  final int unread;
  final String lastText;
}

/// Largest attachment (bytes).
const supportMaxFile = 5 * 1024 * 1024;

/// Chat between a user and the ElaCare admins. Text and files only; phone
/// numbers are never shown.
abstract class SupportRepository {
  /// [userId] null: the signed-in user's own conversation.
  Future<List<SupportMessage>> messages(Profile me, {String? userId});

  /// Sends a message. [userId] is set only when an admin answers a user.
  Future<void> send(
    Profile me,
    String body, {
    String? userId,
    Uint8List? file,
    String? fileName,
  });

  /// Marks the conversation read (by the user, or by staff for [userId]).
  Future<void> markRead(Profile me, {String? userId});

  /// Messages the user has not read yet.
  Future<int> unread(Profile me);

  Future<List<SupportThread>> adminThreads();
  Future<void> adminClose(String userId, bool closed);

  /// A link that opens the attachment (signed, short-lived).
  Future<String?> fileUrl(SupportMessage m);
}

class DemoSupportRepository implements SupportRepository {
  DemoSupportRepository({DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final DateTime Function() clock;
  final Map<String, List<SupportMessage>> _msgs = {};
  final Map<String, Profile> _users = {};
  final Map<String, int> _unreadStaff = {};
  final Map<String, int> _unreadUser = {};
  final Set<String> _closed = {};
  int _next = 1;

  @override
  Future<List<SupportMessage>> messages(Profile me, {String? userId}) async =>
      List.of(_msgs[userId ?? me.id] ?? const []);

  @override
  Future<void> send(
    Profile me,
    String body, {
    String? userId,
    Uint8List? file,
    String? fileName,
  }) async {
    final staff = userId != null;
    if (staff && me.role != UserRole.admin) throw StateError('admin only');
    if (body.trim().isEmpty && file == null) return;
    final owner = userId ?? me.id;
    if (!staff) _users[owner] = me;
    _msgs
        .putIfAbsent(owner, () => [])
        .add(
          SupportMessage(
            id: 'm${_next++}',
            fromStaff: staff,
            body: body.trim(),
            at: clock(),
            senderName: me.name,
            fileName: fileName,
            fileBytes: file,
          ),
        );
    _closed.remove(owner);
    if (staff) {
      _unreadUser[owner] = (_unreadUser[owner] ?? 0) + 1;
      _unreadStaff[owner] = 0;
    } else {
      _unreadStaff[owner] = (_unreadStaff[owner] ?? 0) + 1;
      _unreadUser[owner] = 0;
    }
  }

  @override
  Future<void> markRead(Profile me, {String? userId}) async {
    if (userId == null) {
      _unreadUser[me.id] = 0;
    } else {
      _unreadStaff[userId] = 0;
    }
  }

  @override
  Future<int> unread(Profile me) async => _unreadUser[me.id] ?? 0;

  @override
  Future<List<SupportThread>> adminThreads() async {
    final list = [
      for (final e in _msgs.entries)
        if (e.value.isNotEmpty)
          SupportThread(
            userId: e.key,
            name: _users[e.key]?.name ?? '',
            role: _users[e.key]?.role,
            open: !_closed.contains(e.key),
            lastAt: e.value.last.at,
            unread: _unreadStaff[e.key] ?? 0,
            lastText: e.value.last.body.isNotEmpty
                ? e.value.last.body
                : (e.value.last.fileName ?? ''),
          ),
    ];
    list.sort((a, b) {
      if (a.open != b.open) return a.open ? -1 : 1;
      return b.lastAt.compareTo(a.lastAt);
    });
    return list;
  }

  @override
  Future<void> adminClose(String userId, bool closed) async =>
      closed ? _closed.add(userId) : _closed.remove(userId);

  @override
  Future<String?> fileUrl(SupportMessage m) async => null;
}

class SupabaseSupportRepository implements SupportRepository {
  SupabaseSupportRepository(this._db);
  final SupabaseClient _db;

  static SupportMessage _msg(Map<String, dynamic> r) => SupportMessage(
    id: r['id'] as String,
    fromStaff: r['from_staff'] == true,
    body: (r['body'] as String?) ?? '',
    at: DateTime.parse(r['created_at'] as String).toLocal(),
    senderName: r['sender_name'] as String?,
    filePath: r['file_path'] as String?,
    fileName: r['file_name'] as String?,
  );

  /// The real account id, also while a family helper acts for an owner.
  String _uid(Profile me) => me.id;

  @override
  Future<List<SupportMessage>> messages(Profile me, {String? userId}) async {
    final rows = await _db
        .from('support_messages')
        .select()
        .eq('user_id', userId ?? _uid(me))
        .order('created_at', ascending: false)
        .limit(300);
    // The newest 300, shown oldest first.
    return [for (final r in rows.reversed) _msg(r)];
  }

  @override
  Future<void> send(
    Profile me,
    String body, {
    String? userId,
    Uint8List? file,
    String? fileName,
  }) async {
    String? path;
    if (file != null) {
      if (file.length > supportMaxFile) throw StateError('file too big');
      final owner = userId ?? _uid(me);
      final safe = (fileName ?? 'file')
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
          .toLowerCase();
      path = '$owner/${DateTime.now().millisecondsSinceEpoch}_$safe';
      await _db.storage.from('support-files').uploadBinary(path, file);
    }
    await _db.rpc(
      'support_send',
      params: {
        'p_body': body,
        'p_file_path': path,
        'p_file_name': fileName,
        'p_user': userId,
      },
    );
  }

  @override
  Future<void> markRead(Profile me, {String? userId}) =>
      _db.rpc('support_mark_read', params: {'p_user': userId});

  @override
  Future<int> unread(Profile me) async {
    final r = await _db
        .from('support_threads')
        .select('unread_user')
        .eq('user_id', _uid(me))
        .maybeSingle();
    return (r?['unread_user'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<List<SupportThread>> adminThreads() async {
    final rows = await _db.rpc('admin_support_threads');
    return [
      for (final r in rows as List)
        SupportThread(
          userId: r['user_id'] as String,
          name: (r['name'] as String?) ?? '',
          role: UserRoleX.fromDb(r['role'] as String?),
          open: r['status'] == 'open',
          lastAt: DateTime.parse(r['last_at'] as String).toLocal(),
          unread: (r['unread'] as num?)?.toInt() ?? 0,
          lastText: (r['last_text'] as String?) ?? '',
        ),
    ];
  }

  @override
  Future<void> adminClose(String userId, bool closed) => _db.rpc(
    'admin_support_close',
    params: {'p_user': userId, 'p_closed': closed},
  );

  @override
  Future<String?> fileUrl(SupportMessage m) async {
    final p = m.filePath;
    if (p == null) return null;
    return _db.storage.from('support-files').createSignedUrl(p, 600);
  }
}
