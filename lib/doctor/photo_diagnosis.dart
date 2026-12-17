import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';
import '../l10n/strings.dart';
import 'diseases.dart';
import 'photo_views.dart';

export 'photo_views.dart';

enum Confidence { high, medium, low }

class DiagnosisMatch {
  const DiagnosisMatch(this.disease, this.confidence, this.reason);
  final Disease disease;
  final Confidence confidence;
  final String reason;
}

class PhotoDiagnosis {
  const PhotoDiagnosis({
    required this.isPlant,
    required this.matches,
    required this.advice,
    this.photoRequests = const [],
    this.sample = false,
  });
  final bool isPlant;
  final List<DiagnosisMatch> matches;
  final String advice;

  /// Extra photos the AI needs to tell the likely problems apart. Empty when
  /// it is sure enough, or after the extra photos were already sent.
  final List<PhotoRequest> photoRequests;

  bool get needsMorePhotos => isPlant && photoRequests.isNotEmpty;

  /// True for demo results that did not come from the AI model.
  final bool sample;

  /// Parses the `diagnose` function's JSON, keeping only known disease ids.
  factory PhotoDiagnosis.fromJson(Map<String, dynamic> j) => PhotoDiagnosis(
    isPlant: j['is_plant'] as bool? ?? true,
    advice: j['advice'] as String? ?? '',
    matches: [
      for (final m in (j['matches'] as List? ?? const []))
        if (diseaseById((m as Map)['disease_id'] as String?) case final d?)
          DiagnosisMatch(
            d,
            Confidence.values.asNameMap()[m['confidence']] ?? Confidence.low,
            m['reason'] as String? ?? '',
          ),
    ],
    photoRequests: [
      for (final r in (j['photo_requests'] as List? ?? const []))
        if (photoViewByName((r as Map)['view'] as String?) case final v?)
          PhotoRequest(v, r['why'] as String? ?? ''),
    ].take(3).toList(),
  );
}

Disease? diseaseById(String? id) {
  for (final d in diseases) {
    if (d.id == id) return d;
  }
  return null;
}

/// Candidate list sent to the model: the app's own disease guide for the crop.
List<Map<String, String>> diagnosisCandidates(Crop crop) => [
  for (final d in diseases.where((d) => d.crop == crop))
    {
      'id': d.id,
      'name': d.name[AppLang.en]!,
      'signs': d.signs[AppLang.en]!,
      'look_at': viewsFor(d).map((v) => v.name).join(', '),
    },
];

/// The farmer's photos for one check: the first ones, plus any extra views
/// the AI asked for (sent with their view name so the AI knows what it sees).
class DiagnosisPhotos {
  const DiagnosisPhotos(this.first, [this.extra = const {}]);
  final List<Uint8List> first;
  final Map<PhotoView, Uint8List> extra;

  /// True once extra photos are in: the AI must give its final answer.
  bool get isFollowUp => extra.isNotEmpty;
}

abstract class DiagnosisService {
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required DiagnosisPhotos photos,
    required AppLang lang,
  });

  /// Photo checks left today, or null when unknown (offline).
  Future<ScanQuota?> quota();
}

/// Daily AI photo check allowance: free 1, trial or paid plan 4.
class ScanQuota {
  const ScanQuota({required this.limit, required this.left});
  final int limit;
  final int left;

  factory ScanQuota.fromJson(Map<String, dynamic> j) => ScanQuota(
    limit: (j['limit'] as num?)?.toInt() ?? 1,
    left: (j['left'] as num?)?.toInt() ?? 0,
  );
}

/// Today's photo checks are used up.
class ScanLimitException implements Exception {
  const ScanLimitException(this.limit);
  final int limit;
}

/// Demo: no AI call. Returns the guide's likely problems for the chosen part,
/// marked as a sample so nobody mistakes it for a real diagnosis.
class DemoDiagnosisService implements DiagnosisService {
  DemoDiagnosisService({this.dailyLimit = 4});

  /// Same rule as the server for a paid or trial planter.
  final int dailyLimit;
  int _used = 0;

  @override
  Future<ScanQuota?> quota() async =>
      ScanQuota(limit: dailyLimit, left: dailyLimit - _used);

  @override
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required DiagnosisPhotos photos,
    required AppLang lang,
  }) async {
    if (!photos.isFollowUp) {
      if (_used >= dailyLimit) throw ScanLimitException(dailyLimit);
      _used++;
    }
    final pool = diseases
        .where(
          (d) => d.crop == crop && (part == null || d.parts.contains(part)),
        )
        .take(2)
        .toList();
    // First check: unsure between two look-alikes, so ask for the photos
    // that separate them. After the extra photos: settle on the first one.
    final unsure = !photos.isFollowUp && pool.length > 1;
    return PhotoDiagnosis(
      isPlant: true,
      sample: true,
      advice: tr('ai.sampleAdvice', lang),
      matches: [
        for (final (i, d) in pool.indexed)
          DiagnosisMatch(
            d,
            i == 0
                ? (unsure ? Confidence.medium : Confidence.high)
                : Confidence.low,
            d.signs[lang] ?? d.signs[AppLang.en]!,
          ),
      ],
      photoRequests: unsure
          ? [
              for (final v in separatingViews(pool))
                PhotoRequest(v, tr('ai.sampleWhy', lang)),
            ]
          : const [],
    );
  }
}

/// Calls the `diagnose` Supabase Edge Function (Claude vision behind it).
class SupabaseDiagnosisService implements DiagnosisService {
  SupabaseDiagnosisService(this._db);
  final SupabaseClient _db;

  @override
  Future<ScanQuota?> quota() async {
    try {
      final r = await _db.rpc('scan_status');
      return ScanQuota.fromJson(Map<String, dynamic>.from(r as Map));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required DiagnosisPhotos photos,
    required AppLang lang,
  }) async {
    final FunctionResponse res;
    try {
      res = await _invoke(crop, part, photos, lang);
    } on FunctionException catch (e) {
      if (e.status == 429) {
        final d = e.details is Map ? e.details as Map : const {};
        throw ScanLimitException((d['limit'] as num?)?.toInt() ?? 1);
      }
      rethrow;
    }
    return PhotoDiagnosis.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<FunctionResponse> _invoke(
    Crop crop,
    PlantPart? part,
    DiagnosisPhotos photos,
    AppLang lang,
  ) async {
    return _db.functions.invoke(
      'diagnose',
      body: {
        'crop': crop.name,
        'part': part?.name,
        'lang': lang.code,
        'photos': [
          for (final p in photos.first.take(3)) {'data': base64Encode(p)},
          for (final e in photos.extra.entries.take(3))
            {'view': e.key.name, 'data': base64Encode(e.value)},
        ],
        'follow_up': photos.isFollowUp,
        'candidates': diagnosisCandidates(crop),
      },
    );
  }
}
