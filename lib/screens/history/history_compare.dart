part of 'history_screens.dart';

/// Photos of two days side by side, with what was done in between.
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key, required this.entries, this.ai = true});
  final List<HistoryEntry> entries;

  /// The owner can ask AI what changed; an advisor viewing a shared
  /// history cannot.
  final bool ai;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

/// Which of [sets] (oldest first) to show first against the newest one: the
/// set nearest to six months before it that shows the same views, else the
/// oldest.
int defaultThen(List<HistoryEntry> sets) {
  final now = sets.last;
  final views = {for (final p in now.photos) p.slot};
  var best = -1;
  var bestGap = 0;
  for (var i = 0; i < sets.length - 1; i++) {
    if ((sets[i].stage == null) != (now.stage == null)) continue;
    if (!sets[i].photos.any((p) => views.contains(p.slot))) continue;
    final gap = (daysBetween(sets[i].day, now.day) - 182).abs();
    if (best < 0 || gap < bestGap) {
      best = i;
      bestGap = gap;
    }
  }
  return best < 0 ? 0 : best;
}

class _CompareScreenState extends State<CompareScreen> {
  late final List<HistoryEntry> _sets = photoSets(widget.entries);
  late int _now = _sets.length - 1;
  late int _then = defaultThen(_sets);

  void _pick(bool then, int i) => setState(() {
    then ? _then = i : _now = i;
    // "Then" is always the earlier one.
    if (_then > _now) {
      final earlier = _now;
      _now = _then;
      _then = earlier;
    }
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final a = _sets[_then];
    final b = _sets[_now];
    final both = [
      for (final s in PhotoSlot.values)
        if (a.photo(s) != null && b.photo(s) != null) s,
    ];
    final pairs = both.isEmpty
        ? [(null, a.photos.first, b.photos.first)]
        : [for (final s in both) (s, a.photo(s)!, b.photo(s)!)];
    final between = [
      for (final e in widget.entries.toList().reversed)
        if (e.kind != HistoryEntryKind.photo &&
            !e.day.isBefore(a.day) &&
            !e.day.isAfter(b.day))
          e,
    ];
    final bold = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('hist.compare'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _dayPick(app, true)),
              const SizedBox(width: 12),
              Expanded(child: _dayPick(app, false)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              app
                  .t('hist.gapDays')
                  .replaceAll('{n}', '${daysBetween(a.day, b.day)}'),
              key: const Key('hist-gap'),
              textAlign: TextAlign.center,
            ),
          ),
          for (final (slot, pa, pb) in pairs) ...[
            if (slot != null && growthSlots.contains(slot))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(app.t('view.${slot.name}')),
              ),
            Row(
              children: [
                for (final (i, p) in [pa, pb].indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 3 / 4,
                      child: _Photo(
                        key: Key('hist-cmp-$i-${slot?.name}'),
                        photo: p,
                        set: [pa, pb],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
          ],
          Text(app.t('hist.between'), style: bold),
          if (between.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(app.t('hist.betweenNone')),
            ),
          for (final e in between)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(_entryIcon(e.kind), color: context.ink(_green)),
              title: Text(
                [
                  app.t('hist.entry.${e.kind.name}'),
                  if (historyEntryTitle(app, e) case final t when t.isNotEmpty)
                    t,
                ].join(': '),
              ),
              subtitle: Text(
                [
                  historyDate(app, e.day),
                  if (e.quantity.isNotEmpty) e.quantity,
                  if (e.outcome != null)
                    app.t('hist.outcome.${e.outcome!.name}'),
                ].join(' · '),
              ),
            ),
          const SizedBox(height: 8),
          if (widget.ai)
            AiCompareCard(
              key: ValueKey('aicmp-${a.id}-${b.id}'),
              historyId: b.historyId,
              then: a,
              now: b,
            ),
        ],
      ),
    );
  }

  Widget _dayPick(AppState app, bool then) => InputDecorator(
    decoration: InputDecoration(
      labelText: app.t(then ? 'hist.then' : 'hist.now'),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        key: Key(then ? 'hist-then' : 'hist-now'),
        isExpanded: true,
        isDense: true,
        itemHeight: null,
        value: then ? _then : _now,
        items: [
          for (final (i, s) in _sets.indexed)
            DropdownMenuItem(
              value: i,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${s.day.day}/${s.day.month}/${s.day.year}'),
              ),
            ),
        ],
        onChanged: (i) {
          if (i != null) _pick(then, i);
        },
      ),
    ),
  );
}
