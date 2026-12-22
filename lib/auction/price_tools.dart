import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';
import '../services/auth_service.dart';

/// "Tell me when the auction average goes above / below" (migration 0043).
class PriceAlert {
  const PriceAlert({
    required this.id,
    required this.crop,
    this.above,
    this.below,
    this.active = true,
  });
  final String id;
  final Crop crop;
  final double? above;
  final double? below;
  final bool active;

  /// Same test as the database trigger.
  bool firesAt(double price) =>
      (above != null && price >= above!) || (below != null && price <= below!);
}

/// Most alerts one person may keep.
const maxPriceAlerts = 5;

/// A coming auction (admin enters it from the Spices Board list).
class AuctionSlot {
  const AuctionSlot({
    required this.id,
    required this.day,
    required this.place,
    required this.auctioneer,
    this.starts,
    this.note,
  });
  final String id;
  final DateTime day;
  final String place;
  final String auctioneer;

  /// e.g. "10:00 AM".
  final String? starts;
  final String? note;
}

/// Chart periods on the price screen; days of history to show.
enum PriceRange { d7, d14, m1, m3, all }

extension PriceRangeX on PriceRange {
  /// Calendar days covered (null = everything).
  int? get days => switch (this) {
    PriceRange.d7 => 7,
    PriceRange.d14 => 14,
    PriceRange.m1 => 30,
    PriceRange.m3 => 91,
    PriceRange.all => null,
  };

  String get label => switch (this) {
    PriceRange.d7 => '7D',
    PriceRange.d14 => '14D',
    PriceRange.m1 => '1M',
    PriceRange.m3 => '3M',
    PriceRange.all => 'ALL',
  };
}

abstract class PriceToolsRepository {
  Future<List<PriceAlert>> alerts(Profile me);

  /// Throws StateError('alert_limit') past [maxPriceAlerts].
  Future<void> addAlert(Profile me, Crop crop, {double? above, double? below});
  Future<void> setAlertActive(PriceAlert a, bool active);
  Future<void> deleteAlert(PriceAlert a);

  /// Auctions from [from] on, soonest first.
  Future<List<AuctionSlot>> schedule(DateTime from);
  Future<void> addSlot(AuctionSlot s);
  Future<void> deleteSlot(AuctionSlot s);
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class DemoPriceToolsRepository implements PriceToolsRepository {
  DemoPriceToolsRepository({DateTime? today, bool seed = true}) {
    if (!seed) return;
    final t = today ?? DateTime.now();
    final d = DateTime(t.year, t.month, t.day);
    _slots.addAll([
      AuctionSlot(
        id: 's1',
        day: d.add(const Duration(days: 1)),
        place: 'Puttady',
        auctioneer: 'CPMCS Kumily',
        starts: '10:00 AM',
      ),
      AuctionSlot(
        id: 's2',
        day: d.add(const Duration(days: 1)),
        place: 'Bodinayakanur',
        auctioneer: 'Green House Cardamom',
        starts: '2:00 PM',
      ),
    ]);
  }

  final Map<String, List<PriceAlert>> _alerts = {};
  final List<AuctionSlot> _slots = [];
  int _next = 10; // above the seeded s1, s2

  @override
  Future<List<PriceAlert>> alerts(Profile me) async =>
      List.of(_alerts[me.id] ?? []);

  @override
  Future<void> addAlert(
    Profile me,
    Crop crop, {
    double? above,
    double? below,
  }) async {
    if (above == null && below == null) throw ArgumentError('empty alert');
    final list = _alerts.putIfAbsent(me.id, () => []);
    if (list.length >= maxPriceAlerts) throw StateError('alert_limit');
    list.add(
      PriceAlert(id: 'a${_next++}', crop: crop, above: above, below: below),
    );
  }

  @override
  Future<void> setAlertActive(PriceAlert a, bool active) async {
    for (final list in _alerts.values) {
      final i = list.indexWhere((x) => x.id == a.id);
      if (i >= 0) {
        list[i] = PriceAlert(
          id: a.id,
          crop: a.crop,
          above: a.above,
          below: a.below,
          active: active,
        );
      }
    }
  }

  @override
  Future<void> deleteAlert(PriceAlert a) async {
    for (final list in _alerts.values) {
      list.removeWhere((x) => x.id == a.id);
    }
  }

  @override
  Future<List<AuctionSlot>> schedule(DateTime from) async {
    final d = DateTime(from.year, from.month, from.day);
    return [
      for (final s in _slots)
        if (!s.day.isBefore(d)) s,
    ]..sort((a, b) => a.day.compareTo(b.day));
  }

  @override
  Future<void> addSlot(AuctionSlot s) async => _slots.add(
    AuctionSlot(
      id: 's${_next++}',
      day: s.day,
      place: s.place,
      auctioneer: s.auctioneer,
      starts: s.starts,
      note: s.note,
    ),
  );

  @override
  Future<void> deleteSlot(AuctionSlot s) async =>
      _slots.removeWhere((x) => x.id == s.id);
}

class SupabasePriceToolsRepository implements PriceToolsRepository {
  SupabasePriceToolsRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<PriceAlert>> alerts(Profile me) async {
    final rows = await _db
        .from('price_alerts')
        .select()
        .eq('user_id', me.id)
        .order('created_at');
    return [
      for (final r in rows)
        PriceAlert(
          id: r['id'] as String,
          crop: Crop.values.asNameMap()[r['crop']] ?? Crop.cardamom,
          above: (r['above'] as num?)?.toDouble(),
          below: (r['below'] as num?)?.toDouble(),
          active: r['active'] as bool? ?? true,
        ),
    ];
  }

  @override
  Future<void> addAlert(
    Profile me,
    Crop crop, {
    double? above,
    double? below,
  }) async {
    try {
      await _db.from('price_alerts').insert({
        'user_id': me.id,
        'crop': crop.name,
        'above': above,
        'below': below,
      });
    } on PostgrestException catch (e) {
      if (e.message.contains('alert_limit')) throw StateError('alert_limit');
      rethrow;
    }
  }

  @override
  Future<void> setAlertActive(PriceAlert a, bool active) =>
      _db.from('price_alerts').update({'active': active}).eq('id', a.id);

  @override
  Future<void> deleteAlert(PriceAlert a) =>
      _db.from('price_alerts').delete().eq('id', a.id);

  @override
  Future<List<AuctionSlot>> schedule(DateTime from) async {
    final rows = await _db
        .from('auction_schedule')
        .select()
        .gte('day', _iso(from))
        .order('day')
        .limit(40);
    return [
      for (final r in rows)
        AuctionSlot(
          id: r['id'] as String,
          day: DateTime.parse(r['day'] as String),
          place: (r['place'] as String?) ?? '',
          auctioneer: (r['auctioneer'] as String?) ?? '',
          starts: r['starts'] as String?,
          note: r['note'] as String?,
        ),
    ];
  }

  @override
  Future<void> addSlot(AuctionSlot s) => _db.from('auction_schedule').insert({
    'day': _iso(s.day),
    'place': s.place.trim(),
    'auctioneer': s.auctioneer.trim(),
    'starts': (s.starts ?? '').trim().isEmpty ? null : s.starts!.trim(),
    'note': (s.note ?? '').trim().isEmpty ? null : s.note!.trim(),
  });

  @override
  Future<void> deleteSlot(AuctionSlot s) =>
      _db.from('auction_schedule').delete().eq('id', s.id);
}
