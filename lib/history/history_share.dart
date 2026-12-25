import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart' show Crop;
import '../advisory/farm.dart';
import 'crop_history.dart';
import 'my_advisor.dart' show AdvisorLink;

/// Owner of the demo advisor's sample planter.
const samplePlanterId = 'sample-planter';

/// An advisor the planter can share with.
typedef HistoryAdvisor = ({String id, String name});

/// One history, or every history of one farm, open to one advisor.
class HistoryShare {
  const HistoryShare({
    required this.id,
    required this.advisorId,
    required this.advisorName,
    this.historyId,
    this.farmId,
  });
  final String id;
  final String advisorId;
  final String advisorName;
  final String? historyId;
  final String? farmId;

  bool covers(CropHistory h) =>
      historyId == h.id || (farmId != null && farmId == h.farmId);
}

enum HistoryRequestStatus { open, shared, declined }

/// An advisor asks the planter of one question for a history.
class HistoryRequest {
  const HistoryRequest({
    required this.id,
    required this.advisorId,
    required this.advisorName,
    required this.caseId,
    this.note = '',
    this.status = HistoryRequestStatus.open,
  });
  final String id;
  final String advisorId;
  final String advisorName;
  final String caseId;
  final String note;
  final HistoryRequestStatus status;
}

/// A history as the advisor gets it.
class SharedHistory {
  const SharedHistory({
    required this.history,
    required this.planterName,
    required this.sharedAt,
    this.ownerId = '',
    this.note = '',
    this.farmLabel = '',
    this.acres,
    this.plants,
  });
  final CropHistory history;
  final String ownerId;
  final String planterName;
  final DateTime sharedAt;
  final String note;

  /// Name and place of the farm; no map point.
  final String farmLabel;
  final double? acres;
  final int? plants;
}

abstract class HistoryShareRepository {
  // Planter.
  Future<List<HistoryAdvisor>> advisors();
  Future<List<HistoryShare>> shares(String ownerId);

  /// Requests not answered yet.
  Future<List<HistoryRequest>> requests(String ownerId);

  /// Shares one history or one farm. Also answers the advisor's requests.
  Future<void> share(
    String ownerId,
    HistoryAdvisor advisor, {
    String? historyId,
    String? farmId,
    String note = '',
  });
  Future<void> stop(HistoryShare share);
  Future<void> decline(HistoryRequest request);

  // Advisor.
  Future<List<SharedHistory>> sharedWith(String advisorId);

  /// The advisor's own request on a question; null when not asked.
  Future<HistoryRequestStatus?> requestStatus(String advisorId, String caseId);
  Future<void> request(HistoryAdvisor me, String caseId, String note);
  Future<List<HistoryEntry>> entries(SharedHistory h);

  /// Writes advice into the timeline; the planter gets a notification.
  Future<void> advise(HistoryAdvisor me, SharedHistory h, String text);
}

/// Works on the demo histories and farms of this phone, with one sample
/// for the advisor.
class DemoHistoryShareRepository implements HistoryShareRepository {
  DemoHistoryShareRepository(this._histories, this._farms);
  final HistoryRepository _histories;
  final FarmRepository _farms;
  final List<(String owner, HistoryShare share, String note)> _shares = [];
  final List<(String owner, HistoryRequest request)> _requests = [];

  /// Permanent links ("My advisor").
  final List<AdvisorLink> links = [
    const AdvisorLink(
      id: 'sample-link',
      ownerId: samplePlanterId,
      advisorId: 'demo-advisor',
      advisorName: 'Dr. Anitha (demo advisor)',
      shareYield: true,
      active: true,
    ),
  ];
  int _next = 1;

  /// Planter of a demo question, for tests; every question by default.
  String demoOwner = 'demo-planter';

  static final _sampleDay = DateTime.now();
  static CropHistory _sampleHistory() => CropHistory(
    id: 'sample-history',
    name: 'Plot 1 (sample)',
    kind: HistoryKind.existing,
    startedOn: DateTime(_sampleDay.year, _sampleDay.month - 2, _sampleDay.day),
    plantedOn: DateTime(_sampleDay.year - 1, _sampleDay.month, 1),
  );
  final List<HistoryEntry> _sample = [
    HistoryEntry(
      id: 'sample-spray',
      historyId: 'sample-history',
      day: DateTime(_sampleDay.year, _sampleDay.month - 1, _sampleDay.day),
      kind: HistoryEntryKind.spray,
      title: 'Bordeaux mixture 1%',
      quantity: '500 ml',
    ),
  ];

  /// Of the planter who is linked to the demo advisor.
  static CropHistory _linkedHistory() => CropHistory(
    id: 'sample-linked',
    name: 'Plot 2 (sample)',
    kind: HistoryKind.existing,
    farmId: 'sample-farm',
    startedOn: DateTime(_sampleDay.year, _sampleDay.month - 3, _sampleDay.day),
    plantedOn: DateTime(_sampleDay.year - 2, _sampleDay.month, 1),
  );
  static final List<HistoryEntry> _linkedSample = [
    HistoryEntry(
      id: 'sample-l1',
      historyId: 'sample-linked',
      day: DateTime(_sampleDay.year, _sampleDay.month - 1, _sampleDay.day),
      kind: HistoryEntryKind.spray,
      title: 'Quinalphos, Copper oxychloride',
      quantity: 'Quinalphos: 2 ml\nCopper oxychloride: 2 g',
      waterL: 200,
      plants: 100,
    ),
    HistoryEntry(
      id: 'sample-l2',
      historyId: 'sample-linked',
      day: DateTime(_sampleDay.year, _sampleDay.month, _sampleDay.day - 3),
      kind: HistoryEntryKind.water,
      waterL: 6000,
      plants: 1200,
    ),
  ];

  @override
  Future<List<HistoryAdvisor>> advisors() async => const [
    (id: 'demo-advisor', name: 'Dr. Anitha (demo advisor)'),
  ];

  @override
  Future<List<HistoryShare>> shares(String ownerId) async => [
    for (final (o, s, _) in _shares)
      if (o == ownerId) s,
  ];

  @override
  Future<List<HistoryRequest>> requests(String ownerId) async => [
    for (final (o, r) in _requests)
      if (o == ownerId && r.status == HistoryRequestStatus.open) r,
  ];

  void _answer(
    bool Function(String owner, HistoryRequest r) which,
    HistoryRequestStatus status,
  ) {
    for (final (i, (o, r)) in _requests.indexed) {
      if (r.status != HistoryRequestStatus.open || !which(o, r)) continue;
      _requests[i] = (
        o,
        HistoryRequest(
          id: r.id,
          advisorId: r.advisorId,
          advisorName: r.advisorName,
          caseId: r.caseId,
          note: r.note,
          status: status,
        ),
      );
    }
  }

  @override
  Future<void> share(
    String ownerId,
    HistoryAdvisor advisor, {
    String? historyId,
    String? farmId,
    String note = '',
  }) async {
    _answer(
      (o, r) => o == ownerId && r.advisorId == advisor.id,
      HistoryRequestStatus.shared,
    );
    _shares.removeWhere(
      (x) =>
          x.$2.advisorId == advisor.id &&
          x.$2.historyId == historyId &&
          x.$2.farmId == farmId,
    );
    _shares.add((
      ownerId,
      HistoryShare(
        id: 'share${_next++}',
        advisorId: advisor.id,
        advisorName: advisor.name,
        historyId: historyId,
        farmId: farmId,
      ),
      note,
    ));
  }

  @override
  Future<void> stop(HistoryShare share) async =>
      _shares.removeWhere((x) => x.$2.id == share.id);

  @override
  Future<void> decline(HistoryRequest request) async =>
      _answer((_, r) => r.id == request.id, HistoryRequestStatus.declined);

  @override
  Future<List<SharedHistory>> sharedWith(String advisorId) async {
    final out = <String, SharedHistory>{};
    for (final (owner, s, note) in _shares) {
      if (s.advisorId != advisorId) continue;
      final farms = await _farms.list(owner);
      for (final h in await _histories.list(owner)) {
        if (!s.covers(h)) continue;
        final f = farms.where((f) => f.id == h.farmId).firstOrNull;
        final plot = f?.crops[Crop.cardamom];
        out[h.id] = SharedHistory(
          history: h,
          ownerId: owner,
          planterName: 'Demo planter',
          sharedAt: DateTime.now(),
          note: note,
          farmLabel: f?.label ?? '',
          acres: plot?.acres,
          plants: plot?.plants,
        );
      }
    }
    for (final l in links) {
      if (l.advisorId != advisorId || !l.active) continue;
      final farms = await _farms.list(l.ownerId);
      for (final h in await _histories.list(l.ownerId)) {
        if (!l.sees(h.farmId)) continue;
        out[h.id] ??= SharedHistory(
          history: h,
          ownerId: l.ownerId,
          planterName: 'Demo planter',
          sharedAt: DateTime.now(),
          farmLabel:
              farms.where((f) => f.id == h.farmId).firstOrNull?.label ?? '',
        );
      }
    }
    return [
      ...out.values,
      if (links.any((l) => l.ownerId == samplePlanterId && l.active))
        SharedHistory(
          history: _linkedHistory(),
          ownerId: samplePlanterId,
          planterName: 'Mary Thomas (sample)',
          sharedAt: _sampleDay,
          farmLabel: 'Upper estate · Udumbanchola',
          acres: 3,
          plants: 1200,
        ),
      SharedHistory(
        history: _sampleHistory(),
        planterName: 'Joseph Mathew (sample)',
        sharedAt: _sampleDay,
        farmLabel: 'Vandanmedu',
        acres: 2,
      ),
    ];
  }

  @override
  Future<HistoryRequestStatus?> requestStatus(
    String advisorId,
    String caseId,
  ) async => _requests
      .where((x) => x.$2.advisorId == advisorId && x.$2.caseId == caseId)
      .firstOrNull
      ?.$2
      .status;

  @override
  Future<void> request(HistoryAdvisor me, String caseId, String note) async {
    if (await requestStatus(me.id, caseId) != null) return;
    _requests.add((
      demoOwner,
      HistoryRequest(
        id: 'request${_next++}',
        advisorId: me.id,
        advisorName: me.name,
        caseId: caseId,
        note: note.trim(),
      ),
    ));
  }

  @override
  Future<List<HistoryEntry>> entries(SharedHistory h) async {
    if (h.history.id == 'sample-history') return newestFirst(_sample.reversed);
    if (h.history.id == 'sample-linked') return newestFirst(_linkedSample);
    final owner = await _ownerOf(h);
    return owner == null ? [] : _histories.entries(owner, h.history.id);
  }

  Future<String?> _ownerOf(SharedHistory h) async {
    for (final (owner, s, _) in _shares) {
      if (s.covers(h.history)) return owner;
    }
    for (final l in links) {
      if (l.ownerId == h.ownerId && l.sees(h.history.farmId)) return l.ownerId;
    }
    return null;
  }

  @override
  Future<void> advise(HistoryAdvisor me, SharedHistory h, String text) async {
    final e = HistoryEntry(
      id: newUuid(),
      historyId: h.history.id,
      day: DateTime(_sampleDay.year, _sampleDay.month, _sampleDay.day),
      kind: HistoryEntryKind.advice,
      title: me.name,
      note: text.trim(),
    );
    if (h.history.id == 'sample-history') {
      _sample.add(e);
      return;
    }
    final owner = await _ownerOf(h);
    if (owner != null) await _histories.saveEntry(owner, e);
  }
}

/// Tables `history_shares` and `history_requests`; the functions of
/// migration 0049 check who may do what.
class SupabaseHistoryShareRepository implements HistoryShareRepository {
  SupabaseHistoryShareRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<HistoryAdvisor>> advisors() async => [
    for (final r in await _db.rpc('history_advisors') as List)
      (id: r['id'] as String, name: r['name'] as String),
  ];

  @override
  Future<List<HistoryShare>> shares(String ownerId) async => [
    for (final r
        in await _db
            .from('history_shares')
            .select()
            .eq('owner_id', ownerId)
            .order('created_at'))
      HistoryShare(
        id: r['id'] as String,
        advisorId: r['advisor_id'] as String,
        advisorName: r['advisor_name'] as String,
        historyId: r['history_id'] as String?,
        farmId: r['farm_id'] as String?,
      ),
  ];

  @override
  Future<List<HistoryRequest>> requests(String ownerId) async => [
    for (final r
        in await _db
            .from('history_requests')
            .select()
            .eq('owner_id', ownerId)
            .eq('status', 'open')
            .order('created_at'))
      HistoryRequest(
        id: r['id'] as String,
        advisorId: r['advisor_id'] as String,
        advisorName: r['advisor_name'] as String,
        caseId: r['case_id'] as String,
        note: r['note'] as String,
      ),
  ];

  @override
  Future<void> share(
    String ownerId,
    HistoryAdvisor advisor, {
    String? historyId,
    String? farmId,
    String note = '',
  }) => _db.rpc(
    'share_history',
    params: {
      'p_advisor': advisor.id,
      'p_history': historyId,
      'p_farm': farmId,
      'p_note': note,
    },
  );

  @override
  Future<void> stop(HistoryShare share) =>
      _db.from('history_shares').delete().eq('id', share.id);

  @override
  Future<void> decline(HistoryRequest request) =>
      _db.rpc('decline_history_request', params: {'p_request': request.id});

  @override
  Future<List<SharedHistory>> sharedWith(String advisorId) async {
    final rows = (await _db.rpc('shared_histories') as List)
        .cast<Map<String, dynamic>>();
    return [
      for (final r in rows)
        SharedHistory(
          history: CropHistory.fromRow(r['history'] as Map<String, dynamic>),
          ownerId: (r['history'] as Map)['owner_id'] as String? ?? '',
          planterName: r['planter_name'] as String? ?? '',
          sharedAt: DateTime.parse(r['shared_at'] as String),
          note: r['note'] as String? ?? '',
          farmLabel: {
            for (final k in ['farm_name', 'place'])
              if ((r[k] as String? ?? '').trim().isNotEmpty) r[k] as String,
          }.join(' · '),
          acres: (r['acres'] as num?)?.toDouble(),
          plants: r['plants'] as int?,
        ),
    ]..sort((a, b) => b.sharedAt.compareTo(a.sharedAt));
  }

  @override
  Future<HistoryRequestStatus?> requestStatus(
    String advisorId,
    String caseId,
  ) async {
    final r = await _db
        .from('history_requests')
        .select('status')
        .eq('advisor_id', advisorId)
        .eq('case_id', caseId)
        .maybeSingle();
    return HistoryRequestStatus.values.asNameMap()[r?['status']];
  }

  @override
  Future<void> request(HistoryAdvisor me, String caseId, String note) =>
      _db.rpc(
        'request_history',
        params: {'p_case': caseId, 'p_note': note.trim()},
      );

  /// Read straight from the server: nothing of a planter's history is kept
  /// in the advisor's offline copy.
  @override
  Future<List<HistoryEntry>> entries(SharedHistory h) =>
      SupabaseHistoryRepository(_db).entries('', h.history.id);

  @override
  Future<void> advise(HistoryAdvisor me, SharedHistory h, String text) =>
      _db.rpc(
        'advise_history',
        params: {'p_history': h.history.id, 'p_text': text.trim()},
      );
}
