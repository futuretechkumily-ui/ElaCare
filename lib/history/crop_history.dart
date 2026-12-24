import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../todo/todo.dart' show addDays, dayOnly, daysBetween;

/// Followed from land preparation, or plants that are already there.
enum HistoryKind { planting, existing }

/// What one line of the timeline is about.
/// [advice] is written by an advisor the history is shared with.
enum HistoryEntryKind {
  photo,
  spray,
  fertilizer,
  disease,
  result,
  note,
  advice,

  /// Irrigation.
  water,
}

/// How fertiliser was given.
enum GiveMethod { soil, leaf }

/// Dose of each medicine as one text: only the dose for a single medicine,
/// else a line `name: dose` for each.
String joinDoses(List<String> names, String Function(String name) dose) {
  final list = [
    for (final n in names)
      if (dose(n).trim().isNotEmpty) (n, dose(n).trim()),
  ];
  if (names.length == 1) return list.isEmpty ? '' : list.single.$2;
  return [for (final (n, d) in list) '$n: $d'].join('\n');
}

/// The dose of [name] in a text made by [joinDoses].
String doseOf(String text, List<String> names, String name) {
  if (names.length == 1) return text;
  for (final line in text.split('\n')) {
    if (line.startsWith('$name: ')) return line.substring(name.length + 2);
  }
  return '';
}

/// How the plant did after a spray, fertiliser or disease (farmer's words).
enum HistoryOutcome { better, same, worse }

/// Photo steps up to planting, in order. After planting, photos follow
/// [growthPhotoDays].
enum SetupStage { beforePrep, afterPrep, pits, suckers, planted }

/// The place of a photo in its set, so the same view can be compared over
/// time. Labels: `view.<name>` for the first three (photo_view_strings.dart).
enum PhotoSlot { wholeClump, stemBase, panicle, p1, p2, p3 }

/// The three photos of a growing plant.
const growthSlots = [
  PhotoSlot.wholeClump,
  PhotoSlot.stemBase,
  PhotoSlot.panicle,
];

/// Photos of land, pits or suckers.
const freeSlots = [PhotoSlot.p1, PhotoSlot.p2, PhotoSlot.p3];

/// Days after planting for the first photos (Jinu, 2026-12-24); then once
/// every [monthlyPhotoGap] days.
const growthPhotoDays = [10, 15, 45];
const monthlyPhotoGap = 30;

/// Gap between photo sets of plants that are already there.
const existingPhotoGap = 15;

/// A photo taken up to this many days early counts for the due day.
const _early = 2;

/// Days after a spray or fertiliser when the app asks how it went, and when
/// it stops asking.
const resultAskAfter = 14;
const resultAskUntil = 60;

String newUuid([Random? random]) {
  final r = random ?? Random.secure();
  final b = [for (var i = 0; i < 16; i++) r.nextInt(256)];
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? _day(Object? v) => v == null ? null : DateTime.parse(v as String);

class CropHistory {
  const CropHistory({
    required this.id,
    required this.name,
    required this.kind,
    required this.startedOn,
    this.farmId,
    this.plantedOn,
    this.nextPhotoOn,
  });

  final String id;
  final String name;
  final HistoryKind kind;
  final DateTime startedOn;
  final String? farmId;
  final DateTime? plantedOn;

  /// Day of the next photo set; null while the land is being prepared.
  final DateTime? nextPhotoOn;

  bool photoDue(DateTime today) =>
      nextPhotoOn != null && !nextPhotoOn!.isAfter(dayOnly(today));

  /// Days since planting on [day]; null before planting or when unknown.
  int? ageOn(DateTime day) {
    if (plantedOn == null) return null;
    final n = daysBetween(plantedOn!, day);
    return n < 0 ? null : n;
  }

  CropHistory copyWith({
    String? name,
    String? farmId,
    DateTime? plantedOn,
    DateTime? nextPhotoOn,
  }) => CropHistory(
    id: id,
    name: name ?? this.name,
    kind: kind,
    startedOn: startedOn,
    farmId: farmId ?? this.farmId,
    plantedOn: plantedOn ?? this.plantedOn,
    nextPhotoOn: nextPhotoOn ?? this.nextPhotoOn,
  );

  factory CropHistory.fromRow(Map<String, dynamic> r) => CropHistory(
    id: r['id'] as String,
    name: r['name'] as String,
    kind: HistoryKind.values.asNameMap()[r['kind']] ?? HistoryKind.existing,
    startedOn: DateTime.parse(r['started_on'] as String),
    farmId: r['farm_id'] as String?,
    plantedOn: _day(r['planted_on']),
    nextPhotoOn: _day(r['next_photo_on']),
  );

  Map<String, dynamic> toRow(String ownerId) => {
    'id': id,
    'owner_id': ownerId,
    'farm_id': farmId,
    'name': name.trim(),
    'kind': kind.name,
    'started_on': isoDay(startedOn),
    'planted_on': plantedOn == null ? null : isoDay(plantedOn!),
    'next_photo_on': nextPhotoOn == null ? null : isoDay(nextPhotoOn!),
  };
}

/// One stored photo. [bytes] while it is only on this phone, else [url]
/// (signed, short-lived).
class HistoryPhoto {
  const HistoryPhoto(this.slot, this.path, {this.url, this.bytes});
  final PhotoSlot slot;
  final String path;
  final String? url;
  final Uint8List? bytes;

  /// Path of a new photo: `<owner>/<entry>_<slot>.jpg`.
  static String pathFor(String ownerId, String entryId, PhotoSlot slot) =>
      '$ownerId/${entryId}_${slot.name}.jpg';

  factory HistoryPhoto.fromPath(String path, {String? url, Uint8List? bytes}) {
    final name = path.split('/').last.split('.').first;
    final slot = PhotoSlot.values.asNameMap()[name.split('_').last];
    return HistoryPhoto(slot ?? PhotoSlot.p1, path, url: url, bytes: bytes);
  }
}

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.historyId,
    required this.day,
    required this.kind,
    this.stage,
    this.title = '',
    this.code,
    this.quantity = '',
    this.waterL,
    this.plants,
    this.hours,
    this.method,
    this.note = '',
    this.outcome,
    this.aboutId,
    this.workDayId,
    this.photos = const [],
    this.pending = false,
  });

  final String id;
  final String historyId;
  final DateTime day;
  final HistoryEntryKind kind;

  /// Set for photos up to planting.
  final SetupStage? stage;

  /// Medicine, fertiliser or problem name as written.
  final String title;

  /// Problem id in the app's disease guide.
  final String? code;

  /// Dose per litre or per plant ([joinDoses]).
  final String quantity;

  /// Litres in all: spray mix, drench or irrigation.
  final double? waterL;

  /// Number of plants the water was for.
  final int? plants;

  /// Hours of irrigation, when litres are not known.
  final double? hours;
  final GiveMethod? method;
  final String note;
  final HistoryOutcome? outcome;

  /// For a result: the entry it is about.
  final String? aboutId;

  /// The daily sheet line it came from.
  final String? workDayId;
  final List<HistoryPhoto> photos;

  /// Saved on this phone, not sent yet.
  final bool pending;

  /// Litres each plant got.
  double? get litresPerPlant => waterL == null || plants == null || plants == 0
      ? null
      : waterL! / plants!;

  HistoryPhoto? photo(PhotoSlot s) {
    for (final p in photos) {
      if (p.slot == s) return p;
    }
    return null;
  }

  HistoryEntry withPhotos(List<HistoryPhoto> photos, {bool? pending}) =>
      HistoryEntry(
        id: id,
        historyId: historyId,
        day: day,
        kind: kind,
        stage: stage,
        title: title,
        code: code,
        quantity: quantity,
        waterL: waterL,
        plants: plants,
        hours: hours,
        method: method,
        note: note,
        outcome: outcome,
        aboutId: aboutId,
        workDayId: workDayId,
        photos: photos,
        pending: pending ?? this.pending,
      );

  factory HistoryEntry.fromRow(Map<String, dynamic> r) => HistoryEntry(
    id: r['id'] as String,
    historyId: r['history_id'] as String,
    day: DateTime.parse(r['day'] as String),
    kind:
        HistoryEntryKind.values.asNameMap()[r['kind']] ?? HistoryEntryKind.note,
    stage: SetupStage.values.asNameMap()[r['stage']],
    title: r['title'] as String? ?? '',
    code: r['code'] as String?,
    quantity: r['quantity'] as String? ?? '',
    waterL: (r['water_l'] as num?)?.toDouble(),
    plants: (r['plants'] as num?)?.toInt(),
    hours: (r['hours'] as num?)?.toDouble(),
    method: GiveMethod.values.asNameMap()[r['method']],
    note: r['note'] as String? ?? '',
    outcome: HistoryOutcome.values.asNameMap()[r['outcome']],
    aboutId: r['about_id'] as String?,
    workDayId: r['work_day_id'] as String?,
    photos: [
      for (final p in (r['photos'] as List? ?? const []))
        HistoryPhoto.fromPath(p as String),
    ],
  );

  Map<String, dynamic> toRow(String ownerId) => {
    'id': id,
    'history_id': historyId,
    'owner_id': ownerId,
    'day': isoDay(day),
    'kind': kind.name,
    'stage': stage?.name,
    'title': title.trim(),
    'code': code,
    'quantity': quantity.trim(),
    'water_l': waterL,
    'plants': plants,
    'hours': hours,
    'method': method?.name,
    'note': note.trim(),
    'outcome': outcome?.name,
    'about_id': aboutId,
    'work_day_id': workDayId,
    'photos': [for (final p in photos) p.path],
  };
}

/// Newest day first; within a day the order they were given in.
List<HistoryEntry> newestFirst(Iterable<HistoryEntry> entries) {
  final list = entries.indexed.toList()
    ..sort((a, b) {
      final c = b.$2.day.compareTo(a.$2.day);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final e in list) e.$2];
}

/// Photo entries with at least one photo, oldest first.
List<HistoryEntry> photoSets(Iterable<HistoryEntry> entries) => newestFirst(
  entries.where((e) => e.kind == HistoryEntryKind.photo && e.photos.isNotEmpty),
).reversed.toList();

/// The first setup step without a photo after the last one done; null once
/// planted (or for plants already there). A skipped step stays skipped.
SetupStage? nextSetupStage(CropHistory h, Iterable<HistoryEntry> entries) {
  if (h.kind != HistoryKind.planting || h.plantedOn != null) return null;
  var last = -1;
  for (final e in entries) {
    if (e.stage != null) last = max(last, e.stage!.index);
  }
  return last + 1 < SetupStage.values.length
      ? SetupStage.values[last + 1]
      : null;
}

/// First photo day after planting that is more than [age] days.
int _slotAfter(int age) {
  for (final d in growthPhotoDays) {
    if (d > age) return d;
  }
  final last = growthPhotoDays.last;
  return last + ((age - last) ~/ monthlyPhotoGap + 1) * monthlyPhotoGap;
}

/// Day of the next photo set, from the photos already taken.
DateTime? nextPhotoDay(CropHistory h, Iterable<HistoryEntry> entries) {
  final sets = photoSets(entries);
  if (h.kind == HistoryKind.existing) {
    return sets.isEmpty
        ? dayOnly(h.startedOn)
        : addDays(sets.last.day, existingPhotoGap);
  }
  final planted = h.plantedOn;
  if (planted == null) return null;
  final grown = [
    for (final e in sets)
      if (e.stage == null && !e.day.isBefore(planted)) e,
  ];
  if (grown.isEmpty) {
    final first = addDays(planted, growthPhotoDays.first);
    // Planted long before the history was started: photo at once.
    return first.isBefore(dayOnly(h.startedOn)) ? dayOnly(h.startedOn) : first;
  }
  final age = daysBetween(planted, grown.last.day);
  return addDays(planted, _slotAfter(age + _early));
}

/// Index of the care tip for a plant [age] days old: `hist.care.<n>`.
int careStage(int age) => age < 30
    ? 0
    : age < 300
    ? 1
    : age < 540
    ? 2
    : 3;

/// Sprays, fertiliser and problems old enough to ask "how did it go?",
/// newest first.
List<HistoryEntry> awaitingResult(
  Iterable<HistoryEntry> entries,
  DateTime today,
) {
  final answered = {
    for (final e in entries)
      if (e.kind == HistoryEntryKind.result) e.aboutId,
  };
  return newestFirst(
    entries.where((e) {
      if (e.kind != HistoryEntryKind.spray &&
          e.kind != HistoryEntryKind.fertilizer) {
        return false;
      }
      final age = daysBetween(e.day, today);
      return age >= resultAskAfter &&
          age <= resultAskUntil &&
          !answered.contains(e.id);
    }),
  );
}

/// The user already keeps as many histories as their plan allows.
class HistoryLimitException implements Exception {
  const HistoryLimitException();
}

abstract class HistoryRepository {
  /// Oldest first.
  Future<List<CropHistory>> list(String ownerId);

  /// How many histories the user's plan allows.
  Future<int> limit(String ownerId);

  /// Adds a history; [HistoryLimitException] when the plan's limit is used.
  Future<void> add(String ownerId, CropHistory h);
  Future<void> update(String ownerId, CropHistory h);
  Future<void> delete(String ownerId, CropHistory h);

  /// Newest first, with photo links filled in.
  Future<List<HistoryEntry>> entries(String ownerId, String historyId);

  /// Entries written from one daily sheet line.
  Future<List<HistoryEntry>> forWorkDay(String ownerId, String workDayId);

  /// Adds or replaces an entry. Photos with [HistoryPhoto.bytes] are
  /// uploaded first.
  Future<void> saveEntry(String ownerId, HistoryEntry e);
  Future<void> deleteEntry(String ownerId, HistoryEntry e);
}

class DemoHistoryRepository implements HistoryRepository {
  DemoHistoryRepository({this.max = 5});
  final int max;
  final Map<String, List<CropHistory>> _byOwner = {};
  final Map<String, List<HistoryEntry>> _entries = {};

  @override
  Future<List<CropHistory>> list(String ownerId) async =>
      List.of(_byOwner[ownerId] ?? const []);

  @override
  Future<int> limit(String ownerId) async => max;

  @override
  Future<void> add(String ownerId, CropHistory h) async {
    final all = _byOwner.putIfAbsent(ownerId, () => []);
    if (all.length >= max) throw const HistoryLimitException();
    all.add(h);
  }

  @override
  Future<void> update(String ownerId, CropHistory h) async {
    final all = _byOwner[ownerId] ?? [];
    final i = all.indexWhere((x) => x.id == h.id);
    if (i >= 0) all[i] = h;
  }

  @override
  Future<void> delete(String ownerId, CropHistory h) async {
    _byOwner[ownerId]?.removeWhere((x) => x.id == h.id);
    _entries.remove(h.id);
  }

  @override
  Future<List<HistoryEntry>> entries(String ownerId, String historyId) async =>
      newestFirst((_entries[historyId] ?? const []).reversed);

  @override
  Future<List<HistoryEntry>> forWorkDay(
    String ownerId,
    String workDayId,
  ) async => [
    for (final h in _byOwner[ownerId] ?? const <CropHistory>[])
      for (final e in _entries[h.id] ?? const <HistoryEntry>[])
        if (e.workDayId == workDayId) e,
  ];

  @override
  Future<void> saveEntry(String ownerId, HistoryEntry e) async {
    final all = _entries.putIfAbsent(e.historyId, () => []);
    final i = all.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      all[i] = e;
    } else {
      all.add(e);
    }
  }

  @override
  Future<void> deleteEntry(String ownerId, HistoryEntry e) async =>
      _entries[e.historyId]?.removeWhere(
        (x) => x.id == e.id || x.aboutId == e.id,
      );
}

/// Tables `crop_histories` and `crop_history_entries` and the private
/// bucket `history-photos` (migration 0048).
class SupabaseHistoryRepository implements HistoryRepository {
  SupabaseHistoryRepository(this._db);
  final SupabaseClient _db;

  static const _bucket = 'history-photos';
  static const _timeout = Duration(seconds: 60);

  @override
  Future<List<CropHistory>> list(String ownerId) async {
    final rows = await _db
        .from('crop_histories')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at');
    return [for (final r in rows) CropHistory.fromRow(r)];
  }

  @override
  Future<int> limit(String ownerId) async =>
      ((await _db.rpc('history_limit')) as num).toInt();

  @override
  Future<void> add(String ownerId, CropHistory h) async {
    try {
      await _db.from('crop_histories').insert(h.toRow(ownerId));
    } on PostgrestException catch (e) {
      if (e.message.contains('history_limit')) {
        throw const HistoryLimitException();
      }
      rethrow;
    }
  }

  @override
  Future<void> update(String ownerId, CropHistory h) => _db
      .from('crop_histories')
      .update(h.toRow(ownerId)..remove('id'))
      .eq('id', h.id);

  @override
  Future<void> delete(String ownerId, CropHistory h) async {
    final rows = await _db
        .from('crop_history_entries')
        .select('photos')
        .eq('history_id', h.id);
    await _removeFiles([
      for (final r in rows)
        for (final p in r['photos'] as List) p as String,
    ]);
    await _db.from('crop_histories').delete().eq('id', h.id);
  }

  /// Files first: a row without its file is seen and can be deleted again, a
  /// file without its row would stay for ever.
  Future<void> _removeFiles(List<String> paths) async {
    for (var i = 0; i < paths.length; i += 100) {
      await _db.storage
          .from(_bucket)
          .remove(paths.sublist(i, min(i + 100, paths.length)));
    }
  }

  @override
  Future<List<HistoryEntry>> entries(String ownerId, String historyId) async {
    final rows = await _db
        .from('crop_history_entries')
        .select()
        .eq('history_id', historyId)
        .order('day', ascending: false)
        .order('created_at', ascending: false)
        .limit(1000);
    final list = [for (final r in rows) HistoryEntry.fromRow(r)];
    final paths = [
      for (final e in list)
        for (final p in e.photos) p.path,
    ];
    if (paths.isEmpty) return list;
    final urls = <String, String>{};
    for (var i = 0; i < paths.length; i += 200) {
      final signed = await _db.storage
          .from(_bucket)
          .createSignedUrlsResult(
            paths.sublist(i, min(i + 200, paths.length)),
            24 * 3600,
          );
      for (final s in signed.whereType<SignedUrlSuccess>()) {
        urls[s.path] = s.signedUrl;
      }
    }
    return [
      for (final e in list)
        e.withPhotos([
          for (final p in e.photos)
            HistoryPhoto(p.slot, p.path, url: urls[p.path]),
        ]),
    ];
  }

  @override
  Future<List<HistoryEntry>> forWorkDay(
    String ownerId,
    String workDayId,
  ) async {
    final rows = await _db
        .from('crop_history_entries')
        .select()
        .eq('work_day_id', workDayId);
    return [for (final r in rows) HistoryEntry.fromRow(r)];
  }

  @override
  Future<void> saveEntry(String ownerId, HistoryEntry e) async {
    for (final p in e.photos) {
      if (p.bytes == null) continue;
      try {
        await _db.storage
            .from(_bucket)
            .uploadBinary(
              p.path,
              p.bytes!,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            )
            .timeout(_timeout);
      } on StorageException catch (x) {
        // An earlier try already sent this photo.
        final there =
            x.statusCode == '409' ||
            x.message.toLowerCase().contains('already exists');
        if (!there) rethrow;
      }
    }
    await _db
        .from('crop_history_entries')
        .upsert(e.toRow(ownerId))
        .timeout(_timeout);
  }

  @override
  Future<void> deleteEntry(String ownerId, HistoryEntry e) async {
    if (e.photos.isNotEmpty) {
      await _removeFiles([for (final p in e.photos) p.path]);
    }
    await _db.from('crop_history_entries').delete().eq('id', e.id);
  }
}
