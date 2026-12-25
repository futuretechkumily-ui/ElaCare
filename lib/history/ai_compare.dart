import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import 'crop_history.dart';

/// How a part of the plant changed between two photo sets.
enum AiTrend { better, same, worse, unclear }

/// Where the change is. Labels: `aicmp.part.<name>`.
enum AiPart { wholeClump, stemBase, panicle, leaves, soil, other }

class AiChange {
  const AiChange(this.part, this.trend, this.what);
  final AiPart part;
  final AiTrend trend;
  final String what;
}

/// The AI's answer for two photo sets of one history (migration 0051).
class AiCompare {
  const AiCompare({
    required this.id,
    required this.thenId,
    required this.nowId,
    required this.createdAt,
    required this.summary,
    this.changes = const [],
    this.watch = const [],
    this.nextStep = '',
    this.confidence = 'low',
    this.isPlant = true,
    this.samePlant = true,
    this.sample = false,
  });

  final String id;
  final String thenId;
  final String nowId;
  final DateTime createdAt;
  final String summary;
  final List<AiChange> changes;
  final List<String> watch;
  final String nextStep;

  /// low, medium or high.
  final String confidence;
  final bool isPlant;

  /// False when the two photos do not look like the same plant or plot.
  final bool samePlant;

  /// A labelled example from the demo, not an AI answer.
  final bool sample;

  bool isFor(String a, String b) =>
      (thenId == a && nowId == b) || (thenId == b && nowId == a);

  factory AiCompare.fromJson(
    Map<String, dynamic> row, {
    Map<String, dynamic>? result,
  }) {
    final r = result ?? Map<String, dynamic>.from(row['result'] as Map);
    return AiCompare(
      id: row['id'] as String,
      thenId: row['then_id'] as String,
      nowId: row['now_id'] as String,
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      summary: r['summary'] as String? ?? '',
      changes: [
        for (final c in (r['changes'] as List? ?? const []).cast<Map>())
          AiChange(
            AiPart.values.asNameMap()[c['part']] ?? AiPart.other,
            AiTrend.values.asNameMap()[c['trend']] ?? AiTrend.unclear,
            c['what'] as String? ?? '',
          ),
      ],
      watch: [for (final w in r['watch'] as List? ?? const []) '$w'],
      nextStep: r['next_step'] as String? ?? '',
      confidence: r['confidence'] as String? ?? 'low',
      isPlant: r['is_plant'] != false,
      samePlant: r['same_plant'] != false,
    );
  }
}

/// Compares used this month and the month's limit.
class AiCompareQuota {
  const AiCompareQuota(this.used, this.limit);
  final int used;
  final int limit;
  int get left => (limit - used).clamp(0, limit);
}

/// This month's compares are used up (or the plan has none).
class AiCompareLimitException implements Exception {
  const AiCompareLimitException(this.limit);
  final int limit;
}

/// Some photos are still only on this phone.
class AiComparePhotosPendingException implements Exception {
  const AiComparePhotosPendingException();
}

abstract class AiCompareService {
  /// Null when it cannot be read (offline).
  Future<AiCompareQuota?> quota();

  /// Answers for one history, newest first.
  Future<List<AiCompare>> list(String historyId);

  Future<AiCompare> compare({
    required String historyId,
    required HistoryEntry then,
    required HistoryEntry now,
    required AppLang lang,
  });
}

/// Demo: a labelled sample answer, 2 a month.
class DemoAiCompareService implements AiCompareService {
  DemoAiCompareService({this.limit = 2});
  final int limit;
  final Map<String, List<AiCompare>> _byHistory = {};
  int _used = 0;

  @override
  Future<AiCompareQuota?> quota() async => AiCompareQuota(_used, limit);

  @override
  Future<List<AiCompare>> list(String historyId) async =>
      List.of(_byHistory[historyId] ?? const []);

  @override
  Future<AiCompare> compare({
    required String historyId,
    required HistoryEntry then,
    required HistoryEntry now,
    required AppLang lang,
  }) async {
    if (_used >= limit) throw AiCompareLimitException(limit);
    _used++;
    final c = AiCompare(
      id: 'demo-${DateTime.now().microsecondsSinceEpoch}',
      thenId: then.id,
      nowId: now.id,
      createdAt: DateTime.now(),
      sample: true,
      confidence: 'medium',
      summary: tr('aicmp.sample.summary', lang),
      changes: [
        AiChange(
          AiPart.wholeClump,
          AiTrend.better,
          tr('aicmp.sample.c1', lang),
        ),
        AiChange(AiPart.leaves, AiTrend.worse, tr('aicmp.sample.c2', lang)),
      ],
      watch: [tr('aicmp.sample.w1', lang)],
      nextStep: tr('aicmp.sample.next', lang),
    );
    _byHistory.putIfAbsent(historyId, () => []).insert(0, c);
    return c;
  }
}

/// Edge Function `compare-photos` (Claude vision behind it).
class SupabaseAiCompareService implements AiCompareService {
  SupabaseAiCompareService(this._db);
  final SupabaseClient _db;

  @override
  Future<AiCompareQuota?> quota() async {
    try {
      final r = Map<String, dynamic>.from(
        await _db.rpc('compare_status') as Map,
      );
      return AiCompareQuota(
        (r['used'] as num?)?.toInt() ?? 0,
        (r['limit'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<AiCompare>> list(String historyId) async {
    final rows = await _db
        .from('history_ai_compares')
        .select('id, then_id, now_id, created_at, result')
        .eq('history_id', historyId)
        .eq('status', 'done')
        .order('created_at', ascending: false)
        .limit(50);
    return [
      for (final r in rows)
        if (r['result'] is Map) AiCompare.fromJson(r),
    ];
  }

  @override
  Future<AiCompare> compare({
    required String historyId,
    required HistoryEntry then,
    required HistoryEntry now,
    required AppLang lang,
  }) async {
    if (then.pending || now.pending) {
      throw const AiComparePhotosPendingException();
    }
    final FunctionResponse res;
    try {
      res = await _db.functions.invoke(
        'compare-photos',
        body: {
          'history_id': historyId,
          'then_id': then.id,
          'now_id': now.id,
          'lang': lang.code,
        },
      );
    } on FunctionException catch (e) {
      if (e.status == 429) {
        final d = e.details is Map ? e.details as Map : const {};
        throw AiCompareLimitException((d['limit'] as num?)?.toInt() ?? 0);
      }
      rethrow;
    }
    final data = Map<String, dynamic>.from(res.data as Map);
    return AiCompare.fromJson(
      data,
      result: Map<String, dynamic>.from(data['result'] as Map),
    );
  }
}
