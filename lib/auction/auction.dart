import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';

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
  });

  final DateTime day;
  final Crop crop;
  final double avgPrice;
  final double? maxPrice;
  final int? lotsSold;
  final double? quantityKg;
  final String? source;

  factory AuctionPrice.fromRow(Map<String, dynamic> r) => AuctionPrice(
    day: DateTime.parse(r['day'] as String),
    crop: Crop.values.byName(r['crop'] as String),
    avgPrice: (r['avg_price'] as num).toDouble(),
    maxPrice: (r['max_price'] as num?)?.toDouble(),
    lotsSold: r['lots_sold'] as int?,
    quantityKg: (r['quantity_kg'] as num?)?.toDouble(),
    source: r['source'] as String?,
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
}

Map<String, Object?> auctionRow(AuctionPrice p) => {
  'day': p.day.toIso8601String().substring(0, 10),
  'crop': p.crop.name,
  'avg_price': p.avgPrice,
  'max_price': p.maxPrice,
  'lots_sold': p.lotsSold,
  'quantity_kg': p.quantityKg,
  'source': p.source,
};

/// Sample prices for demos. Clearly labelled as sample in the UI.
class DemoAuctionRepository implements AuctionRepository {
  DemoAuctionRepository({DateTime? today}) : _today = today ?? DateTime.now();
  final DateTime _today;

  /// Prices the demo admin typed in, by crop and day.
  final Map<(Crop, DateTime), AuctionPrice> _entered = {};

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
      out.add(
        AuctionPrice(
          day: day,
          crop: crop,
          avgPrice: price.roundToDouble(),
          maxPrice: (price * (crop == Crop.cardamom ? 1.18 : 1.06))
              .roundToDouble(),
          lotsSold: crop == Crop.cardamom ? 180 + rnd.nextInt(90) : null,
          quantityKg: crop == Crop.cardamom
              ? (38000 + rnd.nextInt(30000)).toDouble()
              : (8000 + rnd.nextInt(6000)).toDouble(),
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
}
