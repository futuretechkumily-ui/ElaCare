import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';
import '../l10n/strings.dart';
import 'diseases.dart';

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
    this.sample = false,
  });
  final bool isPlant;
  final List<DiagnosisMatch> matches;
  final String advice;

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
    {'id': d.id, 'name': d.name[AppLang.en]!, 'signs': d.signs[AppLang.en]!},
];

abstract class DiagnosisService {
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required List<Uint8List> photos,
    required AppLang lang,
  });
}

/// Demo: no AI call. Returns the guide's likely problems for the chosen part,
/// marked as a sample so nobody mistakes it for a real diagnosis.
class DemoDiagnosisService implements DiagnosisService {
  @override
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required List<Uint8List> photos,
    required AppLang lang,
  }) async {
    final pool = diseases
        .where(
          (d) => d.crop == crop && (part == null || d.parts.contains(part)),
        )
        .take(2)
        .toList();
    return PhotoDiagnosis(
      isPlant: true,
      sample: true,
      advice: tr('ai.sampleAdvice', lang),
      matches: [
        for (final (i, d) in pool.indexed)
          DiagnosisMatch(
            d,
            i == 0 ? Confidence.medium : Confidence.low,
            d.signs[lang] ?? d.signs[AppLang.en]!,
          ),
      ],
    );
  }
}

/// Calls the `diagnose` Supabase Edge Function (Claude vision behind it).
class SupabaseDiagnosisService implements DiagnosisService {
  SupabaseDiagnosisService(this._db);
  final SupabaseClient _db;

  @override
  Future<PhotoDiagnosis> diagnose({
    required Crop crop,
    PlantPart? part,
    required List<Uint8List> photos,
    required AppLang lang,
  }) async {
    final res = await _db.functions.invoke(
      'diagnose',
      body: {
        'crop': crop.name,
        'part': part?.name,
        'lang': lang.code,
        'images': [for (final p in photos.take(3)) base64Encode(p)],
        'candidates': diagnosisCandidates(crop),
      },
    );
    return PhotoDiagnosis.fromJson(Map<String, dynamic>.from(res.data as Map));
  }
}
