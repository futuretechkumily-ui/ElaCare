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

/// A planter's farm: where it is and what grows there. A planter can have
/// several farms in different places.
class FarmProfile {
  const FarmProfile({
    required this.place,
    required this.crops,
    this.id,
    this.name,
  });

  /// Null until saved.
  final String? id;

  /// Optional nickname, e.g. "Home estate".
  final String? name;

  /// Place or panchayat name, with the point picked on the map (or the
  /// town's point when no map point was picked).
  final Place place;
  final Map<Crop, CropPlot> crops;

  String get label => (name ?? '').trim().isEmpty
      ? place.name
      : '${name!.trim()} · ${place.name}';

  Map<Crop, int> get cropAges => {
    for (final e in crops.entries) e.key: e.value.ageYears,
  };

  FarmProfile withId(String id) =>
      FarmProfile(id: id, name: name, place: place, crops: crops);
}

abstract class FarmRepository {
  /// The farm the planter is looking at now (chosen on the farm list).
  String? activeId;

  /// All farms of [ownerId], oldest first.
  Future<List<FarmProfile>> list(String ownerId);

  /// Inserts (no id) or updates the farm; returns it with its id.
  Future<FarmProfile> save(String ownerId, FarmProfile farm);

  Future<void> delete(String ownerId, String farmId);

  /// The active farm, else the first one.
  Future<FarmProfile?> load(String ownerId) async {
    final all = await list(ownerId);
    if (all.isEmpty) return null;
    return all.firstWhere((f) => f.id == activeId, orElse: () => all.first);
  }
}

class DemoFarmRepository extends FarmRepository {
  final Map<String, List<FarmProfile>> _farms = {};
  int _next = 1;

  @override
  Future<List<FarmProfile>> list(String ownerId) async =>
      List.of(_farms[ownerId] ?? const []);

  @override
  Future<FarmProfile> save(String ownerId, FarmProfile farm) async {
    final all = _farms.putIfAbsent(ownerId, () => []);
    final saved = farm.withId(farm.id ?? 'demo-farm-${_next++}');
    final i = all.indexWhere((f) => f.id == saved.id);
    if (i < 0) {
      all.add(saved);
    } else {
      all[i] = saved;
    }
    return saved;
  }

  @override
  Future<void> delete(String ownerId, String farmId) async =>
      _farms[ownerId]?.removeWhere((f) => f.id == farmId);
}

/// Stores each farm in `farms` and one row per crop in `plots`.
class SupabaseFarmRepository extends FarmRepository {
  SupabaseFarmRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<FarmProfile>> list(String ownerId) async {
    final rows = await _db
        .from('farms')
        .select(
          'id, name, panchayat, lat, lon, '
          'plots(crop, planted_year, acres, plants)',
        )
        .eq('owner_id', ownerId)
        .order('created_at');
    final year = DateTime.now().year;
    return [
      for (final farm in rows.cast<Map<String, dynamic>>())
        FarmProfile(
          id: farm['id'] as String,
          name: farm['name'] == farm['panchayat']
              ? null
              : farm['name'] as String?,
          place: _place(farm),
          crops: {
            for (final p
                in (farm['plots'] as List).cast<Map<String, dynamic>>())
              Crop.values.byName(p['crop'] as String): CropPlot(
                ageYears: year - ((p['planted_year'] as int?) ?? year),
                acres: ((p['acres'] as num?) ?? 0).toDouble(),
                plants: p['plants'] as int?,
              ),
          },
        ),
    ];
  }

  static Place _place(Map<String, dynamic> farm) {
    final name = farm['panchayat'] as String? ?? '';
    final lat = (farm['lat'] as num?)?.toDouble();
    final lon = (farm['lon'] as num?)?.toDouble();
    if (lat == null || lon == null) return placeByName(name);
    return Place(name.isEmpty ? nearestPlace(lat, lon).name : name, lat, lon);
  }

  @override
  Future<FarmProfile> save(String ownerId, FarmProfile farm) async {
    final row = {
      'owner_id': ownerId,
      'name': (farm.name ?? '').trim().isEmpty
          ? farm.place.name
          : farm.name!.trim(),
      'panchayat': farm.place.name,
      'lat': farm.place.lat,
      'lon': farm.place.lon,
      'location': 'SRID=4326;POINT(${farm.place.lon} ${farm.place.lat})',
    };
    final String farmId;
    if (farm.id == null) {
      farmId =
          (await _db.from('farms').insert(row).select('id').single())['id']
              as String;
    } else {
      farmId = farm.id!;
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
    return farm.withId(farmId);
  }

  @override
  Future<void> delete(String ownerId, String farmId) =>
      _db.from('farms').delete().eq('id', farmId).eq('owner_id', ownerId);
}
