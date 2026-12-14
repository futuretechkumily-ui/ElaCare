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
}

/// Sample prices for demos. Clearly labelled as sample in the UI.
class DemoAuctionRepository implements AuctionRepository {
  DemoAuctionRepository({DateTime? today}) : _today = today ?? DateTime.now();
  final DateTime _today;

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
}
