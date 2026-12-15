import 'package:supabase_flutter/supabase_flutter.dart';

import 'crop_calendar.dart';
import 'places.dart';

class CropPlot {
  const CropPlot({required this.ageYears, required this.acres, this.plants});
  final int ageYears;
  final double acres;

  /// Number of plants (clumps), when the planter gave it.
  final int? plants;

  /// Plants given, else an estimate from acres (about 400 cardamom clumps
  /// an acre, per the agri expert).
  int get plantCount => plants ?? (acres * plantsPerAcre).round();
  static const plantsPerAcre = 400;
}

/// A planter's farm: where it is and what grows there.
class FarmProfile {
  const FarmProfile({required this.place, required this.crops});
  final Place place;
  final Map<Crop, CropPlot> crops;

  Map<Crop, int> get cropAges => {
    for (final e in crops.entries) e.key: e.value.ageYears,
  };
}

abstract class FarmRepository {
  Future<FarmProfile?> load(String ownerId);
  Future<void> save(String ownerId, FarmProfile farm);
}

class DemoFarmRepository implements FarmRepository {
  final Map<String, FarmProfile> _farms = {};

  @override
  Future<FarmProfile?> load(String ownerId) async => _farms[ownerId];

  @override
  Future<void> save(String ownerId, FarmProfile farm) async =>
      _farms[ownerId] = farm;
}

/// Stores the farm in `farms` and one row per crop in `plots`.
class SupabaseFarmRepository implements FarmRepository {
  SupabaseFarmRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<FarmProfile?> load(String ownerId) async {
    final farm = await _db
        .from('farms')
        .select('id, panchayat, plots(crop, planted_year, acres, plants)')
        .eq('owner_id', ownerId)
        .maybeSingle();
    if (farm == null) return null;
    final year = DateTime.now().year;
    final crops = <Crop, CropPlot>{};
    for (final p in (farm['plots'] as List).cast<Map<String, dynamic>>()) {
      crops[Crop.values.byName(p['crop'] as String)] = CropPlot(
        ageYears: year - ((p['planted_year'] as int?) ?? year),
        acres: ((p['acres'] as num?) ?? 0).toDouble(),
        plants: p['plants'] as int?,
      );
    }
    return FarmProfile(
      place: placeByName(farm['panchayat'] as String? ?? ''),
      crops: crops,
    );
  }

  @override
  Future<void> save(String ownerId, FarmProfile farm) async {
    final existing = await _db
        .from('farms')
        .select('id')
        .eq('owner_id', ownerId)
        .maybeSingle();
    final row = {
      'owner_id': ownerId,
      'name': farm.place.name,
      'panchayat': farm.place.name,
      'location': 'SRID=4326;POINT(${farm.place.lon} ${farm.place.lat})',
    };
    final String farmId;
    if (existing == null) {
      farmId =
          (await _db.from('farms').insert(row).select('id').single())['id']
              as String;
    } else {
      farmId = existing['id'] as String;
      await _db.from('farms').update(row).eq('id', farmId);
      await _db.from('plots').delete().eq('farm_id', farmId);
    }
    final year = DateTime.now().year;
    await _db.from('plots').insert([
      for (final e in farm.crops.entries)
        {
          'farm_id': farmId,
          'name': e.key.name,
          'crop': e.key.name,
          'planted_year': year - e.value.ageYears,
          'acres': e.value.acres,
          'plants': e.value.plants,
        },
    ]);
  }
}
