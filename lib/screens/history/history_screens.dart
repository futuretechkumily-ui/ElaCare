import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../advisory/farm.dart';
import '../../doctor/advisory_cases.dart';
import '../../doctor/diseases.dart';
import '../../doctor/plant_protection_code.dart';
import '../../history/ai_compare.dart';
import '../../history/crop_history.dart';
import '../../history/history_share.dart';
import '../../history/my_advisor.dart';
import '../../l10n/strings.dart';
import '../../soil/soil.dart';
import '../../state/app_state.dart';
import '../../todo/todo.dart' show dayOnly, daysBetween;
import '../../util/format.dart';
import '../common/future_load.dart';
import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../common/photo_viewer.dart';
import '../common/voice_widgets.dart';
import '../dryer/receipt_card.dart' show capturePng;
import '../market/lot_widgets.dart';
import '../trust/trust_widgets.dart';
import '../../trust/trust.dart' show TrustContext;
import 'treatment_fields.dart';
import '../common/app_theme.dart';
import '../common/chat_view.dart';

part 'history_forms.dart';
part 'history_compare.dart';
part 'history_ai_compare.dart';
part 'history_report.dart';
part 'history_share_screens.dart';
part 'my_advisor_screens.dart';

const _green = Color(0xFF1E5B3A);
const _amber = Color(0xFF8A5A00);
const _dueColor = Color(0xFFFFF4E0);

/// Picks one photo; tests put a fake here.
Future<Uint8List?> Function(ImageSource source) pickHistoryPhoto =
    _pickWithPhone;

Future<Uint8List?> _pickWithPhone(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1200,
    maxHeight: 1600,
    imageQuality: 80,
  );
  return file?.readAsBytes();
}

String historyDate(AppState app, DateTime d) =>
    '${d.day} ${app.t('month.${d.month}')} ${d.year}';

String _age(AppState app, int days) => days < 90
    ? app.t('hist.ageDays').replaceAll('{n}', '$days')
    : app.t('hist.ageMonths').replaceAll('{n}', '${(days / 30.44).floor()}');

ImageProvider? _image(HistoryPhoto p) => p.bytes != null
    ? MemoryImage(p.bytes!)
    : p.url != null
    // The link changes every time; the path names the photo for good.
    ? CachedNetworkImageProvider(p.url!, cacheKey: p.path)
    : null;

/// Name of an entry: the disease in the user's language, else as written.
String historyEntryTitle(AppState app, HistoryEntry e) {
  if (e.code != null) {
    for (final d in diseases) {
      if (d.id == e.code) return pickLang(d.name, app.lang);
    }
  }
  return e.title;
}

IconData _entryIcon(HistoryEntryKind k) => switch (k) {
  HistoryEntryKind.photo => Icons.photo_camera_outlined,
  HistoryEntryKind.spray => Icons.sanitizer_outlined,
  HistoryEntryKind.fertilizer => Icons.compost_outlined,
  HistoryEntryKind.disease => Icons.coronavirus_outlined,
  HistoryEntryKind.result => Icons.fact_check_outlined,
  HistoryEntryKind.note => Icons.notes,
  HistoryEntryKind.advice => Icons.support_agent,
  HistoryEntryKind.water => Icons.water_drop_outlined,
};

({IconData icon, Color color}) _outcomeLook(HistoryOutcome o) => switch (o) {
  HistoryOutcome.better => (icon: Icons.trending_up, color: _green),
  HistoryOutcome.same => (icon: Icons.trending_flat, color: _amber),
  HistoryOutcome.worse => (
    icon: Icons.trending_down,
    color: const Color(0xFFB3261E),
  ),
};

/// Short, so that it does not cover a button at the bottom for long.
void _tell(BuildContext context, String key) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(AppScope.of(context).t(key)),
      duration: const Duration(seconds: 2),
    ),
  );
}

String _failKey(Object e) => isNetworkError(e) ? 'hist.needNet' : 'hist.failed';

Future<bool> _confirm(
  BuildContext context,
  String text, {
  String yes = 'hist.yesDelete',
}) async {
  final app = AppScope.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(text),
          actions: [
            TextButton(
              key: const Key('hist-delete-no'),
              onPressed: () => Navigator.of(c).pop(false),
              child: Text(app.t('hist.cancel')),
            ),
            TextButton(
              key: const Key('hist-delete-yes'),
              onPressed: () => Navigator.of(c).pop(true),
              child: Text(app.t(yes)),
            ),
          ],
        ),
      ) ??
      false;
}

/// "Next photo" line of a history, with whether it is due.
({String text, bool due})? _nextPhoto(
  AppState app,
  CropHistory h,
  DateTime today,
) {
  final next = h.nextPhotoOn;
  if (next == null) return null;
  final left = daysBetween(today, next);
  if (left == 0) return (text: app.t('hist.dueToday'), due: true);
  if (left < 0) return (text: app.t('hist.dueLate'), due: true);
  return (
    text:
        '${app.t('hist.nextPhoto').replaceAll('{day}', historyDate(app, next))}'
        ' (${app.t('hist.inDays').replaceAll('{n}', '$left')})',
    due: false,
  );
}

/// Opens the form for a new history, unless the plan's limit is used.
Future<CropHistory?> startHistory(BuildContext context, {DateTime? today}) {
  return Navigator.of(context).push<CropHistory>(
    MaterialPageRoute(builder: (_) => HistoryFormScreen(today: today)),
  );
}

/// Card in Crop Doctor that leads to the histories and says when a photo is
/// due.
class HistoryEntryCard extends StatefulWidget {
  const HistoryEntryCard({super.key, this.today});
  final DateTime? today;

  @override
  State<HistoryEntryCard> createState() => _HistoryEntryCardState();
}

class _HistoryEntryCardState extends State<HistoryEntryCard> {
  List<CropHistory> _due = const [];
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final me = app.profile;
    if (me == null) return;
    final today = widget.today ?? DateTime.now();
    try {
      final all = await app.history.list(me.id);
      if (!mounted) return;
      setState(
        () => _due = [
          for (final h in all)
            if (h.photoDue(today)) h,
        ],
      );
    } catch (_) {
      // Only a hint; the list itself shows errors.
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      color: _due.isEmpty ? null : context.tint(_dueColor),
      child: ListTile(
        key: const Key('history-entry'),
        leading: Icon(Icons.timeline, color: context.ink(_green)),
        title: Text(
          app.t('hist.screenTitle'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          _due.isEmpty
              ? app.t('hist.entryHint')
              : app
                    .t('hist.dueHint')
                    .replaceAll('{names}', _due.map((h) => h.name).join(', ')),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => HistoryListScreen(today: widget.today),
            ),
          );
          if (mounted) await _load();
        },
      ),
    );
  }
}

class HistoryListScreen extends StatefulWidget {
  const HistoryListScreen({super.key, this.today});

  /// For tests.
  final DateTime? today;

  @override
  State<HistoryListScreen> createState() => _HistoryListScreenState();
}

class _HistoryListScreenState extends State<HistoryListScreen>
    with LoadGuard<HistoryListScreen> {
  late final DateTime _today = dayOnly(widget.today ?? DateTime.now());
  List<CropHistory>? _all;
  List<FarmProfile> _farms = const [];
  List<HistoryRequest> _requests = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_all == null) _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final all = await app.history.list(app.profile!.id);
    if (mounted) setState(() => _all = all);
    // Without signal the list still opens.
    var farms = _farms;
    var requests = _requests;
    try {
      farms = await app.farms.list(app.profile!.id);
      requests = await app.historyShare.requests(app.profile!.id);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _farms = farms;
        _requests = requests;
      });
    }
  });

  Future<void> _share({HistoryRequest? request}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ShareHistoryScreen(request: request)),
    );
    if (mounted) await _load();
  }

  Future<void> _decline(HistoryRequest r) async {
    try {
      await AppScope.of(context).historyShare.decline(r);
      if (mounted) await _load();
    } catch (e) {
      if (mounted) _tell(context, _failKey(e));
    }
  }

  Future<void> _open(CropHistory h) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => HistoryScreen(history: h, today: _today),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _new() async {
    final h = await startHistory(context, today: _today);
    if (h != null && mounted) await _open(h);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final all = _all;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('hist.screenTitle')),
        actions: [
          if (all != null && all.isNotEmpty)
            IconButton(
              key: const Key('hist-share-list'),
              tooltip: app.t('hist.shareTitle'),
              icon: const Icon(Icons.share_outlined),
              onPressed: () => _share(),
            ),
        ],
      ),
      floatingActionButton: all == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('hist-new'),
              onPressed: _new,
              icon: const Icon(Icons.add),
              label: Text(app.t('hist.new')),
            ),
      body: all == null
          ? loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  _RequestCards(
                    requests: _requests,
                    onShare: (r) => _share(request: r),
                    onDecline: _decline,
                  ),
                  if (all.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.timeline,
                            size: 56,
                            color: context.ink(_green),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            app.t('hist.empty'),
                            key: const Key('hist-empty'),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  for (final h in all) _card(app, h),
                ],
              ),
            ),
    );
  }

  Widget _card(AppState app, CropHistory h) {
    final next = _nextPhoto(app, h, _today);
    final age = h.ageOn(_today);
    return Card(
      color: next?.due == true ? context.tint(_dueColor) : null,
      child: ListTile(
        key: Key('hist-${h.name}'),
        leading: Icon(
          h.kind == HistoryKind.planting ? Icons.grass : Icons.spa_outlined,
          color: context.ink(_green),
        ),
        title: Text(
          h.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            if (_farmName(_farms, h.farmId) case final f when f.isNotEmpty) f,
            age == null ? app.t('hist.kind.${h.kind.name}') : _age(app, age),
            if (next != null) next.text,
          ].join('\n'),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(h),
      ),
    );
  }
}

/// One plant or plot: what to do next, and everything so far.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.history, this.today});
  final CropHistory history;
  final DateTime? today;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with LoadGuard<HistoryScreen> {
  late final DateTime _today = dayOnly(widget.today ?? DateTime.now());
  late CropHistory _h = widget.history;
  List<HistoryEntry>? _entries;
  bool _busy = false;

  String get _me => AppScope.of(context).profile!.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entries == null) _load();
  }

  Future<void> _load() => guard(() async {
    final list = await AppScope.of(context).history.entries(_me, _h.id);
    if (mounted) setState(() => _entries = list);
  });

  /// Works out the next photo day again and saves it when it changed.
  Future<void> _refreshNext(DateTime? planted) async {
    final repo = AppScope.of(context).history;
    var h = _h.copyWith(plantedOn: planted);
    h = h.copyWith(nextPhotoOn: nextPhotoDay(h, _entries!));
    if (h.nextPhotoOn == _h.nextPhotoOn && h.plantedOn == _h.plantedOn) return;
    await repo.update(_me, h);
    if (mounted) setState(() => _h = h);
  }

  /// Saves [e], then loads the timeline again.
  Future<void> _save(HistoryEntry e) async {
    final repo = AppScope.of(context).history;
    setState(() => _busy = true);
    try {
      await repo.saveEntry(_me, e);
      await _load();
      if (!mounted || _entries == null) return;
      await _refreshNext(e.stage == SetupStage.planted ? e.day : null);
    } catch (x) {
      if (mounted) _tell(context, _failKey(x));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addPhotos() async {
    final stage = nextSetupStage(_h, _entries!);
    final e = await Navigator.of(context).push<HistoryEntry>(
      MaterialPageRoute(
        builder: (_) => AddPhotosScreen(
          history: _h,
          entries: _entries!,
          stage: stage,
          today: _today,
        ),
      ),
    );
    if (e != null && mounted) await _save(e);
  }

  Future<void> _addRecord() async {
    final e = await Navigator.of(context).push<HistoryEntry>(
      MaterialPageRoute(
        builder: (_) => AddRecordScreen(history: _h, today: _today),
      ),
    );
    if (e != null && mounted) await _save(e);
  }

  Future<void> _answer(HistoryEntry about, HistoryOutcome o) => _save(
    HistoryEntry(
      id: newUuid(),
      historyId: _h.id,
      day: _today,
      kind: HistoryEntryKind.result,
      title: about.title,
      code: about.code,
      outcome: o,
      aboutId: about.id,
    ),
  );

  Future<void> _edit() async {
    final h = await Navigator.of(context).push<CropHistory>(
      MaterialPageRoute(
        builder: (_) => HistoryFormScreen(initial: _h, today: _today),
      ),
    );
    if (h == null || !mounted) return;
    setState(() => _h = h);
    if (_entries == null) return;
    try {
      await _refreshNext(null);
    } catch (x) {
      if (mounted) _tell(context, _failKey(x));
    }
  }

  Future<void> _delete() async {
    final app = AppScope.of(context);
    final ok = await _confirm(
      context,
      app.t('hist.deleteQ').replaceAll('{name}', _h.name),
    );
    if (!ok || !mounted) return;
    try {
      await app.history.delete(_me, _h);
      if (mounted) Navigator.of(context).pop();
    } catch (x) {
      if (mounted) _tell(context, _failKey(x));
    }
  }

  Future<void> _deleteEntry(HistoryEntry e) async {
    final app = AppScope.of(context);
    if (!await _confirm(context, app.t('hist.deleteEntryQ')) || !mounted) {
      return;
    }
    try {
      await app.history.deleteEntry(_me, e);
      await _load();
      if (mounted && _entries != null) await _refreshNext(null);
    } catch (x) {
      if (mounted) _tell(context, _failKey(x));
    }
  }

  void _report() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          HistoryReportScreen(history: _h, entries: _entries!, today: _today),
    ),
  );

  void _compare() => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => CompareScreen(entries: _entries!)),
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(
        title: Text(_h.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const Key('hist-share'),
            tooltip: app.t('hist.shareTitle'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => ShareHistoryScreen(history: _h),
              ),
            ),
          ),
          PopupMenuButton<String>(
            key: const Key('hist-menu'),
            onSelected: (v) => switch (v) {
              'edit' => _edit(),
              'report' => _report(),
              _ => _delete(),
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                key: const Key('hist-report'),
                value: 'report',
                enabled: _entries != null,
                child: Text(app.t('rep.menu')),
              ),
              PopupMenuItem(
                key: const Key('hist-edit'),
                value: 'edit',
                child: Text(app.t('hist.edit')),
              ),
              PopupMenuItem(
                key: const Key('hist-delete'),
                value: 'delete',
                child: Text(app.t('hist.delete')),
              ),
            ],
          ),
        ],
      ),
      body: entries == null
          ? loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  _nextCard(app, entries),
                  for (final e in awaitingResult(entries, _today).take(1))
                    _resultCard(app, e),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('hist-add-record'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _busy ? null : _addRecord,
                    icon: const Icon(Icons.edit_note),
                    label: Text(
                      app.t('hist.addRecord'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('hist-compare'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: photoSets(entries).length < 2 ? null : _compare,
                    icon: const Icon(Icons.compare),
                    label: Text(app.t('hist.compare')),
                  ),
                  if (photoSets(entries).length == 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        app.t('hist.compareNeed'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    app.t('hist.timeline'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(app.t('hist.timelineEmpty')),
                    ),
                  for (final e in entries)
                    _EntryCard(
                      key: Key('hist-entry-${e.id}'),
                      history: _h,
                      entry: e,
                      onDelete: () => _deleteEntry(e),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _nextCard(AppState app, List<HistoryEntry> entries) {
    final stage = nextSetupStage(_h, entries);
    final next = _nextPhoto(app, _h, _today);
    final age = _h.ageOn(_today);
    final due = stage != null || next?.due == true;
    return Card(
      key: const Key('hist-next'),
      color: due ? context.tint(_dueColor) : context.tint(Color(0xFFE8F1EA)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (age != null) Text(_age(app, age), key: const Key('hist-age')),
            Text(
              app.t('hist.nextStep'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              stage != null
                  ? app.t('hist.stage.${stage.name}')
                  : next?.text ?? app.t('hist.addPhotos'),
              key: const Key('hist-next-text'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (stage != null || age != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  app.t(
                    stage != null
                        ? 'hist.tip.${stage.name}'
                        : 'hist.care.${careStage(age!)}',
                  ),
                ),
              ),
            const SizedBox(height: 10),
            FilledButton.icon(
              key: const Key('hist-add-photos'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: _green,
              ),
              onPressed: _busy ? null : _addPhotos,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(app.t('hist.addPhotos')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultCard(AppState app, HistoryEntry e) {
    final name = historyEntryTitle(app, e);
    return Card(
      key: const Key('hist-result'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              app
                  .t('hist.resultQ')
                  .replaceAll('{days}', '${daysBetween(e.day, _today)}')
                  .replaceAll(
                    '{what}',
                    name.isEmpty ? app.t('hist.entry.${e.kind.name}') : name,
                  ),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final o in HistoryOutcome.values)
                  ActionChip(
                    key: Key('hist-outcome-${o.name}'),
                    avatar: Icon(
                      _outcomeLook(o).icon,
                      color: _outcomeLook(o).color,
                      size: 20,
                    ),
                    label: Text(app.t('hist.outcome.${o.name}')),
                    onPressed: _busy ? null : () => _answer(e, o),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    super.key,
    required this.history,
    required this.entry,
    this.onDelete,
  });
  final CropHistory history;
  final HistoryEntry entry;

  /// Null for an advisor, who can only read.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final e = entry;
    final age = history.ageOn(e.day);
    final title = historyEntryTitle(app, e);
    final small = Theme.of(context).textTheme.bodySmall;
    final heading = e.stage != null
        ? app.t('hist.stage.${e.stage!.name}')
        : app.t('hist.entry.${e.kind.name}');
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(_entryIcon(e.kind), color: context.ink(_green)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        [
                          historyDate(app, e.day),
                          if (age != null) _age(app, age),
                        ].join(' · '),
                        style: small,
                      ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    key: Key('hist-entry-delete-${e.id}'),
                    tooltip: app.t('hist.yesDelete'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: onDelete,
                  ),
              ],
            ),
            if (title.isNotEmpty) Text(title),
            for (final line in treatmentLines(app, e)) Text(line),
            if (e.outcome case final o?)
              Row(
                children: [
                  Icon(_outcomeLook(o).icon, color: _outcomeLook(o).color),
                  const SizedBox(width: 6),
                  Expanded(child: Text(app.t('hist.outcome.${o.name}'))),
                ],
              ),
            if (e.note.isNotEmpty) Text(e.note),
            if (e.workDayId != null)
              Text(app.t('hist.fromSheet'), style: small),
            if (e.photos.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final p in e.photos.take(3))
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: _Photo(photo: p, set: e.photos),
                        ),
                      ),
                    ),
                  for (var i = e.photos.length; i < 3; i++)
                    const Expanded(child: SizedBox()),
                ],
              ),
            ],
            if (e.pending)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_upload_outlined, size: 18),
                    const SizedBox(width: 6),
                    Expanded(child: Text(app.t('hist.pending'), style: small)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A photo that opens full screen, with the others of [set] beside it.
class _Photo extends StatelessWidget {
  const _Photo({super.key, required this.photo, this.set = const []});
  final HistoryPhoto? photo;
  final List<HistoryPhoto> set;

  @override
  Widget build(BuildContext context) {
    final p = photo;
    final image = p == null ? null : _image(p);
    if (image == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: p == null
              ? Text(
                  AppScope.of(context).t('hist.noPhoto'),
                  textAlign: TextAlign.center,
                )
              : Icon(Icons.image_outlined, color: context.ink(Colors.black45)),
        ),
      );
    }
    return GestureDetector(
      onTap: () {
        final shown = [
          for (final x in set.isEmpty ? [p!] : set)
            if (_image(x) != null) x,
        ];
        PhotoViewerScreen.openImages(context, [
          for (final x in shown) _image(x)!,
        ], index: shown.indexOf(p!));
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image(
          image: ResizeImage.resizeIfNeeded(700, null, image),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: Colors.black12,
            child: Icon(
              Icons.image_outlined,
              color: context.ink(Colors.black45),
            ),
          ),
        ),
      ),
    );
  }
}
