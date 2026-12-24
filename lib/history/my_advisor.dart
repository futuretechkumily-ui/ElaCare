import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart' show Crop;
import '../advisory/farm.dart';
import '../services/auth_service.dart';
import '../state/user_role.dart';
import '../todo/todo.dart';
import 'crop_history.dart';
import 'history_share.dart';

/// An advisor the planter can keep; [full] when no more planters are taken.
typedef LinkAdvisor = ({String id, String name, bool full});

/// The planter's one permanent advisor and what that advisor may see.
class AdvisorLink {
  const AdvisorLink({
    required this.id,
    required this.ownerId,
    required this.advisorId,
    required this.advisorName,
    this.allFarms = true,
    this.farmIds = const [],
    this.shareYield = false,
    this.active = false,
  });
  final String id;
  final String ownerId;
  final String advisorId;
  final String advisorName;

  /// Also farms added later, and records without a farm.
  final bool allFarms;
  final List<String> farmIds;
  final bool shareYield;

  /// False until the advisor accepts; nothing is visible before that.
  final bool active;

  bool sees(String? farmId) =>
      active && (allFarms || (farmId != null && farmIds.contains(farmId)));

  AdvisorLink _with({
    bool? allFarms,
    List<String>? farmIds,
    bool? shareYield,
    bool? active,
  }) => AdvisorLink(
    id: id,
    ownerId: ownerId,
    advisorId: advisorId,
    advisorName: advisorName,
    allFarms: allFarms ?? this.allFarms,
    farmIds: farmIds ?? this.farmIds,
    shareYield: shareYield ?? this.shareYield,
    active: active ?? this.active,
  );
}

/// A farm as the advisor gets it; no map point.
class PlanterFarm {
  const PlanterFarm({
    required this.id,
    this.name = '',
    this.place = '',
    this.acres,
    this.plants,
  });
  final String id;
  final String name;
  final String place;
  final double? acres;
  final int? plants;

  String get label =>
      {name.trim(), place.trim()}.where((s) => s.isNotEmpty).join(' · ');
}

/// One of the advisor's planters.
class LinkedPlanter {
  const LinkedPlanter({
    required this.linkId,
    required this.ownerId,
    required this.name,
    required this.active,
    this.shareYield = false,
    this.farms = const [],
    this.unseen = 0,
    this.lastAt,
  });
  final String linkId;
  final String ownerId;
  final String name;
  final bool active;
  final bool shareYield;
  final List<PlanterFarm> farms;

  /// New records and answers since the advisor's last visit.
  final int unseen;
  final DateTime? lastAt;
}

typedef MonthYield = ({DateTime month, double? greenKg, double? dryKg});

enum SuggestionKind { spray, fertilizer, soil, water, other }

enum SuggestionStatus { open, done, declined, withdrawn }

/// What the advisor asks the planter to do.
class Suggestion {
  const Suggestion({
    required this.id,
    required this.ownerId,
    required this.advisorId,
    required this.advisorName,
    required this.kind,
    required this.title,
    required this.createdAt,
    this.farmId,
    this.historyId,
    this.dose = '',
    this.waterL,
    this.dueOn,
    this.reason = '',
    this.status = SuggestionStatus.open,
    this.answeredAt,
    this.outcome,
  });
  final String id;
  final String ownerId;
  final String? advisorId;
  final String advisorName;
  final String? farmId;
  final String? historyId;
  final SuggestionKind kind;

  /// The medicine, fertiliser or work.
  final String title;

  /// Per litre, or per plant.
  final String dose;
  final double? waterL;
  final DateTime? dueOn;
  final String reason;
  final SuggestionStatus status;
  final DateTime createdAt;
  final DateTime? answeredAt;

  /// How it went, from the planter's answer after 14 days.
  final HistoryOutcome? outcome;

  bool get open => status == SuggestionStatus.open;

  Suggestion _with({SuggestionStatus? status, HistoryOutcome? outcome}) =>
      Suggestion(
        id: id,
        ownerId: ownerId,
        advisorId: advisorId,
        advisorName: advisorName,
        farmId: farmId,
        historyId: historyId,
        kind: kind,
        title: title,
        dose: dose,
        waterL: waterL,
        dueOn: dueOn,
        reason: reason,
        status: status ?? this.status,
        createdAt: createdAt,
        answeredAt: status == null ? answeredAt : DateTime.now(),
        outcome: outcome ?? this.outcome,
      );

  /// The history entry when the planter did it. It has the suggestion's id,
  /// so that saving twice writes one entry and its result comes back here.
  HistoryEntry toEntry(String historyId, DateTime day) => HistoryEntry(
    id: id,
    historyId: historyId,
    day: day,
    kind: switch (kind) {
      SuggestionKind.spray => HistoryEntryKind.spray,
      SuggestionKind.fertilizer ||
      SuggestionKind.soil => HistoryEntryKind.fertilizer,
      SuggestionKind.water => HistoryEntryKind.water,
      SuggestionKind.other => HistoryEntryKind.note,
    },
    title: title,
    quantity: dose,
    waterL: waterL,
    method: kind == SuggestionKind.soil || kind == SuggestionKind.fertilizer
        ? GiveMethod.soil
        : null,
  );

  factory Suggestion.fromRow(Map<String, dynamic> r) => Suggestion(
    id: r['id'] as String,
    ownerId: r['owner_id'] as String,
    advisorId: r['advisor_id'] as String?,
    advisorName: r['advisor_name'] as String? ?? '',
    farmId: r['farm_id'] as String?,
    historyId: r['history_id'] as String?,
    kind: SuggestionKind.values.asNameMap()[r['kind']] ?? SuggestionKind.other,
    title: r['title'] as String? ?? '',
    dose: r['dose'] as String? ?? '',
    waterL: (r['water_l'] as num?)?.toDouble(),
    dueOn: DateTime.tryParse(r['due_on'] as String? ?? ''),
    reason: r['reason'] as String? ?? '',
    status:
        SuggestionStatus.values.asNameMap()[r['status']] ??
        SuggestionStatus.open,
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    answeredAt: DateTime.tryParse(r['answered_at'] as String? ?? '')?.toLocal(),
    outcome: HistoryOutcome.values.asNameMap()[r['outcome']],
  );
}

class SuggestionMessage {
  const SuggestionMessage({
    required this.fromAdvisor,
    required this.text,
    required this.at,
  });
  final bool fromAdvisor;
  final String text;
  final DateTime at;
}

/// A refusal by the rules of "My advisor", with the server's code.
class MyAdvisorException implements Exception {
  const MyAdvisorException(this.code);
  final String code;
  static const codes = {
    'no_farm',
    'one_advisor',
    'plan_needed',
    'advisor_full',
    'too_many_open',
    'ended',
  };

  /// Code in [e], or null for any other error.
  static String? codeOf(Object e) {
    final m = e is MyAdvisorException
        ? e.code
        : e is PostgrestException
        ? e.message
        : '';
    return codes.contains(m) ? m : null;
  }

  @override
  String toString() => code;
}

abstract class MyAdvisorRepository {
  // Planter.
  Future<List<LinkAdvisor>> advisors();
  Future<AdvisorLink?> link(String ownerId);

  /// Asks [advisor], or changes what the present one may see.
  Future<void> setAdvisor(
    String ownerId,
    LinkAdvisor advisor, {
    required bool allFarms,
    List<String> farmIds = const [],
    bool shareYield = false,
  });

  /// Done ([done] true) or not doing.
  Future<void> answer(Suggestion s, {required bool done, String note = ''});

  // Both.
  /// Ends the link at once; from either side.
  Future<void> end(String linkId);

  /// Newest first. An advisor gets only their own.
  Future<List<Suggestion>> suggestions(String ownerId);
  Future<List<SuggestionMessage>> messages(Suggestion s);
  Future<void> say(Suggestion s, String text, {required bool asAdvisor});

  // Advisor.
  Future<List<LinkedPlanter>> planters(String advisorId);
  Future<void> accept(LinkedPlanter p);
  Future<void> seen(LinkedPlanter p);
  Future<void> send(Suggestion draft);
  Future<void> withdraw(Suggestion s);

  /// Kilos picked per month; empty unless the planter shares them.
  Future<List<MonthYield>> yields(LinkedPlanter p);
}

/// Works on this phone, with one sample planter for the advisor.
class DemoMyAdvisorRepository implements MyAdvisorRepository {
  /// The links are kept by the demo sharing, which opens histories by them.
  DemoMyAdvisorRepository(this._share, this._histories, this._farms, this._todo)
    : _links = _share is DemoHistoryShareRepository ? _share.links : [];
  final HistoryShareRepository _share;
  final HistoryRepository _histories;
  final FarmRepository _farms;
  final TodoRepository _todo;

  final List<AdvisorLink> _links;
  final List<Suggestion> _suggestions = [];
  final Map<String, List<SuggestionMessage>> _messages = {};
  final Set<String> _seen = {};

  @override
  Future<List<LinkAdvisor>> advisors() async => [
    for (final a in await _share.advisors())
      (id: a.id, name: a.name, full: false),
  ];

  @override
  Future<AdvisorLink?> link(String ownerId) async =>
      _links.where((l) => l.ownerId == ownerId).firstOrNull;

  @override
  Future<void> setAdvisor(
    String ownerId,
    LinkAdvisor advisor, {
    required bool allFarms,
    List<String> farmIds = const [],
    bool shareYield = false,
  }) async {
    if (!allFarms && farmIds.isEmpty) throw const MyAdvisorException('no_farm');
    final old = await link(ownerId);
    if (old != null && old.advisorId != advisor.id) {
      throw const MyAdvisorException('one_advisor');
    }
    _links.removeWhere((l) => l.ownerId == ownerId);
    _links.add(
      (old ??
              AdvisorLink(
                id: 'link-$ownerId',
                ownerId: ownerId,
                advisorId: advisor.id,
                advisorName: advisor.name,
              ))
          ._with(
            allFarms: allFarms,
            farmIds: allFarms ? const [] : farmIds,
            shareYield: allFarms && shareYield,
          ),
    );
  }

  @override
  Future<void> end(String linkId) async =>
      _links.removeWhere((l) => l.id == linkId);

  static Profile _planter(String id) =>
      Profile(id: id, name: '', phone: '', role: UserRole.planter, lang: 'ml');

  void _replace(Suggestion s) {
    final i = _suggestions.indexWhere((x) => x.id == s.id);
    if (i >= 0) _suggestions[i] = s;
  }

  @override
  Future<void> answer(
    Suggestion s, {
    required bool done,
    String note = '',
  }) async {
    _replace(
      s._with(status: done ? SuggestionStatus.done : SuggestionStatus.declined),
    );
    if (note.trim().isNotEmpty) await _addMessage(s, note, false);
    final me = _planter(s.ownerId);
    final task = (await _todo.list(me)).where((t) => t.id == s.id).firstOrNull;
    if (task == null) return;
    if (done) {
      await _todo.setDone(me, task, DateTime.now(), true);
    } else {
      await _todo.delete(me, task);
    }
  }

  @override
  Future<List<Suggestion>> suggestions(String ownerId) async {
    final out = <Suggestion>[];
    for (final s in _suggestions.reversed) {
      if (s.ownerId != ownerId) continue;
      var x = s;
      if (s.status == SuggestionStatus.done && s.historyId != null) {
        final entries = await _histories.entries(ownerId, s.historyId!);
        x = s._with(
          outcome: entries.where((e) => e.aboutId == s.id).firstOrNull?.outcome,
        );
      }
      out.add(x);
    }
    return out;
  }

  @override
  Future<List<SuggestionMessage>> messages(Suggestion s) async =>
      List.of(_messages[s.id] ?? const []);

  Future<void> _addMessage(Suggestion s, String text, bool asAdvisor) async =>
      _messages
          .putIfAbsent(s.id, () => [])
          .add(
            SuggestionMessage(
              fromAdvisor: asAdvisor,
              text: text.trim(),
              at: DateTime.now(),
            ),
          );

  @override
  Future<void> say(Suggestion s, String text, {required bool asAdvisor}) async {
    if (!_links.any((l) => l.ownerId == s.ownerId && l.active)) {
      throw const MyAdvisorException('ended');
    }
    await _addMessage(s, text, asAdvisor);
  }

  @override
  Future<List<LinkedPlanter>> planters(String advisorId) async => [
    for (final l in _links)
      if (l.advisorId == advisorId)
        LinkedPlanter(
          linkId: l.id,
          ownerId: l.ownerId,
          name: l.ownerId == samplePlanterId
              ? 'Mary Thomas (sample)'
              : 'Demo planter',
          active: l.active,
          shareYield: l.shareYield,
          unseen: !l.active || _seen.contains(l.ownerId) ? 0 : 3,
          farms: l.ownerId == samplePlanterId
              ? const [
                  PlanterFarm(
                    id: 'sample-farm',
                    name: 'Upper estate',
                    place: 'Udumbanchola',
                    acres: 3,
                    plants: 1200,
                  ),
                ]
              : [
                  for (final f in await _farms.list(l.ownerId))
                    if (l.sees(f.id))
                      PlanterFarm(
                        id: f.id!,
                        name: f.name ?? '',
                        place: f.place.name,
                        acres: f.crops[Crop.cardamom]?.acres,
                        plants: f.crops[Crop.cardamom]?.plants,
                      ),
                ],
        ),
  ];

  @override
  Future<void> accept(LinkedPlanter p) async {
    final i = _links.indexWhere((l) => l.id == p.linkId);
    if (i >= 0) _links[i] = _links[i]._with(active: true);
  }

  @override
  Future<void> seen(LinkedPlanter p) async => _seen.add(p.ownerId);

  @override
  Future<void> send(Suggestion d) async {
    if (!_links.any((l) => l.ownerId == d.ownerId && l.active)) {
      throw const MyAdvisorException('ended');
    }
    _suggestions.add(d);
    if (d.dueOn == null) return;
    await _todo.save(
      _planter(d.ownerId),
      FarmTask(
        id: d.id,
        title: d.title,
        startDay: d.dueOn!,
        farmId: d.farmId,
        note: [d.advisorName, if (d.dose.isNotEmpty) d.dose].join(' · '),
      ),
    );
  }

  @override
  Future<void> withdraw(Suggestion s) async {
    _replace(s._with(status: SuggestionStatus.withdrawn));
    final me = _planter(s.ownerId);
    for (final t in await _todo.list(me)) {
      if (t.id == s.id) await _todo.delete(me, t);
    }
  }

  @override
  Future<List<MonthYield>> yields(LinkedPlanter p) async {
    if (!p.shareYield || p.ownerId != samplePlanterId) return const [];
    final now = DateTime.now();
    return [
      (month: DateTime(now.year, now.month), greenKg: 310, dryKg: 62),
      (month: DateTime(now.year, now.month - 1), greenKg: 450, dryKg: 91),
    ];
  }
}

/// Tables `advisor_links`, `advisor_suggestions`, `suggestion_messages`;
/// the functions of migration 0050 check who may do what.
class SupabaseMyAdvisorRepository implements MyAdvisorRepository {
  SupabaseMyAdvisorRepository(this._db);
  final SupabaseClient _db;

  Future<List<Map<String, dynamic>>> _rows(
    String fn, [
    Map<String, dynamic>? params,
  ]) async =>
      (await _db.rpc(fn, params: params) as List).cast<Map<String, dynamic>>();

  @override
  Future<List<LinkAdvisor>> advisors() async => [
    for (final r in await _rows('link_advisors'))
      (
        id: r['id'] as String,
        name: r['name'] as String? ?? '',
        full: r['is_full'] == true,
      ),
  ];

  @override
  Future<AdvisorLink?> link(String ownerId) async {
    final r = await _db
        .from('advisor_links')
        .select()
        .eq('owner_id', ownerId)
        .maybeSingle();
    return r == null
        ? null
        : AdvisorLink(
            id: r['id'] as String,
            ownerId: r['owner_id'] as String,
            advisorId: r['advisor_id'] as String,
            advisorName: r['advisor_name'] as String? ?? '',
            allFarms: r['all_farms'] == true,
            farmIds: [for (final f in r['farm_ids'] as List) f as String],
            shareYield: r['share_yield'] == true,
            active: r['status'] == 'active',
          );
  }

  @override
  Future<void> setAdvisor(
    String ownerId,
    LinkAdvisor advisor, {
    required bool allFarms,
    List<String> farmIds = const [],
    bool shareYield = false,
  }) => _db.rpc(
    'set_my_advisor',
    params: {
      'p_advisor': advisor.id,
      'p_all': allFarms,
      'p_farms': farmIds,
      'p_yield': shareYield,
    },
  );

  @override
  Future<void> end(String linkId) =>
      _db.rpc('end_advisor_link', params: {'p_link': linkId});

  @override
  Future<void> answer(Suggestion s, {required bool done, String note = ''}) =>
      _db.rpc(
        'answer_suggestion',
        params: {'p_id': s.id, 'p_done': done, 'p_note': note.trim()},
      );

  @override
  Future<List<Suggestion>> suggestions(String ownerId) async =>
      (await _db
              .from('advisor_suggestions')
              .select()
              .eq('owner_id', ownerId)
              .order('created_at', ascending: false)
              .limit(200))
          .map(Suggestion.fromRow)
          .toList();

  @override
  Future<List<SuggestionMessage>> messages(Suggestion s) async => [
    for (final r
        in await _db
            .from('suggestion_messages')
            .select()
            .eq('suggestion_id', s.id)
            .order('created_at', ascending: true))
      SuggestionMessage(
        fromAdvisor: r['from_advisor'] == true,
        text: r['text'] as String,
        at: DateTime.parse(r['created_at'] as String).toLocal(),
      ),
  ];

  @override
  Future<void> say(Suggestion s, String text, {required bool asAdvisor}) => _db
      .rpc('say_on_suggestion', params: {'p_id': s.id, 'p_text': text.trim()});

  @override
  Future<List<LinkedPlanter>> planters(String advisorId) async => [
    for (final r in await _rows('my_planters'))
      LinkedPlanter(
        linkId: r['link_id'] as String,
        ownerId: r['owner_id'] as String,
        name: r['name'] as String? ?? '',
        active: r['status'] == 'active',
        shareYield: r['share_yield'] == true,
        unseen: (r['unseen'] as num?)?.toInt() ?? 0,
        lastAt: DateTime.tryParse(r['last_at'] as String? ?? '')?.toLocal(),
        farms: [
          for (final f in (r['farms'] as List? ?? const []))
            PlanterFarm(
              id: (f as Map)['id'] as String,
              name: f['name'] as String? ?? '',
              place: f['place'] as String? ?? '',
              acres: (f['acres'] as num?)?.toDouble(),
              plants: (f['plants'] as num?)?.toInt(),
            ),
        ],
      ),
  ];

  @override
  Future<void> accept(LinkedPlanter p) =>
      _db.rpc('accept_planter', params: {'p_owner': p.ownerId});

  @override
  Future<void> seen(LinkedPlanter p) =>
      _db.rpc('planter_seen', params: {'p_owner': p.ownerId});

  @override
  Future<void> send(Suggestion d) => _db.rpc(
    'send_suggestion',
    params: {
      'p_owner': d.ownerId,
      'p_kind': d.kind.name,
      'p_title': d.title,
      'p_farm': d.farmId,
      'p_history': d.historyId,
      'p_dose': d.dose,
      'p_water': d.waterL,
      'p_due': d.dueOn == null ? null : isoDay(d.dueOn!),
      'p_reason': d.reason,
    },
  );

  @override
  Future<void> withdraw(Suggestion s) =>
      _db.rpc('withdraw_suggestion', params: {'p_id': s.id});

  @override
  Future<List<MonthYield>> yields(LinkedPlanter p) async => [
    if (p.shareYield)
      for (final r in await _rows('planter_yield', {'p_owner': p.ownerId}))
        (
          month: DateTime.parse(r['month'] as String),
          greenKg: (r['green_kg'] as num?)?.toDouble(),
          dryKg: (r['dry_kg'] as num?)?.toDouble(),
        ),
  ];
}
