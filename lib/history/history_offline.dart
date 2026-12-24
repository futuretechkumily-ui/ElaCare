import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../offline/offline.dart' show KeyValueStore;
import '../screens/common/load_error.dart' show isNetworkError;
import 'crop_history.dart';

/// Keeps photos on the phone until they are sent.
abstract class PhotoFiles {
  Future<void> write(String name, Uint8List bytes);
  Future<Uint8List?> read(String name);
  Future<void> delete(String name);
}

class MemoryPhotoFiles implements PhotoFiles {
  final Map<String, Uint8List> data = {};
  @override
  Future<void> write(String name, Uint8List bytes) async => data[name] = bytes;
  @override
  Future<Uint8List?> read(String name) async => data[name];
  @override
  Future<void> delete(String name) async => data.remove(name);
}

/// Files in the app's own folder (removed with the app).
class DiskPhotoFiles implements PhotoFiles {
  Future<File> _file(String name) async {
    final dir = Directory(
      '${(await getApplicationSupportDirectory()).path}/history_outbox',
    );
    await dir.create(recursive: true);
    return File('${dir.path}/$name');
  }

  @override
  Future<void> write(String name, Uint8List bytes) async =>
      (await _file(name)).writeAsBytes(bytes, flush: true);

  @override
  Future<Uint8List?> read(String name) async {
    final f = await _file(name);
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<void> delete(String name) async {
    final f = await _file(name);
    if (await f.exists()) await f.delete();
  }
}

/// Lets a farmer without signal see the history and add to it. What cannot
/// be sent is kept on the phone, in order, and sent the next time a history
/// is opened with signal. Starting or deleting a history needs signal.
class OfflineHistoryRepository implements HistoryRepository {
  OfflineHistoryRepository(this.inner, this.store, this.files);
  final HistoryRepository inner;
  final KeyValueStore store;
  final PhotoFiles files;

  String _boxKey(String owner) => 'history.outbox.$owner';
  String _fileName(HistoryPhoto p) => p.path.replaceAll('/', '_');

  /// Changes to the outbox and sends run one after another.
  Future<void> _last = Future.value();
  Future<T> _locked<T>(Future<T> Function() run) {
    final r = _last.then((_) => run());
    _last = r.then((_) {}, onError: (_) {});
    return r;
  }

  Future<List<Map<String, dynamic>>> _box(String owner) async {
    final raw = await store.read(_boxKey(owner));
    return raw == null
        ? []
        : (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> _saveBox(String owner, List<Map<String, dynamic>> box) =>
      store.write(_boxKey(owner), jsonEncode(box));

  static Map<String, dynamic> _row(Map<String, dynamic> a) =>
      Map<String, dynamic>.from(a['row'] as Map);

  /// Adds [op] with [row], replacing an unsent one for the same id.
  Future<void> _queue(String owner, String op, Map<String, dynamic> row) async {
    final box = await _box(owner);
    final item = {'op': op, 'row': row};
    final i = box.indexWhere(
      (a) => a['op'] == op && _row(a)['id'] == row['id'],
    );
    if (i >= 0) {
      box[i] = item;
    } else {
      box.add(item);
    }
    await _saveBox(owner, box);
  }

  Future<HistoryEntry> _withBytes(Map<String, dynamic> row) async {
    final e = HistoryEntry.fromRow(row);
    return e.withPhotos([
      for (final p in e.photos)
        HistoryPhoto(p.slot, p.path, bytes: await files.read(_fileName(p))),
    ], pending: true);
  }

  Future<void> _dropFiles(HistoryEntry e) async {
    for (final p in e.photos) {
      await files.delete(_fileName(p));
    }
  }

  /// Sends what waits. Stops when there is no signal; an entry the server
  /// refuses stays in the box, unless its history or sheet line was deleted.
  Future<void> flush(String owner) => _locked(() => _flush(owner));

  Future<void> _flush(String owner) async {
    final box = await _box(owner);
    if (box.isEmpty) return;
    for (final a in List.of(box)) {
      final row = _row(a);
      try {
        if (a['op'] == 'history') {
          await inner.update(owner, CropHistory.fromRow(row));
        } else {
          final e = await _withBytes(row);
          await inner.saveEntry(owner, e);
          await _dropFiles(e);
        }
      } catch (e) {
        if (isNetworkError(e)) return;
        if (!(e is PostgrestException && e.code == '23503')) continue;
        if (a['op'] == 'entry') await _dropFiles(HistoryEntry.fromRow(row));
      }
      box.remove(a);
      await _saveBox(owner, box);
    }
  }

  /// [live], saved for later; the saved copy when there is no signal.
  Future<List<Map<String, dynamic>>> _cached(
    String key,
    Future<List<Map<String, dynamic>>> Function() live,
  ) async {
    try {
      final rows = await live();
      await store.write(key, jsonEncode(rows));
      return rows;
    } catch (e) {
      final raw = isNetworkError(e) ? await store.read(key) : null;
      if (raw == null) rethrow;
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    }
  }

  @override
  Future<List<CropHistory>> list(String ownerId) async {
    await flush(ownerId);
    final rows = await _cached(
      'history.list.$ownerId',
      () async => [for (final h in await inner.list(ownerId)) h.toRow(ownerId)],
    );
    final waiting = {
      for (final a in await _box(ownerId))
        if (a['op'] == 'history') _row(a)['id']: _row(a),
    };
    return [for (final r in rows) CropHistory.fromRow(waiting[r['id']] ?? r)];
  }

  @override
  Future<int> limit(String ownerId) => inner.limit(ownerId);

  @override
  Future<void> add(String ownerId, CropHistory h) => inner.add(ownerId, h);

  @override
  Future<void> update(String ownerId, CropHistory h) => _locked(() async {
    try {
      await inner.update(ownerId, h);
    } catch (e) {
      if (!isNetworkError(e)) rethrow;
      await _queue(ownerId, 'history', h.toRow(ownerId));
    }
  });

  @override
  Future<void> delete(String ownerId, CropHistory h) => _locked(() async {
    await inner.delete(ownerId, h);
    final box = await _box(ownerId);
    for (final a in List.of(box)) {
      final row = _row(a);
      if (row['id'] != h.id && row['history_id'] != h.id) continue;
      if (a['op'] == 'entry') await _dropFiles(HistoryEntry.fromRow(row));
      box.remove(a);
    }
    await _saveBox(ownerId, box);
  });

  @override
  Future<List<HistoryEntry>> entries(String ownerId, String historyId) async {
    await flush(ownerId);
    // Links are kept beside the rows; an old link still finds the picture
    // the phone has saved.
    final rows = await _cached(
      'history.entries.$historyId',
      () async => [
        for (final e in await inner.entries(ownerId, historyId))
          {
            ...e.toRow(ownerId),
            'urls': [for (final p in e.photos) p.url],
          },
      ],
    );
    final waiting = [
      for (final a in await _box(ownerId))
        if (a['op'] == 'entry' && _row(a)['history_id'] == historyId)
          await _withBytes(_row(a)),
    ];
    final ids = {for (final e in waiting) e.id};
    return newestFirst([
      ...waiting.reversed,
      for (final r in rows)
        if (!ids.contains(r['id'])) _fromSaved(r),
    ]);
  }

  static HistoryEntry _fromSaved(Map<String, dynamic> r) {
    final e = HistoryEntry.fromRow(r);
    final urls = r['urls'] as List;
    return e.withPhotos([
      for (final (i, p) in e.photos.indexed)
        HistoryPhoto(p.slot, p.path, url: urls[i] as String?),
    ]);
  }

  @override
  Future<List<HistoryEntry>> forWorkDay(
    String ownerId,
    String workDayId,
  ) async {
    final waiting = [
      for (final a in await _box(ownerId))
        if (a['op'] == 'entry' && _row(a)['work_day_id'] == workDayId)
          await _withBytes(_row(a)),
    ];
    final ids = {for (final e in waiting) e.id};
    return [
      ...waiting,
      for (final e in await inner.forWorkDay(ownerId, workDayId))
        if (!ids.contains(e.id)) e,
    ];
  }

  @override
  Future<void> saveEntry(String ownerId, HistoryEntry e) => _locked(() async {
    try {
      // Keep the order: an entry may be about one that still waits.
      final waits = (await _box(ownerId))
          .any((a) => a['op'] == 'entry' && _row(a)['id'] == e.aboutId);
      if (!waits) {
        await inner.saveEntry(ownerId, e);
        return;
      }
    } catch (x) {
      if (!isNetworkError(x)) rethrow;
    }
    for (final p in e.photos) {
      if (p.bytes != null) await files.write(_fileName(p), p.bytes!);
    }
    await _queue(ownerId, 'entry', e.toRow(ownerId));
  });

  @override
  Future<void> deleteEntry(String ownerId, HistoryEntry e) => _locked(() async {
    final box = await _box(ownerId);
    final before = box.length;
    box.removeWhere(
      (a) =>
          a['op'] == 'entry' &&
          (_row(a)['id'] == e.id || _row(a)['about_id'] == e.id),
    );
    final waited = box.length < before;
    try {
      await inner.deleteEntry(ownerId, e);
    } catch (x) {
      // Never sent, so nothing to delete on the server.
      if (!(waited && e.pending && isNetworkError(x))) rethrow;
    }
    if (waited) {
      await _dropFiles(e);
      await _saveBox(ownerId, box);
    }
  });
}
