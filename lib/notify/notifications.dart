import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import '../labour/labour.dart' show workTypeName;
import '../services/auth_service.dart';
import '../state/user_role.dart';
import '../util/format.dart';

/// One in-app notification. Text is rendered in the reader's language
/// from [kind] and [data], so the same row works for every language.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.data,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final String kind;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get unread => readAt == null;

  factory AppNotification.fromRow(Map<String, dynamic> r) => AppNotification(
    id: r['id'] as String,
    kind: r['kind'] as String,
    data: Map<String, dynamic>.from(r['data'] as Map? ?? const {}),
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    readAt: r['read_at'] == null
        ? null
        : DateTime.parse(r['read_at'] as String).toLocal(),
  );

  String text(AppLang lang) {
    final texts = data['texts'];
    final message = texts is Map
        ? (texts[lang.code] ?? texts['en'] ?? '').toString()
        : '';
    final values = <String, String>{
      for (final e in data.entries)
        e.key: switch (e.key) {
          'price' ||
          'amount' ||
          'limit' when e.value is num => formatInr(e.value as num),
          'day' when e.value is String => _dayMonth(e.value as String),
          'work' when e.value is String => workTypeName(
            e.value as String,
            lang,
          ),
          _ => '${e.value ?? ''}',
        },
      'message': message,
    };
    final template = tr('n.$kind', lang);
    return template.replaceAllMapped(
      RegExp(r'\{(\w+)\}'),
      (m) => values[m[1]] ?? '',
    );
  }
}

/// "2026-12-21" -> "21/12" (dates in notification texts).
String _dayMonth(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? iso : '${d.day}/${d.month}';
}

abstract class NotificationRepository {
  /// Newest first.
  Future<List<AppNotification>> list(Profile me);
  Future<void> markAllRead(Profile me);

  Future<int> unreadCount(Profile me) async =>
      (await list(me)).where((n) => n.unread).length;
}

/// Demo: a few sample notifications that fit the user's role.
class DemoNotificationRepository extends NotificationRepository {
  final Map<String, List<AppNotification>> _byUser = {};
  final List<(AppNotification, Set<UserRole>)> _broadcasts = [];
  int _nextBroadcast = 1;

  /// Demo admin announcement: shows for every user with one of [to]
  /// (empty = everyone).
  void broadcast(String message, Set<UserRole> to) => _broadcasts.add((
    AppNotification(
      id: 'b${_nextBroadcast++}',
      kind: 'announcement',
      data: {
        'texts': {'en': message},
      },
      createdAt: DateTime.now(),
    ),
    to,
  ));

  List<AppNotification> _seed(Profile me) {
    final now = DateTime.now();
    AppNotification n(
      int i,
      String kind,
      Map<String, dynamic> data,
      int minsAgo,
    ) => AppNotification(
      id: '${me.id}-$i',
      kind: kind,
      data: data,
      createdAt: now.subtract(Duration(minutes: minsAgo)),
    );
    return switch (me.role) {
      UserRole.planter => [
        n(1, 'quote_new', {
          'lot': 'EC-1001',
          'buyer': 'Spice Traders Kumily',
          'price': 2480,
        }, 12),
        n(2, 'worker_reply', {
          'name': 'Raju',
          'texts': {
            'ml': 'ജോലി ചെയ്തു',
            'ta': 'வேலை முடிந்தது',
            'hi': 'काम हो गया',
            'en': 'Work done',
          },
        }, 45),
        n(3, 'spray_alert', {}, 180),
        n(4, 'booking_closed', {
          'store': 'Kumily Agro Centre',
          'product': 'Akomin',
          'amount': 1250,
        }, 60 * 26),
      ],
      UserRole.buyer => [
        n(1, 'quote_accepted', {
          'lot': 'EC-1002',
          'planter': 'Joseph',
          'price': 2510,
        }, 20),
        n(2, 'lot_new', {'lot': 'EC-1003', 'place': 'Vandanmedu'}, 90),
      ],
      UserRole.b2b => [
        n(1, 'lot_new', {'lot': 'EC-2001', 'place': 'Bodinayakanur'}, 30),
      ],
      UserRole.officer => [
        n(1, 'case_new', {'name': 'Joseph Mathew'}, 30),
      ],
      UserRole.storeOwner => [
        n(1, 'booking_new', {
          'planter': 'Joseph',
          'product': 'Akomin',
          'qty': 2,
        }, 15),
      ],
      UserRole.advisor => [
        n(1, 'case_new', {'name': 'Joseph Mathew'}, 30),
      ],
      UserRole.admin => [
        n(1, 'store_new', {'store': 'Nedumkandam Agri Stores'}, 40),
      ],
      UserRole.dryer => [
        n(1, 'dryer_slot_new', {'name': 'Joseph', 'kg': 400}, 20),
      ],
      UserRole.worker => [
        n(1, 'task_new', {
          'name': 'Joseph',
          'texts': {
            'ml': 'ബ്ലോക്ക് A-യിൽ കള പറിക്കുക',
            'ta': 'பிளாக் A-வில் களை எடுக்கவும்',
            'hi': 'ब्लॉक A में निराई करें',
            'en': 'Weed in Block A',
          },
        }, 10),
      ],
    };
  }

  @override
  Future<List<AppNotification>> list(Profile me) async {
    final own = _byUser.putIfAbsent(me.id, () => _seed(me));
    final seen = {for (final n in own) n.id};
    for (final (n, to) in _broadcasts) {
      if (!seen.contains(n.id) && (to.isEmpty || to.contains(me.role))) {
        own.insert(0, n);
      }
    }
    return List.of(own);
  }

  @override
  Future<void> markAllRead(Profile me) async {
    final now = DateTime.now();
    _byUser[me.id] = [
      for (final n in await list(me))
        AppNotification(
          id: n.id,
          kind: n.kind,
          data: n.data,
          createdAt: n.createdAt,
          readAt: n.readAt ?? now,
        ),
    ];
  }
}

/// Reads `notifications`, filled by database triggers (migration 0006).
class SupabaseNotificationRepository extends NotificationRepository {
  SupabaseNotificationRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<AppNotification>> list(Profile me) async {
    final rows = await _db
        .from('notifications')
        .select()
        .eq('user_id', me.id)
        .order('created_at', ascending: false)
        .limit(50);
    return [for (final r in rows) AppNotification.fromRow(r)];
  }

  @override
  Future<void> markAllRead(Profile me) => _db
      .from('notifications')
      .update({'read_at': DateTime.now().toUtc().toIso8601String()})
      .eq('user_id', me.id)
      .isFilter('read_at', null);
}
