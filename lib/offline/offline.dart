import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../advisory/crop_calendar.dart';
import '../advisory/weather.dart';
import '../auction/auction.dart';
import '../l10n/strings.dart';
import '../services/auth_service.dart';
import '../workforce/workforce.dart';

/// Small string store. SharedPreferences on phones, memory in tests.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class PrefsStore implements KeyValueStore {
  final _prefs = SharedPreferencesAsync();
  @override
  Future<String?> read(String key) => _prefs.getString('elacare.$key');
  @override
  Future<void> write(String key, String value) =>
      _prefs.setString('elacare.$key', value);
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

/// Whether the last network call failed, when the shown data was saved,
/// and how many actions are waiting to be sent.
class OfflineStatus extends ChangeNotifier {
  bool offline = false;
  DateTime? savedAt;
  int pending = 0;

  /// Farm whose task list is on screen; used to patch the saved copy.
  String? savedFarm;

  void online() {
    if (!offline) return;
    offline = false;
    notifyListeners();
  }

  void usingSaved(DateTime? at) {
    offline = true;
    savedAt = at;
    notifyListeners();
  }

  void setPending(int n) {
    if (n == pending) return;
    pending = n;
    notifyListeners();
  }
}

/// Saves each successful result; returns the saved copy when the call fails.
class _Cache {
  _Cache(this.store, this.status);
  final KeyValueStore store;
  final OfflineStatus status;

  Future<T> run<T>(
    String key,
    Future<T> Function() live,
    Object? Function(T) encode,
    T Function(Object?) decode,
  ) async {
    try {
      final v = await live();
      status.online();
      await store.write(
        key,
        jsonEncode({'at': DateTime.now().toIso8601String(), 'v': encode(v)}),
      );
      return v;
    } catch (_) {
      final raw = await store.read(key);
      if (raw == null) rethrow;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      status.usingSaved(DateTime.tryParse(m['at'] as String? ?? ''));
      return decode(m['v']);
    }
  }
}

// ---------- Weather ----------

class CachedWeatherSource implements WeatherSource {
  CachedWeatherSource(this.inner, KeyValueStore store, OfflineStatus status)
    : _c = _Cache(store, status);
  final WeatherSource inner;
  final _Cache _c;

  @override
  Future<Forecast> forecast(double lat, double lon) => _c.run(
    'weather.${lat.toStringAsFixed(2)},${lon.toStringAsFixed(2)}',
    () => inner.forecast(lat, lon),
    (f) => [
      for (final h in f.hours)
        [
          h.time.toIso8601String(),
          h.tempC,
          h.humidity,
          h.rainChance,
          h.rainMm,
          h.windKmh,
        ],
    ],
    (v) => Forecast([
      for (final r in (v as List).cast<List>())
        WeatherHour(
          time: DateTime.parse(r[0] as String),
          tempC: (r[1] as num).toDouble(),
          humidity: (r[2] as num).toDouble(),
          rainChance: (r[3] as num).toDouble(),
          rainMm: (r[4] as num).toDouble(),
          windKmh: (r[5] as num).toDouble(),
        ),
    ]),
  );
}

// ---------- Auction prices ----------

class CachedAuctionRepository implements AuctionRepository {
  CachedAuctionRepository(this.inner, KeyValueStore store, OfflineStatus status)
    : _c = _Cache(store, status);
  final AuctionRepository inner;
  final _Cache _c;

  @override
  Future<List<AuctionPrice>> recent(Crop crop, {int days = 30}) => _c.run(
    'auction.${crop.name}.$days',
    () => inner.recent(crop, days: days),
    (list) => [
      for (final p in list)
        {
          'day': p.day.toIso8601String().substring(0, 10),
          'crop': p.crop.name,
          'avg_price': p.avgPrice,
          'max_price': p.maxPrice,
          'lots_sold': p.lotsSold,
          'quantity_kg': p.quantityKg,
          'source': p.source,
        },
    ],
    (v) => [
      for (final r in (v as List))
        AuctionPrice.fromRow(Map<String, dynamic>.from(r as Map)),
    ],
  );
}

// ---------- Workforce (workers are often out of signal in the estate) ----------

Map<String, Object?> _msgToJson(WorkerMessage m) => {
  'id': m.id,
  'sender': m.senderName,
  'fromWorker': m.fromWorker,
  'texts': {for (final e in m.texts.entries) e.key.code: e.value},
  'at': m.createdAt.toIso8601String(),
  'done': m.doneAt?.toIso8601String(),
};

WorkerMessage _msgFromJson(Map<String, dynamic> j) => WorkerMessage(
  id: j['id'] as String,
  senderName: j['sender'] as String,
  fromWorker: j['fromWorker'] as bool,
  texts: {
    for (final e in (j['texts'] as Map).entries)
      AppLang.values.firstWhere((l) => l.code == e.key): e.value as String,
  },
  createdAt: DateTime.parse(j['at'] as String),
  doneAt: j['done'] == null ? null : DateTime.parse(j['done'] as String),
);

/// Reads fall back to the saved copy. Sends, done-marks and check-ins made
/// without signal go to an outbox and are sent on the next successful call.
class CachedWorkforceRepository implements WorkforceRepository {
  CachedWorkforceRepository(this.inner, this.store, this.status)
    : _c = _Cache(store, status);
  final WorkforceRepository inner;
  final KeyValueStore store;
  final OfflineStatus status;
  final _Cache _c;

  static const _outboxKey = 'workforce.outbox';

  Future<List<Map<String, dynamic>>> _outbox() async {
    final raw = await store.read(_outboxKey);
    return raw == null
        ? []
        : (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> _saveOutbox(List<Map<String, dynamic>> box) async {
    await store.write(_outboxKey, jsonEncode(box));
    status.setPending(box.length);
  }

  /// Sends queued actions in order; stops at the first failure.
  Future<void> flush() async {
    final box = await _outbox();
    if (box.isEmpty) return;
    while (box.isNotEmpty) {
      final a = box.first;
      final who = a['who'] == null
          ? null
          : Profile.fromJson(Map<String, dynamic>.from(a['who'] as Map));
      try {
        switch (a['op']) {
          case 'send':
            await inner.send(a['farm'] as String, who!, {
              for (final e in (a['texts'] as Map).entries)
                AppLang.values.firstWhere((l) => l.code == e.key):
                    e.value as String,
            });
          case 'done':
            await inner.markDone(a['id'] as String);
          case 'checkin':
            await inner.checkIn(a['farm'] as String, who!);
        }
      } catch (_) {
        break;
      }
      box.removeAt(0);
    }
    await _saveOutbox(box);
  }

  Future<void> _queue(Map<String, dynamic> action) async {
    final box = await _outbox();
    box.add(action);
    await _saveOutbox(box);
    status.usingSaved(status.savedAt);
  }

  Future<void> _patchSaved(
    String farmId,
    List<WorkerMessage> Function(List<WorkerMessage>) change,
  ) async {
    final key = 'workforce.messages.$farmId';
    final raw = await store.read(key);
    final saved = raw == null
        ? <String, dynamic>{'at': DateTime.now().toIso8601String(), 'v': []}
        : jsonDecode(raw) as Map<String, dynamic>;
    final list = [
      for (final m in (saved['v'] as List))
        _msgFromJson(Map<String, dynamic>.from(m as Map)),
    ];
    saved['v'] = [for (final m in change(list)) _msgToJson(m)];
    await store.write(key, jsonEncode(saved));
  }

  @override
  Future<String?> farmOf(String ownerId) => _c.run(
    'workforce.farmOf.$ownerId',
    () => inner.farmOf(ownerId),
    (v) => v,
    (v) => v as String?,
  );

  @override
  Future<String?> joinCode(String farmId) => _c.run(
    'workforce.code.$farmId',
    () => inner.joinCode(farmId),
    (v) => v,
    (v) => v as String?,
  );

  @override
  Future<String?> workerFarm(String workerId) => _c.run(
    'workforce.workerFarm.$workerId',
    () => inner.workerFarm(workerId),
    (v) => v,
    (v) => v as String?,
  );

  @override
  Future<bool> join(String code, Profile worker) => inner.join(code, worker);

  @override
  Future<List<FarmWorker>> workers(String farmId) => _c.run(
    'workforce.workers.$farmId',
    () => inner.workers(farmId),
    (l) => [
      for (final w in l) [w.id, w.name, w.checkedInToday],
    ],
    (v) => [
      for (final r in (v as List).cast<List>())
        FarmWorker(
          r[0] as String,
          r[1] as String,
          checkedInToday: r[2] as bool,
        ),
    ],
  );

  @override
  Future<List<WorkerMessage>> messages(String farmId) async {
    status.savedFarm = farmId;
    await flush();
    return _c.run(
      'workforce.messages.$farmId',
      () => inner.messages(farmId),
      (l) => [for (final m in l) _msgToJson(m)],
      (v) => [
        for (final m in (v as List))
          _msgFromJson(Map<String, dynamic>.from(m as Map)),
      ],
    );
  }

  @override
  Future<void> send(
    String farmId,
    Profile sender,
    Map<AppLang, String> texts,
  ) async {
    try {
      await flush();
      await inner.send(farmId, sender, texts);
    } catch (_) {
      await _queue({
        'op': 'send',
        'farm': farmId,
        'who': sender.toJson(),
        'texts': {for (final e in texts.entries) e.key.code: e.value},
      });
      await _patchSaved(
        farmId,
        (l) => [
          ...l,
          WorkerMessage(
            id: 'local-${DateTime.now().microsecondsSinceEpoch}',
            senderName: sender.name,
            fromWorker: sender.role.name == 'worker',
            texts: texts,
            createdAt: DateTime.now(),
          ),
        ],
      );
    }
  }

  @override
  Future<void> markDone(String messageId) async {
    try {
      await flush();
      await inner.markDone(messageId);
    } catch (_) {
      await _queue({'op': 'done', 'id': messageId});
      // Show it as done in every saved farm list.
      final farm = status.savedFarm;
      if (farm != null) {
        await _patchSaved(
          farm,
          (l) => [
            for (final m in l)
              m.id == messageId
                  ? WorkerMessage(
                      id: m.id,
                      senderName: m.senderName,
                      fromWorker: m.fromWorker,
                      texts: m.texts,
                      createdAt: m.createdAt,
                      doneAt: DateTime.now(),
                    )
                  : m,
          ],
        );
      }
    }
  }

  @override
  Future<void> checkIn(String farmId, Profile worker) async {
    status.savedFarm = farmId;
    try {
      await flush();
      await inner.checkIn(farmId, worker);
    } catch (_) {
      await _queue({'op': 'checkin', 'farm': farmId, 'who': worker.toJson()});
      await store.write(_checkKey(farmId, worker.id), '1');
    }
  }

  String _checkKey(String farm, String worker) {
    final d = DateTime.now();
    return 'workforce.checkin.$farm.$worker.${d.year}-${d.month}-${d.day}';
  }

  @override
  Future<bool> checkedInToday(String farmId, String workerId) async {
    status.savedFarm = farmId;
    try {
      return await inner.checkedInToday(farmId, workerId);
    } catch (_) {
      return await store.read(_checkKey(farmId, workerId)) != null;
    }
  }
}

/// Thin strip shown at the top of a home screen while offline.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.status, required this.lang});
  final OfflineStatus status;
  final AppLang lang;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: status,
    builder: (context, _) {
      if (!status.offline && status.pending == 0) {
        return const SizedBox.shrink();
      }
      final at = status.savedAt;
      final time = at == null
          ? ''
          : '${at.day}/${at.month} ${at.hour}:${at.minute.toString().padLeft(2, '0')}';
      final parts = [
        if (status.offline) tr('off.banner', lang).replaceAll('{time}', time),
        if (status.pending > 0)
          tr('off.pending', lang).replaceAll('{n}', '${status.pending}'),
      ];
      return Container(
        key: const Key('offline-banner'),
        width: double.infinity,
        color: const Color(0xFFFFF3CD),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.cloud_off, size: 18, color: Color(0xFF8A6D00)),
            const SizedBox(width: 8),
            Expanded(child: Text(parts.join(' · '))),
          ],
        ),
      );
    },
  );
}
