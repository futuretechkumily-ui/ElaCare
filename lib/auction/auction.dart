import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';

/// One auction (one auctioneer) on a day. Spices Board runs two
/// small-cardamom e-auctions most days.
class AuctionSession {
  const AuctionSession({
    required this.auctioneer,
    required this.lots,
    required this.soldKg,
    required this.maxPrice,
    required this.avgPrice,
    this.arrivedKg,
    this.minPrice,
  });

  final String auctioneer;
  final int lots;
  final double? arrivedKg;
  final double soldKg;
  final double maxPrice;
  final double? minPrice;
  final double avgPrice;

  factory AuctionSession.fromJson(Map<String, dynamic> j) => AuctionSession(
    auctioneer: j['auctioneer'] as String? ?? '',
    lots: (j['lots'] as num?)?.toInt() ?? 0,
    arrivedKg: (j['arrived_kg'] as num?)?.toDouble(),
    soldKg: (j['sold_kg'] as num).toDouble(),
    maxPrice: (j['max_price'] as num).toDouble(),
    minPrice: (j['min_price'] as num?)?.toDouble(),
    avgPrice: (j['avg_price'] as num).toDouble(),
  );

  Map<String, Object?> toJson() => {
    'auctioneer': auctioneer,
    'lots': lots,
    'arrived_kg': arrivedKg,
    'sold_kg': soldKg,
    'max_price': maxPrice,
    'min_price': minPrice,
    'avg_price': avgPrice,
  };
}

/// Day average weighted by kg sold in each auction.
double weightedAverage(List<AuctionSession> sessions) {
  final kg = sessions.fold<double>(0, (a, s) => a + s.soldKg);
  if (kg == 0) return 0;
  final value = sessions.fold<double>(0, (a, s) => a + s.avgPrice * s.soldKg);
  return (value / kg * 100).roundToDouble() / 100;
}

/// One day's auction result for a crop (₹ per kg).
class AuctionPrice {
  const AuctionPrice({
    required this.day,
    required this.crop,
    required this.avgPrice,
    this.maxPrice,
    this.lotsSold,
    this.quantityKg,
    this.source,
    this.sessions = const [],
  });

  final DateTime day;
  final Crop crop;
  final double avgPrice;
  final double? maxPrice;
  final int? lotsSold;
  final double? quantityKg;
  final String? source;

  /// Each auction of the day (empty when only the day total is known).
  final List<AuctionSession> sessions;

  factory AuctionPrice.fromRow(Map<String, dynamic> r) => AuctionPrice(
    day: DateTime.parse(r['day'] as String),
    crop: Crop.values.byName(r['crop'] as String),
    avgPrice: (r['avg_price'] as num).toDouble(),
    maxPrice: (r['max_price'] as num?)?.toDouble(),
    lotsSold: r['lots_sold'] as int?,
    quantityKg: (r['quantity_kg'] as num?)?.toDouble(),
    source: r['source'] as String?,
    sessions: [
      for (final j in (r['sessions'] as List?) ?? const [])
        AuctionSession.fromJson(Map<String, dynamic>.from(j as Map)),
    ],
  );
}

/// Change of the latest average against the previous day, in percent.
double? dayChangePercent(List<AuctionPrice> newestFirst) {
  if (newestFirst.length < 2) return null;
  final a = newestFirst[0].avgPrice, b = newestFirst[1].avgPrice;
  return b == 0 ? null : (a - b) / b * 100;
}

abstract class AuctionRepository {
  /// Most recent results for [crop], newest first.
  Future<List<AuctionPrice>> recent(Crop crop, {int days = 30});

  /// Admin enters or corrects one day's result (same day + crop replaces it).
  Future<void> save(AuctionPrice price);

  /// Admin: fetch today's prices from the Spices Board site now.
  /// False when the automatic import is not set up.
  Future<bool> importNow();
}

Map<String, Object?> auctionRow(AuctionPrice p) => {
  'day': p.day.toIso8601String().substring(0, 10),
  'crop': p.crop.name,
  'avg_price': p.avgPrice,
  'max_price': p.maxPrice,
  'lots_sold': p.lotsSold,
  'quantity_kg': p.quantityKg,
  'source': p.source,
  if (p.sessions.isNotEmpty)
    'sessions': [for (final s in p.sessions) s.toJson()],
};

/// Sample prices for demos. Clearly labelled as sample in the UI.
class DemoAuctionRepository implements AuctionRepository {
  DemoAuctionRepository({DateTime? today}) : _today = today ?? DateTime.now();
  final DateTime _today;

  /// Prices the demo admin typed in, by crop and day.
  final Map<(Crop, DateTime), AuctionPrice> _entered = {};

  @override
  Future<bool> importNow() async => false;

  @override
  Future<void> save(AuctionPrice price) async {
    final d = DateTime(price.day.year, price.day.month, price.day.day);
    _entered[(price.crop, d)] = price;
  }

  @override
  Future<List<AuctionPrice>> recent(Crop crop, {int days = 30}) async {
    final rnd = Random(crop.index + 7);
    final base = crop == Crop.cardamom ? 2600.0 : 745.0;
    final swing = crop == Crop.cardamom ? 45.0 : 9.0;
    var price = base;
    final out = <AuctionPrice>[];
    final start = DateTime(_today.year, _today.month, _today.day);
    for (var i = days - 1; i >= 0; i--) {
      final day = start.subtract(Duration(days: i));
      if (day.weekday == DateTime.sunday) continue;
      price += (rnd.nextDouble() - 0.45) * swing;
      if (crop == Crop.cardamom) {
        final sessions = [
          for (final (k, name) in _demoAuctioneers(day).indexed)
            AuctionSession(
              auctioneer: name,
              lots: 120 + rnd.nextInt(140),
              arrivedKg: (30000 + rnd.nextInt(40000)).toDouble() + 600,
              soldKg: (30000 + rnd.nextInt(40000)).toDouble(),
              maxPrice: (price * 1.18 + k * 40).roundToDouble(),
              minPrice: (price * 0.86).roundToDouble(),
              avgPrice: (price + (k == 0 ? -12 : 14)).roundToDouble(),
            ),
        ];
        out.add(
          AuctionPrice(
            day: day,
            crop: crop,
            avgPrice: weightedAverage(sessions),
            maxPrice: sessions.map((s) => s.maxPrice).reduce(max),
            lotsSold: sessions.fold<int>(0, (a, s) => a + s.lots),
            quantityKg: sessions.fold<double>(0, (a, s) => a + s.soldKg),
            source: 'sample',
            sessions: sessions,
          ),
        );
        continue;
      }
      out.add(
        AuctionPrice(
          day: day,
          crop: crop,
          avgPrice: price.roundToDouble(),
          maxPrice: (price * 1.06).roundToDouble(),
          quantityKg: (8000 + rnd.nextInt(6000)).toDouble(),
          source: 'sample',
        ),
      );
    }
    for (final e in _entered.entries.where((e) => e.key.$1 == crop)) {
      out.removeWhere((p) => p.day == e.key.$2);
      out.add(e.value);
    }
    out.sort((a, b) => a.day.compareTo(b.day));
    return out.reversed.toList();
  }
}

List<String> _demoAuctioneers(DateTime day) => day.day.isEven
    ? const ['Spice More Trading Co (sample)', 'CPMCS Kumily (sample)']
    : const ['KCPMC Thekkady (sample)', 'Green House Cardamom (sample)'];

/// Reads `auction_prices`, which an admin fills from the daily
/// Spices Board e-auction report.
class SupabaseAuctionRepository implements AuctionRepository {
  SupabaseAuctionRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<AuctionPrice>> recent(Crop crop, {int days = 30}) async {
    final rows = await _db
        .from('auction_prices')
        .select()
        .eq('crop', crop.name)
        .order('day', ascending: false)
        .limit(days);
    return [for (final r in rows) AuctionPrice.fromRow(r)];
  }

  @override
  Future<void> save(AuctionPrice price) =>
      _db.from('auction_prices').upsert(auctionRow(price));

  @override
  Future<bool> importNow() async =>
      (await _db.rpc('admin_import_auction')) == true;
}
