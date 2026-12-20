import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../state/user_role.dart';
import 'models.dart';

/// Cardamom lots and buyer quotes.
abstract class MarketRepository {
  Future<List<Lot>> myLots(String planterId);

  /// Open lots of one kind that the signed-in user may quote on.
  Future<List<Lot>> openLots({String kind = lotKindPlanter});
  Future<Lot> createLot(LotDraft draft, Profile planter);
  Future<List<Quote>> quotesForLot(String lotId);
  Future<Quote> submitQuote(QuoteDraft draft, Profile buyer);
  Future<List<Quote>> myQuotes(String buyerId);

  /// Accepts [quote]: the lot becomes sold and other pending quotes are rejected.
  Future<void> acceptQuote(Quote quote);

  /// Planter opens a lot again after it closed (by itself or by them).
  Future<void> reopenLot(Lot lot);
}

/// In-memory market with sample data so every role has something to show.
class DemoMarketRepository implements MarketRepository {
  DemoMarketRepository({DateTime Function()? clock, bool seed = true})
    : _now = clock ?? DateTime.now {
    if (seed) _seed();
  }

  final DateTime Function() _now;
  final List<Lot> _lots = [];
  final List<Quote> _quotes = [];
  int _nextCode = 1042;
  int _nextId = 1;

  String _id() => 'demo-${_nextId++}';

  void _seed() {
    final now = _now();
    _lots.addAll([
      Lot(
        id: _id(),
        code: 'EC-1038',
        planterId: 'demo-selvi',
        planterName: 'Selvi',
        place: 'Cumbummettu',
        quantityKg: 120,
        sizeGrade: '7–8 mm',
        colour: 'light_green',
        literWeight: 390,
        moisturePct: 11,
        status: LotStatus.open,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      Lot(
        id: _id(),
        code: 'EC-1039',
        planterId: 'demo-estate',
        planterName: 'Anakkara Estate',
        place: 'Anakkara',
        quantityKg: 600,
        sizeGrade: '8 mm bold',
        colour: 'dark_green',
        literWeight: 420,
        moisturePct: 9,
        askingPrice: 2450,
        status: LotStatus.open,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      // A dealer's lot for B2B buyers from other states.
      Lot(
        id: _id(),
        code: 'EC-2001',
        planterId: 'demo-dealer-bodi',
        planterName: 'Bodi Spices',
        place: 'Bodinayakanur',
        quantityKg: 1500,
        sizeGrade: '8 mm bold',
        colour: 'dark_green',
        literWeight: 430,
        moisturePct: 9,
        askingPrice: 2690,
        status: LotStatus.open,
        createdAt: now.subtract(const Duration(hours: 2)),
        kind: lotKindB2b,
      ),
    ]);
  }

  /// Adds sample buyer quotes to a planter's new lot so the demo shows the flow.
  void _addSampleQuotes(Lot lot) {
    final base = lot.askingPrice ?? 2350;
    final valid = _now().add(const Duration(hours: 8));
    final samples = lot.isB2b
        ? [
            ('Delhi Spice House', base + 25),
            ('Mumbai Masala Traders', base - 10),
          ]
        : [
            ('Malanadu Spices', base + 10),
            ('Bodi Cardamom Traders', base - 15),
            ('Puttady Green Gold', base - 40),
          ];
    for (final (name, price) in samples) {
      _quotes.add(
        Quote(
          id: _id(),
          lotId: lot.id,
          lotCode: lot.code,
          buyerId: 'demo-$name',
          buyerName: name,
          pricePerKg: price,
          quantityKg: lot.quantityKg,
          validUntil: valid,
          status: QuoteStatus.pending,
          pickupDate: _now().add(const Duration(days: 2)),
        ),
      );
    }
  }

  /// Same rule as the server job: open lots idle for 3 days close.
  void _autoClose() {
    final now = _now();
    for (var i = 0; i < _lots.length; i++) {
      final l = _lots[i];
      if (l.status == LotStatus.open && !now.isBefore(l.closesAt)) {
        _lots[i] = l.copyWith(status: LotStatus.withdrawn, autoClosed: true);
      }
    }
  }

  void _touch(String lotId) {
    final i = _lots.indexWhere((l) => l.id == lotId);
    if (i >= 0) _lots[i] = _lots[i].copyWith(lastActivityAt: _now());
  }

  @override
  Future<void> reopenLot(Lot lot) async {
    final i = _lots.indexWhere((l) => l.id == lot.id);
    if (i < 0) return;
    _lots[i] = _lots[i].copyWith(
      status: LotStatus.open,
      autoClosed: false,
      lastActivityAt: _now(),
    );
  }

  @override
  Future<List<Lot>> myLots(String planterId) async {
    _autoClose();
    return _lots.where((l) => l.planterId == planterId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<Lot>> openLots({String kind = lotKindPlanter}) async {
    _autoClose();
    return _lots
        .where((l) => l.status == LotStatus.open && l.kind == kind)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Lot> createLot(LotDraft d, Profile planter) async {
    final lot = Lot(
      id: _id(),
      code: 'EC-${_nextCode++}',
      planterId: planter.id,
      planterName: planter.name,
      place: d.place,
      quantityKg: d.quantityKg,
      sizeGrade: d.sizeGrade,
      colour: d.colour,
      literWeight: d.literWeight,
      moisturePct: d.moisturePct,
      askingPrice: d.askingPrice,
      photos: [for (final b in d.photos) LotPhoto(bytes: b)],
      status: LotStatus.open,
      createdAt: _now(),
      kind: d.kind,
      crop: d.crop,
    );
    _lots.add(lot);
    _addSampleQuotes(lot);
    return lot;
  }

  @override
  Future<List<Quote>> quotesForLot(String lotId) async =>
      _quotes.where((q) => q.lotId == lotId).toList()
        ..sort((a, b) => b.pricePerKg.compareTo(a.pricePerKg));

  @override
  Future<Quote> submitQuote(QuoteDraft d, Profile buyer) async {
    final lot = _lots.firstWhere((l) => l.id == d.lotId);
    if (lot.planterId == buyer.id) throw StateError('own_lot');
    if (lot.isB2b != (buyer.role == UserRole.b2b)) {
      throw StateError('wrong_market');
    }
    _quotes.removeWhere(
      (q) => q.lotId == d.lotId && q.buyerId == buyer.id,
    ); // one quote per buyer per lot
    final q = Quote(
      id: _id(),
      lotId: lot.id,
      lotCode: lot.code,
      buyerId: buyer.id,
      buyerName: buyer.name,
      pricePerKg: d.pricePerKg,
      quantityKg: d.quantityKg,
      pickupDate: d.pickupDate,
      validUntil: d.validUntil,
      status: QuoteStatus.pending,
      createdAt: DateTime.now(),
    );
    _quotes.add(q);
    _touch(lot.id);
    return q;
  }

  @override
  Future<List<Quote>> myQuotes(String buyerId) async => [
    for (final q in _quotes.reversed)
      if (q.buyerId == buyerId) q.copyWith(outcome: _outcome(q.lotId)),
  ];

  LotOutcome? _outcome(String lotId) {
    final lot = _lots.where((l) => l.id == lotId).firstOrNull;
    if (lot == null) return null;
    final won = _quotes
        .where((q) => q.lotId == lotId && q.status == QuoteStatus.accepted)
        .firstOrNull;
    return LotOutcome(
      status: lot.status,
      sizeGrade: lot.sizeGrade,
      quantityKg: lot.quantityKg,
      soldPrice: lot.status == LotStatus.sold ? won?.pricePerKg : null,
      soldAt: lot.status == LotStatus.sold ? _soldAt[lotId] : null,
    );
  }

  final Map<String, DateTime> _soldAt = {};

  @override
  Future<void> acceptQuote(Quote quote) async {
    for (var i = 0; i < _quotes.length; i++) {
      final q = _quotes[i];
      if (q.id == quote.id) {
        _quotes[i] = q.copyWith(status: QuoteStatus.accepted);
      } else if (q.lotId == quote.lotId && q.status == QuoteStatus.pending) {
        _quotes[i] = q.copyWith(status: QuoteStatus.rejected);
      }
    }
    final li = _lots.indexWhere((l) => l.id == quote.lotId);
    if (li >= 0) _lots[li] = _lots[li].copyWith(status: LotStatus.sold);
    _soldAt[quote.lotId] = DateTime.now();
  }
}

/// Supabase-backed market. Tables and rules: supabase/migrations.
class SupabaseMarketRepository implements MarketRepository {
  SupabaseMarketRepository(this._db);
  final SupabaseClient _db;

  static const _bucket = 'lot-photos';

  Lot _lot(Map<String, dynamic> r) => Lot(
    id: r['id'] as String,
    code: r['code'] as String,
    planterId: r['planter_id'] as String,
    planterName: (r['planter_name'] as String?) ?? '',
    place: (r['place'] as String?) ?? '',
    quantityKg: (r['quantity_kg'] as num).toDouble(),
    sizeGrade: (r['size_grade'] as String?) ?? '',
    colour: (r['colour'] as String?) ?? 'mixed',
    literWeight: r['liter_weight_gpl'] as int?,
    moisturePct: (r['moisture_pct'] as num?)?.toDouble(),
    askingPrice: (r['asking_price'] as num?)?.toDouble(),
    photos: [
      for (final u in (r['photos'] as List? ?? const []))
        LotPhoto(url: u as String),
    ],
    status: LotStatus.values.byName(r['status'] as String),
    createdAt: DateTime.parse(r['created_at'] as String),
    lastActivityAt: r['last_activity_at'] == null
        ? null
        : DateTime.parse(r['last_activity_at'] as String),
    autoClosed: r['auto_closed'] as bool? ?? false,
    kind: (r['kind'] as String?) ?? lotKindPlanter,
    crop: (r['crop'] as String?) ?? lotCropCardamom,
  );

  @override
  Future<void> reopenLot(Lot lot) =>
      _db.from('lots').update({'status': 'open'}).eq('id', lot.id);

  Quote _quote(Map<String, dynamic> r) => Quote(
    id: r['id'] as String,
    lotId: r['lot_id'] as String,
    lotCode: ((r['lots'] as Map?)?['code'] as String?) ?? '',
    buyerId: r['buyer_id'] as String,
    buyerName: (r['buyer_name'] as String?) ?? '',
    pricePerKg: (r['price_per_kg'] as num).toDouble(),
    quantityKg: (r['quantity_kg'] as num).toDouble(),
    pickupDate: r['pickup_date'] == null
        ? null
        : DateTime.parse(r['pickup_date'] as String),
    validUntil: DateTime.parse(r['valid_until'] as String),
    status: QuoteStatus.values.byName(r['status'] as String),
    createdAt: r['created_at'] == null
        ? null
        : DateTime.parse(r['created_at'] as String),
  );

  @override
  Future<List<Lot>> myLots(String planterId) async {
    final rows = await _db
        .from('lots')
        .select()
        .eq('planter_id', planterId)
        .order('created_at', ascending: false);
    return rows.map(_lot).toList();
  }

  @override
  Future<List<Lot>> openLots({String kind = lotKindPlanter}) async {
    final rows = await _db
        .from('lots')
        .select()
        .eq('status', 'open')
        .eq('kind', kind)
        .order('created_at', ascending: false);
    return rows.map(_lot).toList();
  }

  Future<String> _upload(String userId, Uint8List bytes, int i) async {
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
    await _db.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return _db.storage.from(_bucket).getPublicUrl(path);
  }

  @override
  Future<Lot> createLot(LotDraft d, Profile planter) async {
    final urls = <String>[];
    for (var i = 0; i < d.photos.length; i++) {
      urls.add(await _upload(planter.id, d.photos[i], i));
    }
    final row = await _db
        .from('lots')
        .insert({
          'planter_id': planter.id,
          'planter_name': planter.name,
          'place': d.place,
          'quantity_kg': d.quantityKg,
          'size_grade': d.sizeGrade,
          'colour': d.colour,
          'liter_weight_gpl': d.literWeight,
          'moisture_pct': d.moisturePct,
          'asking_price': d.askingPrice,
          'photos': urls,
          'kind': d.kind,
          'crop': d.crop,
        })
        .select()
        .single();
    return _lot(row);
  }

  @override
  Future<List<Quote>> quotesForLot(String lotId) async {
    final rows = await _db
        .from('quotes')
        .select('*, lots(code)')
        .eq('lot_id', lotId)
        .order('price_per_kg', ascending: false);
    return rows.map(_quote).toList();
  }

  @override
  Future<Quote> submitQuote(QuoteDraft d, Profile buyer) async {
    final row = await _db
        .from('quotes')
        .upsert({
          'lot_id': d.lotId,
          'buyer_id': buyer.id,
          'buyer_name': buyer.name,
          'price_per_kg': d.pricePerKg,
          'quantity_kg': d.quantityKg,
          'pickup_date': d.pickupDate.toIso8601String().substring(0, 10),
          'valid_until': d.validUntil.toUtc().toIso8601String(),
          'status': 'pending',
        }, onConflict: 'lot_id,buyer_id')
        .select('*, lots(code)')
        .single();
    return _quote(row);
  }

  @override
  Future<List<Quote>> myQuotes(String buyerId) async {
    final rows = await _db
        .from('quotes')
        .select('*, lots(code)')
        .eq('buyer_id', buyerId)
        .order('created_at', ascending: false);
    // Sold lots are hidden from buyers by RLS; quote_history() gives the code,
    // grade and accepted price for lots this buyer quoted on.
    final history = <String, Map<String, dynamic>>{};
    try {
      final h = await _db.rpc('quote_history') as List;
      for (final r in h.cast<Map<String, dynamic>>()) {
        history[r['quote_id'] as String] = r;
      }
    } catch (_) {}
    return [
      for (final row in rows)
        _withHistory(_quote(row), history[row['id'] as String]),
    ];
  }

  Quote _withHistory(Quote q, Map<String, dynamic>? h) {
    if (h == null) return q;
    return q.copyWith(
      lotCode: q.lotCode.isEmpty ? h['lot_code'] as String? : null,
      outcome: LotOutcome(
        status: LotStatus.values.byName(h['lot_status'] as String),
        sizeGrade: (h['size_grade'] as String?) ?? '',
        quantityKg: (h['lot_qty'] as num?)?.toDouble(),
        soldPrice: (h['sold_price'] as num?)?.toDouble(),
        soldAt: h['sold_at'] == null
            ? null
            : DateTime.parse(h['sold_at'] as String),
      ),
    );
  }

  @override
  Future<void> acceptQuote(Quote quote) async {
    // The quote_accepted trigger marks the lot sold and rejects other quotes.
    await _db.from('quotes').update({'status': 'accepted'}).eq('id', quote.id);
  }
}
