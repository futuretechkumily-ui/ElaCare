part of 'history_screens.dart';

/// Shares picture files; tests replace it.
Future<void> Function(List<XFile> files, String text) shareReportFiles =
    (files, text) async {
      await SharePlus.instance.share(ShareParams(files: files, text: text));
    };

/// Shares plain text; tests replace it.
Future<void> Function(String text) shareReportText = (text) async {
  await SharePlus.instance.share(ShareParams(text: text));
};

/// Counts for the report.
class HistoryTotals {
  HistoryTotals(Iterable<HistoryEntry> entries) {
    for (final e in entries) {
      switch (e.kind) {
        case HistoryEntryKind.photo:
          if (e.photos.isNotEmpty) photoSets++;
        case HistoryEntryKind.spray:
          sprays++;
        case HistoryEntryKind.fertilizer:
          fertilizer++;
        case HistoryEntryKind.water:
          water++;
          litres += e.waterL ?? 0;
        case HistoryEntryKind.disease:
          problems++;
        case HistoryEntryKind.result ||
            HistoryEntryKind.note ||
            HistoryEntryKind.advice:
          break;
      }
      if (e.outcome != null) outcomes[e.outcome!] = outcomes[e.outcome!]! + 1;
    }
  }
  int photoSets = 0;
  int sprays = 0;
  int fertilizer = 0;
  int water = 0;
  double litres = 0;
  int problems = 0;
  final outcomes = {for (final o in HistoryOutcome.values) o: 0};
}

/// One line of the timeline as text: "4 December 2026 · Spray: Quinalphos ·
/// 2 ml/L · Better".
String historyLine(AppState app, HistoryEntry e) => [
  historyDate(app, e.day),
  [
    app.t('hist.entry.${e.kind.name}'),
    if (historyEntryTitle(app, e) case final t when t.isNotEmpty) t,
  ].join(': '),
  if (e.quantity.isNotEmpty) e.quantity.replaceAll('\n', ', '),
  if (e.waterL != null) '${_num(e.waterL!)} L',
  if (e.hours != null) '${_num(e.hours!)} h',
  if (e.outcome != null) app.t('hist.outcome.${e.outcome!.name}'),
].join(' · ');

String _num(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

/// The report as WhatsApp text.
String historyReportText(
  AppState app,
  CropHistory h,
  List<HistoryEntry> entries,
  DateTime today, {
  AiCompare? ai,
}) {
  final t = HistoryTotals(entries);
  final age = h.ageOn(today);
  final done = [
    for (final e in newestFirst(entries))
      if (e.kind != HistoryEntryKind.photo) e,
  ].take(15);
  return [
    '*${app.t('rep.title')}: ${h.name}*',
    app.t('hist.kind.${h.kind.name}'),
    if (h.plantedOn != null)
      '${app.t('rep.planted')}: ${historyDate(app, h.plantedOn!)}'
          '${age == null ? '' : ' (${_age(app, age)})'}',
    '${app.t('rep.made')}: ${historyDate(app, today)}',
    '',
    '${app.t('rep.photoSets')}: ${t.photoSets} · ${app.t('rep.sprays')}: ${t.sprays}'
        ' · ${app.t('rep.fert')}: ${t.fertilizer} · ${app.t('rep.water')}: ${t.water}'
        '${t.litres > 0 ? ' (${_num(t.litres)} L)' : ''}'
        ' · ${app.t('rep.problems')}: ${t.problems}',
    if (ai != null && !ai.sample) ...['', '*${app.t('rep.ai')}*', ai.summary],
    if (done.isNotEmpty) ...[
      '',
      '*${app.t('rep.done')}*',
      for (final e in done) '• ${historyLine(app, e)}',
    ],
    '',
    app.t('rep.footer'),
  ].join('\n');
}

/// A history as one picture (and text) to send on WhatsApp.
class HistoryReportScreen extends StatefulWidget {
  const HistoryReportScreen({
    super.key,
    required this.history,
    required this.entries,
    this.today,
  });
  final CropHistory history;
  final List<HistoryEntry> entries;
  final DateTime? today;

  @override
  State<HistoryReportScreen> createState() => _HistoryReportScreenState();
}

class _HistoryReportScreenState extends State<HistoryReportScreen> {
  final _boundary = GlobalKey();
  late final DateTime _today = dayOnly(widget.today ?? DateTime.now());
  AiCompare? _ai;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(() async {
      try {
        final all = await AppScope.read(context).aiCompare
            .list(widget.history.id);
        if (mounted && all.isNotEmpty) setState(() => _ai = all.first);
      } catch (_) {}
    }());
  }

  Future<void> _sendPicture() async {
    final app = AppScope.read(context);
    setState(() => _busy = true);
    try {
      final png = await capturePng(_boundary);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/elacare_history_${widget.history.id}.png');
      await f.writeAsBytes(png);
      await shareReportFiles([
        XFile(f.path, mimeType: 'image/png'),
      ], '${app.t('rep.title')}: ${widget.history.name}');
    } catch (_) {
      if (mounted) _tell(context, 'hist.failed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('rep.title'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          RepaintBoundary(
            key: _boundary,
            child: LightPicture(
              child: HistoryReportCard(
                history: widget.history,
                entries: widget.entries,
                today: _today,
                ai: _ai,
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('rep-send-picture'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xFF1F8F4E),
            ),
            onPressed: _busy ? null : _sendPicture,
            icon: const Icon(Icons.image_outlined),
            label: Text(app.t('rep.sendImage')),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: const Key('rep-send-text'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => shareReportText(
              historyReportText(
                app,
                widget.history,
                widget.entries,
                _today,
                ai: _ai,
              ),
            ),
            icon: const Icon(Icons.chat_outlined),
            label: Text(app.t('rep.sendText')),
          ),
          const SizedBox(height: 6),
          Text(
            app.t('rep.privacy'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// The picture: always on white, so it reads the same in any chat.
class HistoryReportCard extends StatelessWidget {
  const HistoryReportCard({
    super.key,
    required this.history,
    required this.entries,
    required this.today,
    this.ai,
  });
  final CropHistory history;
  final List<HistoryEntry> entries;
  final DateTime today;
  final AiCompare? ai;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final h = history;
    final t = HistoryTotals(entries);
    final sets = photoSets(entries);
    final first = sets.isEmpty ? null : sets.first;
    final last = sets.length < 2 ? null : sets.last;
    HistoryPhoto? pick(HistoryEntry e) =>
        e.photo(PhotoSlot.wholeClump) ?? e.photos.first;
    final age = h.ageOn(today);
    final done = [
      for (final e in newestFirst(entries))
        if (e.kind != HistoryEntryKind.photo) e,
    ].take(12).toList();
    const ink = Color(0xFF1B1B1B);
    const soft = Color(0xFF5B6B61);
    Widget stat(String key, String value) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: context.ink(_green),
            ),
          ),
          Text(
            app.t(key),
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(fontSize: 11, color: context.ink(soft)),
          ),
        ],
      ),
    );
    Widget photo(HistoryEntry e) => Expanded(
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: _Photo(photo: pick(e)),
          ),
          const SizedBox(height: 4),
          Text(
            historyDate(app, e.day),
            style: TextStyle(fontSize: 12, color: context.ink(ink)),
          ),
        ],
      ),
    );
    return Theme(
      data: ThemeData(brightness: Brightness.light, colorSchemeSeed: _green),
      child: Material(
        key: const Key('rep-card'),
        color: context.tint(Colors.white),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: DefaultTextStyle(
          style: TextStyle(color: context.ink(ink), fontSize: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: _green,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ElaCare · ${app.t('rep.title')}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      h.name,
                      key: const Key('rep-name'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      [
                        app.t('hist.kind.${h.kind.name}'),
                        if (h.plantedOn != null)
                          '${app.t('rep.planted')}: ${historyDate(app, h.plantedOn!)}',
                        if (age != null) _age(app, age),
                      ].join(' · '),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        stat('rep.photoSets', '${t.photoSets}'),
                        stat('rep.sprays', '${t.sprays}'),
                        stat('rep.fert', '${t.fertilizer}'),
                        stat(
                          'rep.water',
                          t.litres > 0 ? '${_num(t.litres)} L' : '${t.water}',
                        ),
                        stat('rep.problems', '${t.problems}'),
                      ],
                    ),
                    if (first != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          photo(first),
                          if (last != null) ...[
                            const SizedBox(width: 8),
                            photo(last),
                          ],
                        ],
                      ),
                      if (last != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            app
                                .t('hist.gapDays')
                                .replaceAll(
                                  '{n}',
                                  '${daysBetween(first.day, last.day)}',
                                ),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: context.ink(soft)),
                          ),
                        ),
                    ],
                    if (ai != null && !ai!.sample) ...[
                      const SizedBox(height: 12),
                      Text(
                        app.t('rep.ai'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(ai!.summary, key: const Key('rep-ai')),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      app.t('rep.done'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (done.isEmpty)
                      Text(
                        app.t('hist.timelineEmpty'),
                        style: TextStyle(color: context.ink(soft)),
                      ),
                    for (final e in done)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _entryIcon(e.kind),
                              size: 16,
                              color: context.ink(_green),
                            ),
                            const SizedBox(width: 6),
                            Expanded(child: Text(historyLine(app, e))),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      '${app.t('rep.made')}: ${historyDate(app, today)} · elacare.in',
                      style: TextStyle(fontSize: 11, color: context.ink(soft)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
