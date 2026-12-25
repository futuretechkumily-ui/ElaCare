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
    this.planterName,
    this.place,
    this.advisorName,
    this.answeredAt,
  });
  final String id;
  final Crop crop;
  final PlantPart? part;
  final String note;
  final List<LotPhoto> photos;
  final CaseStatus status;
  final String? reply;
  final DateTime createdAt;

  /// Shown to advisors in their inbox.
  final String? planterName;
  final String? place;
  final String? advisorName;
  final DateTime? answeredAt;

  AdvisoryCase answered(String text, String advisor, DateTime at) =>
      AdvisoryCase(
        id: id,
        crop: crop,
        part: part,
        note: note,
        photos: photos,
        status: CaseStatus.answered,
        createdAt: createdAt,
        reply: text,
        planterName: planterName,
        place: place,
        advisorName: advisor,
        answeredAt: at,
      );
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

  /// Advisor inbox: every planter's cases, oldest open first, or the
  /// answered ones newest first.
  Future<List<AdvisoryCase>> inbox({required bool answered});

  /// Advisor's reply; the planter gets a notification.
  Future<void> answer(String caseId, String reply, String advisorName);
}

class DemoAdvisoryRepository implements AdvisoryRepository {
  DemoAdvisoryRepository({bool samples = true}) {
    if (!samples) return;
    final now = DateTime.now();
    _cases.addAll([
      (
        'sample-1',
        AdvisoryCase(
          id: 'sample-1',
          crop: Crop.cardamom,
          part: PlantPart.leaf,
          note:
              'ഇലയുടെ അറ്റം ഉണങ്ങി മഞ്ഞളിക്കുന്നു. 2 ആഴ്ച മുമ്പ് COC അടിച്ചു.',
          status: CaseStatus.open,
          createdAt: now.subtract(const Duration(hours: 5)),
          planterName: 'Saly Thomas',
          place: 'Kumily',
        ),
      ),
      (
        'sample-2',
        AdvisoryCase(
          id: 'sample-2',
          crop: Crop.cardamom,
          part: PlantPart.capsule,
          note: 'Capsules have brown scab marks, about 20% of clumps.',
          status: CaseStatus.open,
          createdAt: now.subtract(const Duration(hours: 2)),
          planterName: 'Joseph Mathew',
          place: 'Vandanmedu',
        ),
      ),
    ]);
  }

  final List<(String, AdvisoryCase)> _cases = [];
  int _next = 1;

  /// Name shown to advisors for cases sent in the demo.
  String planterName = 'Demo planter';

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
      planterName: planterName,
    );
    _cases.add((planterId, c));
    return c;
  }

  @override
  Future<List<AdvisoryCase>> inbox({required bool answered}) async {
    final list = [
      for (final (_, c) in _cases)
        if ((c.status == CaseStatus.answered) == answered) c,
    ];
    return answered ? list.reversed.toList() : list;
  }

  @override
  Future<void> answer(String caseId, String reply, String advisorName) async {
    final i = _cases.indexWhere((e) => e.$2.id == caseId);
    if (i < 0) return;
    final (owner, c) = _cases[i];
    _cases[i] = (owner, c.answered(reply, advisorName, DateTime.now()));
  }

  @override
  Future<List<AdvisoryCase>> myCases(String planterId) async => [
    for (final (owner, c) in _cases.reversed)
      if (owner == planterId) c,
  ];
}

/// Cases in `advisory_cases`; photos in the `case-photos` bucket.
/// Advisors and admins read and answer every case (migration 0013).
class SupabaseAdvisoryRepository implements AdvisoryRepository {
  SupabaseAdvisoryRepository(this._db);
  final SupabaseClient _db;

  static const _bucket = 'case-photos';

  /// Path of a stored photo. Rows hold the bucket's web address (from the
  /// time the bucket was public); the photo opens only with a signed link.
  static String photoPath(String stored) =>
      Uri.decodeComponent(stored.split('/$_bucket/').last.split('?').first);

  /// The cases with links that open the photos for a day.
  Future<List<AdvisoryCase>> _cases(List<Map<String, dynamic>> rows) async {
    final paths = [
      for (final r in rows)
        for (final u in (r['photos'] as List? ?? const []))
          photoPath(u as String),
    ];
    final urls = <String, String>{};
    for (var i = 0; i < paths.length; i += 200) {
      final end = i + 200 < paths.length ? i + 200 : paths.length;
      final signed = await _db.storage
          .from(_bucket)
          .createSignedUrlsResult(paths.sublist(i, end), 24 * 3600);
      for (final s in signed.whereType<SignedUrlSuccess>()) {
        urls[s.path] = s.signedUrl;
      }
    }
    return [for (final r in rows) _case(r, urls)];
  }

  AdvisoryCase _case(Map<String, dynamic> r, Map<String, String> urls) =>
      AdvisoryCase(
        id: r['id'] as String,
        crop: Crop.values.byName(r['crop'] as String),
        part: r['part'] == null
            ? null
            : PlantPart.values.byName(r['part'] as String),
        note: (r['note'] as String?) ?? '',
        photos: [
          for (final u in (r['photos'] as List? ?? const []))
            LotPhoto(url: urls[photoPath(u as String)] ?? u),
        ],
        status: CaseStatus.values.byName(r['status'] as String),
        reply: r['reply'] as String?,
        createdAt: DateTime.parse(r['created_at'] as String),
        planterName: r['planter_name'] as String?,
        place: r['place'] as String?,
        advisorName: r['advisor_name'] as String?,
        answeredAt: r['answered_at'] == null
            ? null
            : DateTime.parse(r['answered_at'] as String),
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
          .from(_bucket)
          .uploadBinary(
            path,
            photos[i],
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      urls.add(_db.storage.from(_bucket).getPublicUrl(path));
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
    return (await _cases([row])).single;
  }

  @override
  Future<List<AdvisoryCase>> myCases(String planterId) async => _cases(
    await _db
        .from('advisory_cases')
        .select()
        .eq('planter_id', planterId)
        .order('created_at', ascending: false),
  );

  @override
  Future<List<AdvisoryCase>> inbox({required bool answered}) async => _cases(
    await _db
        .from('advisory_cases')
        .select()
        .eq('status', answered ? 'answered' : 'open')
        .order('created_at', ascending: !answered)
        .limit(200),
  );

  @override
  Future<void> answer(String caseId, String reply, String advisorName) => _db
      .from('advisory_cases')
      .update({
        'reply': reply.trim(),
        'status': 'answered',
        'answered_at': DateTime.now().toUtc().toIso8601String(),
        'advisor_name': advisorName,
      })
      .eq('id', caseId);
}
