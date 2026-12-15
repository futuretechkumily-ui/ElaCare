import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../guide/farm_guide.dart';
import '../l10n/strings.dart';
import '../offline/offline.dart';

/// An advisor's or admin's correction to one disease entry. Any field left
/// null keeps the built-in content.
class DiseaseOverride {
  const DiseaseOverride({
    required this.id,
    this.signs,
    this.action,
    this.chemicals,
    this.months,
    this.checked = false,
    this.by,
    this.at,
  });
  final String id;

  /// Text per language; languages the advisor did not write are left out.
  final Map<AppLang, String>? signs;
  final Map<AppLang, String>? action;
  final List<String>? chemicals;
  final List<int>? months;

  /// Advisor confirmed this entry.
  final bool checked;
  final String? by;
  final DateTime? at;

  Map<String, Object?> toJson() => {
    if (signs != null)
      'signs': {for (final e in signs!.entries) e.key.code: e.value},
    if (action != null)
      'action': {for (final e in action!.entries) e.key.code: e.value},
    'chemicals': ?chemicals,
    'months': ?months,
    'checked': checked,
    'by': ?by,
    if (at != null) 'at': at!.toIso8601String(),
  };

  static Map<AppLang, String>? _langs(Object? o) {
    if (o is! Map) return null;
    final m = <AppLang, String>{
      for (final l in AppLang.values)
        if ((o[l.code] as String?)?.trim().isNotEmpty ?? false)
          l: (o[l.code] as String).trim(),
    };
    return m.isEmpty ? null : m;
  }

  factory DiseaseOverride.fromJson(String id, Map<String, dynamic> j) =>
      DiseaseOverride(
        id: id,
        signs: _langs(j['signs']),
        action: _langs(j['action']),
        chemicals: (j['chemicals'] as List?)?.cast<String>(),
        months: (j['months'] as List?)?.map((e) => (e as num).toInt()).toList(),
        checked: j['checked'] as bool? ?? false,
        by: j['by'] as String?,
        at: DateTime.tryParse(j['at'] as String? ?? ''),
      );
}

/// Correction to one Plant Protection Code product.
class ProductOverride {
  const ProductOverride({
    required this.id,
    this.dose,
    this.waitDays,
    this.registered,
    this.by,
    this.at,
  });
  final String id;
  final Dose? dose;
  final int? waitDays;
  final bool? registered;
  final String? by;
  final DateTime? at;

  Map<String, Object?> toJson() => {
    if (dose != null) 'dose': {'amount': dose!.amount, 'unit': dose!.unit},
    'wait_days': ?waitDays,
    'registered': ?registered,
    'by': ?by,
    if (at != null) 'at': at!.toIso8601String(),
  };

  factory ProductOverride.fromJson(String id, Map<String, dynamic> j) {
    final d = j['dose'] as Map?;
    return ProductOverride(
      id: id,
      dose: d == null
          ? null
          : Dose.perLitre((d['amount'] as num).toDouble(), d['unit'] as String),
      waitDays: (j['wait_days'] as num?)?.toInt(),
      registered: j['registered'] as bool?,
      by: j['by'] as String?,
      at: DateTime.tryParse(j['at'] as String? ?? ''),
    );
  }
}

/// All corrections, applied on top of the built-in guide.
class GuideOverrides {
  GuideOverrides({
    Map<String, DiseaseOverride>? diseases,
    Map<String, ProductOverride>? products,
  }) : diseases = diseases ?? {},
       products = products ?? {};
  final Map<String, DiseaseOverride> diseases;
  final Map<String, ProductOverride> products;

  Map<String, Object?> toJson() => {
    'diseases': {for (final e in diseases.entries) e.key: e.value.toJson()},
    'products': {for (final e in products.entries) e.key: e.value.toJson()},
  };

  factory GuideOverrides.fromJson(Map<String, dynamic> j) => GuideOverrides(
    diseases: {
      for (final e in ((j['diseases'] as Map?) ?? {}).entries)
        e.key as String: DiseaseOverride.fromJson(
          e.key as String,
          (e.value as Map).cast<String, dynamic>(),
        ),
    },
    products: {
      for (final e in ((j['products'] as Map?) ?? {}).entries)
        e.key as String: ProductOverride.fromJson(
          e.key as String,
          (e.value as Map).cast<String, dynamic>(),
        ),
    },
  );
}

/// The corrections in force. Read by `diseases` and `ppcProducts`.
GuideOverrides activeOverrides = GuideOverrides();

abstract class GuideRepository {
  /// Loads the corrections and makes them active.
  Future<GuideOverrides> load();
  Future<void> saveDisease(DiseaseOverride o);
  Future<void> saveProduct(ProductOverride o);
}

class DemoGuideRepository implements GuideRepository {
  final data = GuideOverrides();

  @override
  Future<GuideOverrides> load() async => activeOverrides = data;

  @override
  Future<void> saveDisease(DiseaseOverride o) async {
    data.diseases[o.id] = o;
    activeOverrides = data;
  }

  @override
  Future<void> saveProduct(ProductOverride o) async {
    data.products[o.id] = o;
    activeOverrides = data;
  }
}

/// Table `guide_overrides` (migration 0017); staff write, everyone reads.
class SupabaseGuideRepository implements GuideRepository {
  SupabaseGuideRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<GuideOverrides> load() async {
    final rows = await _db.from('guide_overrides').select('kind, id, data');
    final g = GuideOverrides();
    for (final r in rows) {
      final id = r['id'] as String;
      final data = (r['data'] as Map).cast<String, dynamic>();
      if (r['kind'] == 'disease') {
        g.diseases[id] = DiseaseOverride.fromJson(id, data);
      } else if (r['kind'] == 'product') {
        g.products[id] = ProductOverride.fromJson(id, data);
      }
    }
    return activeOverrides = g;
  }

  Future<void> _save(String kind, String id, Map<String, Object?> data) => _db
      .from('guide_overrides')
      .upsert({'kind': kind, 'id': id, 'data': data});

  @override
  Future<void> saveDisease(DiseaseOverride o) async {
    await _save('disease', o.id, o.toJson());
    activeOverrides.diseases[o.id] = o;
  }

  @override
  Future<void> saveProduct(ProductOverride o) async {
    await _save('product', o.id, o.toJson());
    activeOverrides.products[o.id] = o;
  }
}

/// Keeps the last corrections on the phone so the guide is right offline.
class CachedGuideRepository implements GuideRepository {
  CachedGuideRepository(this.inner, this.store);
  final GuideRepository inner;
  final KeyValueStore store;
  static const _key = 'guide_overrides';

  @override
  Future<GuideOverrides> load() async {
    try {
      final g = await inner.load();
      await store.write(_key, jsonEncode(g.toJson()));
      return g;
    } catch (_) {
      final raw = await store.read(_key);
      if (raw == null) return activeOverrides;
      return activeOverrides = GuideOverrides.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    }
  }

  @override
  Future<void> saveDisease(DiseaseOverride o) async {
    await inner.saveDisease(o);
    await store.write(_key, jsonEncode(activeOverrides.toJson()));
  }

  @override
  Future<void> saveProduct(ProductOverride o) async {
    await inner.saveProduct(o);
    await store.write(_key, jsonEncode(activeOverrides.toJson()));
  }
}
