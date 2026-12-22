import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';
import '../services/auth_service.dart';
import 'phrasebook.dart';

/// A message between the planter and workers, already in every language.
class WorkerMessage {
  const WorkerMessage({
    required this.id,
    required this.senderName,
    required this.fromWorker,
    required this.texts,
    required this.createdAt,
    this.doneAt,
  });
  final String id;
  final String senderName;
  final bool fromWorker;
  final Map<AppLang, String> texts;
  final DateTime createdAt;
  final DateTime? doneAt;

  String textIn(AppLang l) =>
      texts[l] ?? texts[AppLang.en] ?? texts.values.first;
}

class FarmWorker {
  const FarmWorker(this.id, this.name, {this.checkedInToday = false});
  final String id;
  final String name;
  final bool checkedInToday;
}

abstract class WorkforceRepository {
  /// Farm id for a planter, or null if they have not set up a farm.
  Future<String?> farmOf(String ownerId);
  Future<String?> joinCode(String farmId);

  /// Farm id the worker belongs to.
  Future<String?> workerFarm(String workerId);
  Future<bool> join(String code, Profile worker);

  Future<List<FarmWorker>> workers(String farmId);
  Future<List<WorkerMessage>> messages(String farmId);
  Future<void> send(String farmId, Profile sender, Map<AppLang, String> texts);
  Future<void> markDone(String messageId);
  Future<void> checkIn(String farmId, Profile worker);
  Future<bool> checkedInToday(String farmId, String workerId);
}

/// In-memory workforce. Demo farm code 123456 belongs to a sample farm with tasks.
class DemoWorkforceRepository implements WorkforceRepository {
  DemoWorkforceRepository() {
    _codes['123456'] = 'farm-demo';
    _workers['farm-demo'] = [const FarmWorker('demo-raju', 'Raju')];
    final now = DateTime.now();
    _messages['farm-demo'] = [
      WorkerMessage(
        id: 'm1',
        senderName: 'Joseph',
        fromWorker: false,
        createdAt: now.subtract(const Duration(hours: 2)),
        texts: composeInstruction(
          instructions[0],
          block: 'Block A',
          deadline: deadlines[0],
        ),
      ),
      WorkerMessage(
        id: 'm2',
        senderName: 'Joseph',
        fromWorker: false,
        createdAt: now.subtract(const Duration(hours: 1)),
        texts: composeInstruction(
          instructions[3],
          block: 'Block C',
          deadline: deadlines[1],
        ),
      ),
    ];
  }

  final Map<String, String> _codes = {};
  final Map<String, List<FarmWorker>> _workers = {};
  final Map<String, List<WorkerMessage>> _messages = {};
  final Map<String, String> _membership = {};
  final Set<String> _checkIns = {};
  int _next = 100;

  String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

  @override
  Future<String?> farmOf(String ownerId) async {
    final id = 'farm-$ownerId';
    if (!_codes.containsValue(id)) {
      _codes[(234567 + _codes.length).toString()] = id;
      _workers[id] = [const FarmWorker('demo-raju', 'Raju')];
      _messages[id] = [
        WorkerMessage(
          id: 'r${_next++}',
          senderName: 'Raju',
          fromWorker: true,
          createdAt: DateTime.now(),
          texts: composeReply(replies[1]),
        ),
      ];
    }
    return id;
  }

  @override
  Future<String?> joinCode(String farmId) async =>
      _codes.entries.firstWhere((e) => e.value == farmId).key;

  @override
  Future<String?> workerFarm(String workerId) async => _membership[workerId];

  @override
  Future<bool> join(String code, Profile worker) async {
    final farm = _codes[code.trim()];
    if (farm == null) return false;
    _membership[worker.id] = farm;
    _workers[farm] = [
      ...?_workers[farm]?.where((w) => w.id != worker.id),
      FarmWorker(worker.id, worker.name),
    ];
    return true;
  }

  @override
  Future<List<FarmWorker>> workers(String farmId) async => [
    for (final w in _workers[farmId] ?? const <FarmWorker>[])
      FarmWorker(
        w.id,
        w.name,
        checkedInToday: _checkIns.contains(
          '$farmId|${w.id}|${_day(DateTime.now())}',
        ),
      ),
  ];

  @override
  Future<List<WorkerMessage>> messages(String farmId) async =>
      List.of(_messages[farmId] ?? const []);

  @override
  Future<void> send(
    String farmId,
    Profile sender,
    Map<AppLang, String> texts,
  ) async {
    (_messages[farmId] ??= []).add(
      WorkerMessage(
        id: 'm${_next++}',
        senderName: sender.name,
        fromWorker: sender.role.name == 'worker',
        texts: texts,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> markDone(String messageId) async {
    for (final list in _messages.values) {
      final i = list.indexWhere((m) => m.id == messageId);
      if (i >= 0) {
        final m = list[i];
        list[i] = WorkerMessage(
          id: m.id,
          senderName: m.senderName,
          fromWorker: m.fromWorker,
          texts: m.texts,
          createdAt: m.createdAt,
          doneAt: DateTime.now(),
        );
      }
    }
  }

  @override
  Future<void> checkIn(String farmId, Profile worker) async =>
      _checkIns.add('$farmId|${worker.id}|${_day(DateTime.now())}');

  @override
  Future<bool> checkedInToday(String farmId, String workerId) async =>
      _checkIns.contains('$farmId|$workerId|${_day(DateTime.now())}');
}

/// Supabase: farms.join_code, farm_workers, worker_messages, attendance.
class SupabaseWorkforceRepository implements WorkforceRepository {
  SupabaseWorkforceRepository(this._db);
  final SupabaseClient _db;

  static String _today() => DateTime.now().toIso8601String().substring(0, 10);

  @override
  Future<String?> farmOf(String ownerId) async =>
      (await _db
              .from('farms')
              .select('id')
              .eq('owner_id', ownerId)
              .order('created_at')
              .limit(1)
              .maybeSingle())?['id']
          as String?;

  @override
  Future<String?> joinCode(String farmId) async =>
      (await _db
              .from('farms')
              .select('join_code')
              .eq('id', farmId)
              .maybeSingle())?['join_code']
          as String?;

  @override
  Future<String?> workerFarm(String workerId) async =>
      (await _db
              .from('farm_workers')
              .select('farm_id')
              .eq('worker_id', workerId)
              .limit(1)
              .maybeSingle())?['farm_id']
          as String?;

  @override
  Future<bool> join(String code, Profile worker) async =>
      (await _db.rpc(
        'join_farm',
        params: {'code': code.trim(), 'name': worker.name},
      )) !=
      null;

  @override
  Future<List<FarmWorker>> workers(String farmId) async {
    final rows = await _db
        .from('farm_workers')
        .select('worker_id, worker_name')
        .eq('farm_id', farmId);
    final present =
        (await _db
                .from('attendance')
                .select('worker_id')
                .eq('farm_id', farmId)
                .eq('day', _today()))
            .map((r) => r['worker_id'] as String)
            .toSet();
    return [
      for (final r in rows)
        FarmWorker(
          r['worker_id'] as String,
          (r['worker_name'] as String?) ?? '',
          checkedInToday: present.contains(r['worker_id']),
        ),
    ];
  }

  @override
  Future<List<WorkerMessage>> messages(String farmId) async {
    final rows = await _db
        .from('worker_messages')
        .select()
        .eq('farm_id', farmId)
        .order('created_at');
    return [
      for (final r in rows)
        WorkerMessage(
          id: r['id'] as String,
          senderName: (r['sender_name'] as String?) ?? '',
          fromWorker: (r['from_worker'] as bool?) ?? false,
          texts: {
            for (final e in (r['translations'] as Map<String, dynamic>).entries)
              AppLang.values.byName(e.key): e.value as String,
          },
          createdAt: DateTime.parse(r['created_at'] as String),
          doneAt: r['done_at'] == null
              ? null
              : DateTime.parse(r['done_at'] as String),
        ),
    ];
  }

  @override
  Future<void> send(
    String farmId,
    Profile sender,
    Map<AppLang, String> texts,
  ) async {
    final lang = AppLang.values.byName(sender.lang);
    await _db.from('worker_messages').insert({
      'farm_id': farmId,
      'sender_id': sender.id,
      'sender_name': sender.name,
      'from_worker': sender.role.name == 'worker',
      'source_lang': lang.name,
      'text_original': texts[lang] ?? texts[AppLang.en],
      'translations': {for (final e in texts.entries) e.key.name: e.value},
    });
  }

  @override
  Future<void> markDone(String messageId) async => _db
      .from('worker_messages')
      .update({'done_at': DateTime.now().toUtc().toIso8601String()})
      .eq('id', messageId);

  @override
  Future<void> checkIn(String farmId, Profile worker) async =>
      _db.from('attendance').upsert({
        'worker_id': worker.id,
        'farm_id': farmId,
        'day': _today(),
        'check_in': DateTime.now().toUtc().toIso8601String(),
      });

  @override
  Future<bool> checkedInToday(String farmId, String workerId) async =>
      (await _db
          .from('attendance')
          .select('day')
          .eq('farm_id', farmId)
          .eq('worker_id', workerId)
          .eq('day', _today())
          .maybeSingle()) !=
      null;
}
