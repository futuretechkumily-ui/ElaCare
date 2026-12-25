import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';

/// DRAFT ratings, to be confirmed by an agronomist before the pilot.
/// Organic carbon, P and K bands follow the Kerala Agricultural University
/// style of rating (kg/ha for P and K); pH ranges are for cardamom and pepper.
enum Rating { low, medium, high }

enum PhBand { veryAcidic, acidic, good, high }

class SoilTest {
  const SoilTest({
    required this.id,
    required this.testedOn,
    required this.crop,
    required this.ph,
    this.organicCarbon,
    this.phosphorus,
    this.potassium,
    this.lab = '',
    this.farmId,
  });

  final String id;
  final DateTime testedOn;
  final Crop crop;
  final double ph;
  final double? organicCarbon; // %
  final double? phosphorus; // kg/ha
  final double? potassium; // kg/ha
  final String lab;

  /// The farm the soil came from; null for older tests.
  final String? farmId;

  SoilTest withFarm(String farmId) => SoilTest(
    id: id,
    testedOn: testedOn,
    crop: crop,
    ph: ph,
    organicCarbon: organicCarbon,
    phosphorus: phosphorus,
    potassium: potassium,
    lab: lab,
    farmId: farmId,
  );

  factory SoilTest.fromRow(Map<String, dynamic> r) => SoilTest(
    id: r['id'] as String,
    testedOn: DateTime.parse(r['tested_on'] as String),
    crop: Crop.values.byName(r['crop'] as String),
    ph: (r['ph'] as num).toDouble(),
    organicCarbon: (r['organic_carbon_pct'] as num?)?.toDouble(),
    phosphorus: (r['phosphorus_kg_ha'] as num?)?.toDouble(),
    potassium: (r['potassium_kg_ha'] as num?)?.toDouble(),
    lab: r['lab'] as String? ?? '',
    farmId: r['farm_id'] as String?,
  );
}

/// Lowest pH each crop is comfortable with; both prefer up to 6.5.
double minPh(Crop c) => c == Crop.cardamom ? 5.0 : 5.5;
const maxPh = 6.5;

PhBand phBand(double ph, Crop crop) {
  if (ph < 4.5) return PhBand.veryAcidic;
  if (ph < minPh(crop)) return PhBand.acidic;
  if (ph <= maxPh) return PhBand.good;
  return PhBand.high;
}

Rating _band(double v, double low, double high) =>
    v < low ? Rating.low : (v <= high ? Rating.medium : Rating.high);

Rating rateOrganicCarbon(double pct) => _band(pct, 0.75, 1.5);
Rating ratePhosphorus(double kgHa) => _band(kgHa, 10, 24);
Rating ratePotassium(double kgHa) => _band(kgHa, 115, 275);

/// One line of advice: a nutrient and the advice string key.
class SoilAdvice {
  const SoilAdvice(this.topic, this.key, this.urgent);
  final String topic; // 'ph', 'oc', 'p', 'k'
  final String key; // string table key
  final bool urgent;
}

List<SoilAdvice> soilAdvice(SoilTest t) => [
  switch (phBand(t.ph, t.crop)) {
    PhBand.veryAcidic => const SoilAdvice('ph', 'soil.adv.phVeryAcidic', true),
    PhBand.acidic => const SoilAdvice('ph', 'soil.adv.phAcidic', true),
    PhBand.good => const SoilAdvice('ph', 'soil.adv.phGood', false),
    PhBand.high => const SoilAdvice('ph', 'soil.adv.phHigh', false),
  },
  if (t.organicCarbon case final oc?)
    SoilAdvice(
      'oc',
      'soil.adv.oc.${rateOrganicCarbon(oc).name}',
      rateOrganicCarbon(oc) == Rating.low,
    ),
  if (t.phosphorus case final p?)
    SoilAdvice(
      'p',
      'soil.adv.p.${ratePhosphorus(p).name}',
      ratePhosphorus(p) == Rating.low,
    ),
  if (t.potassium case final k?)
    SoilAdvice(
      'k',
      'soil.adv.k.${ratePotassium(k).name}',
      ratePotassium(k) == Rating.low,
    ),
];

abstract class SoilRepository {
  /// Newest first.
  Future<List<SoilTest>> list(String planterId);
  Future<void> add(String planterId, SoilTest test);

  /// Says which farm an older test belongs to.
  Future<void> setFarm(String planterId, SoilTest test, String farmId);
}

class DemoSoilRepository implements SoilRepository {
  final Map<String, List<SoilTest>> _by = {};
  int _n = 1;

  @override
  Future<List<SoilTest>> list(String planterId) async => List.of(
    _by.putIfAbsent(
      planterId,
      () => [
        SoilTest(
          id: 'seed',
          testedOn: DateTime(2026, 4, 18),
          crop: Crop.cardamom,
          ph: 4.8,
          organicCarbon: 1.9,
          phosphorus: 8,
          potassium: 140,
          lab: 'Sample report',
        ),
      ],
    ),
  )..sort((a, b) => b.testedOn.compareTo(a.testedOn));

  @override
  Future<void> add(String planterId, SoilTest t) async {
    await list(planterId);
    _by[planterId]!.add(
      SoilTest(
        id: 's${_n++}',
        testedOn: t.testedOn,
        crop: t.crop,
        ph: t.ph,
        organicCarbon: t.organicCarbon,
        phosphorus: t.phosphorus,
        potassium: t.potassium,
        lab: t.lab,
        farmId: t.farmId,
      ),
    );
  }

  @override
  Future<void> setFarm(String planterId, SoilTest t, String farmId) async {
    final all = _by[planterId] ?? [];
    final i = all.indexWhere((x) => x.id == t.id);
    if (i >= 0) all[i] = t.withFarm(farmId);
  }
}

class SupabaseSoilRepository implements SoilRepository {
  SupabaseSoilRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<SoilTest>> list(String planterId) async {
    final rows = await _db
        .from('soil_tests')
        .select()
        .eq('planter_id', planterId)
        .order('tested_on', ascending: false);
    return [for (final r in rows) SoilTest.fromRow(r)];
  }

  @override
  Future<void> add(String planterId, SoilTest t) =>
      _db.from('soil_tests').insert({
        'planter_id': planterId,
        'tested_on': t.testedOn.toIso8601String().substring(0, 10),
        'crop': t.crop.name,
        'ph': t.ph,
        'organic_carbon_pct': t.organicCarbon,
        'phosphorus_kg_ha': t.phosphorus,
        'potassium_kg_ha': t.potassium,
        'lab': t.lab,
        'farm_id': t.farmId,
      });

  @override
  Future<void> setFarm(String planterId, SoilTest t, String farmId) =>
      _db.from('soil_tests').update({'farm_id': farmId}).eq('id', t.id);
}

/// Lime per plant from the soil pH, from the agri expert's rule (DRAFT):
/// around pH 5, 150 g per plant (400 plants → 60 kg). Other pH bands are
/// to be added by the expert; until then the app gives no figure for them.
class LimePlan {
  const LimePlan({required this.gramsPerPlant, required this.plants});
  final int gramsPerPlant;
  final int plants;

  double get totalKg => gramsPerPlant * plants / 1000;

  /// Below pH 4.5 the expert's amount is likely higher; flag it.
  static bool moreLikelyNeeded(double ph) => ph < 4.5;
}

/// Grams of lime per plant for [ph], or null when the expert has not
/// given a figure for that pH yet.
int? limeGramsPerPlant(double ph) => ph <= 5.2 ? 150 : null;

/// Date to have lime in by: after the summer rains, before the monsoon.
DateTime limeDeadline(int year) => DateTime(year, 5, 15);
