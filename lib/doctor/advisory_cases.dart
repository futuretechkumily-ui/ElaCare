import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';
import '../market/models.dart' show LotPhoto;
import 'diseases.dart';

enum CaseStatus { open, answered }

/// A planter's question to an agricultural advisor, with photos.
class AdvisoryCase {
  const AdvisoryCase({
    required this.id,
    required this.crop,
    required this.note,
    required this.status,
    required this.createdAt,
    this.part,
    this.photos = const [],
    this.reply,
  });
  final String id;
  final Crop crop;
  final PlantPart? part;
  final String note;
  final List<LotPhoto> photos;
  final CaseStatus status;
  final String? reply;
  final DateTime createdAt;
}

abstract class AdvisoryRepository {
  Future<AdvisoryCase> submit(
    String planterId,
    Crop crop,
    PlantPart? part,
    String note,
    List<Uint8List> photos,
  );
  Future<List<AdvisoryCase>> myCases(String planterId);
}

class DemoAdvisoryRepository implements AdvisoryRepository {
  final List<(String, AdvisoryCase)> _cases = [];
  int _next = 1;

  @override
  Future<AdvisoryCase> submit(
    String planterId,
    Crop crop,
    PlantPart? part,
    String note,
    List<Uint8List> photos,
  ) async {
    final c = AdvisoryCase(
      id: 'case${_next++}',
      crop: crop,
      part: part,
      note: note,
      status: CaseStatus.open,
      createdAt: DateTime.now(),
      photos: [for (final p in photos) LotPhoto(bytes: p)],
    );
    _cases.add((planterId, c));
    return c;
  }

  @override
  Future<List<AdvisoryCase>> myCases(String planterId) async => [
    for (final (owner, c) in _cases.reversed)
      if (owner == planterId) c,
  ];
}

/// Cases in `advisory_cases`; photos in the `case-photos` bucket.
/// Advisors answer from the Supabase dashboard until an advisor app exists.
class SupabaseAdvisoryRepository implements AdvisoryRepository {
  SupabaseAdvisoryRepository(this._db);
  final SupabaseClient _db;

  AdvisoryCase _case(Map<String, dynamic> r) => AdvisoryCase(
    id: r['id'] as String,
    crop: Crop.values.byName(r['crop'] as String),
    part: r['part'] == null
        ? null
        : PlantPart.values.byName(r['part'] as String),
    note: (r['note'] as String?) ?? '',
    photos: [
      for (final u in (r['photos'] as List? ?? const []))
        LotPhoto(url: u as String),
    ],
    status: CaseStatus.values.byName(r['status'] as String),
    reply: r['reply'] as String?,
    createdAt: DateTime.parse(r['created_at'] as String),
  );

  @override
  Future<AdvisoryCase> submit(
    String planterId,
    Crop crop,
    PlantPart? part,
    String note,
    List<Uint8List> photos,
  ) async {
    final urls = <String>[];
    for (var i = 0; i < photos.length; i++) {
      final path = '$planterId/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
      await _db.storage
          .from('case-photos')
          .uploadBinary(
            path,
            photos[i],
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      urls.add(_db.storage.from('case-photos').getPublicUrl(path));
    }
    final row = await _db
        .from('advisory_cases')
        .insert({
          'planter_id': planterId,
          'crop': crop.name,
          'part': part?.name,
          'note': note,
          'photos': urls,
        })
        .select()
        .single();
    return _case(row);
  }

  @override
  Future<List<AdvisoryCase>> myCases(String planterId) async =>
      (await _db
              .from('advisory_cases')
              .select()
              .eq('planter_id', planterId)
              .order('created_at', ascending: false))
          .map(_case)
          .toList();
}
