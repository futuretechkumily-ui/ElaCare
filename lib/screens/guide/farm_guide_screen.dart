import 'package:material_ui/material_ui.dart';

import '../common/voice_widgets.dart';

import '../../guide/farm_guide.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../inputs/inputs_search_screen.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

String _l(Map<AppLang, String> m, AppState app) =>
    m[app.lang] ?? m[AppLang.en] ?? '';

/// Pick a category, then a pest, disease or nutrient group.
class FarmGuideScreen extends StatelessWidget {
  const FarmGuideScreen({super.key, required this.lat, required this.lon});
  final double lat;
  final double lon;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return DefaultTabController(
      length: GuideCategory.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.t('guide.title')),
          bottom: TabBar(
            tabs: [
              for (final c in GuideCategory.values)
                Tab(
                  key: Key('guide-tab-${c.name}'),
                  text: app.t('guide.cat.${c.name}'),
                ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final c in GuideCategory.values) _list(context, app, c),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, AppState app, GuideCategory c) {
    final rows = <Widget>[];
    String? group;
    for (final p in problemsIn(c)) {
      if (p.group != group && p.group != null) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
            child: Text(
              app.t(p.group!),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );
      }
      group = p.group;
      final subtitle = p.options.isNotEmpty
          ? '${p.options.length} ${app.t('guide.options')}'
          : p.items.isNotEmpty
          ? p.items.join(', ')
          : app.t('guide.pending');
      rows.add(
        Card(
          child: ListTile(
            key: Key('guide-${p.id}'),
            title: Text(_l(p.name, app)),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    GuideProblemScreen(problem: p, lat: lat, lon: lon),
              ),
            ),
          ),
        ),
      );
    }
    if (c != GuideCategory.insect) {
      rows.insert(
        0,
        Card(
          key: const Key('guide-lime-first'),
          color: context.tint(Color(0xFFFFF4E0)),
          child: ListTile(
            leading: Icon(Icons.priority_high, color: context.ink(_green)),
            title: Text(app.t('guide.limeFirst')),
          ),
        ),
      );
    }
    return ListView(padding: const EdgeInsets.all(12), children: rows);
  }
}

class GuideProblemScreen extends StatefulWidget {
  const GuideProblemScreen({
    super.key,
    required this.problem,
    required this.lat,
    required this.lon,
  });
  final GuideProblem problem;
  final double lat;
  final double lon;

  @override
  State<GuideProblemScreen> createState() => _GuideProblemScreenState();
}

class _GuideProblemScreenState extends State<GuideProblemScreen> {
  TreatmentHistory? _history;
  final Set<String> _applied = {};
  String? _lastSpray;
  final _drums = TextEditingController();

  @override
  void dispose() {
    _drums.dispose();
    super.dispose();
  }

  Widget _askHistory(AppState app) {
    final title = Theme.of(context).textTheme.titleSmall;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          app.t('hist.title'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(app.t('hist.applied'), style: title),
        Wrap(
          spacing: 8,
          children: [
            for (final o in TreatmentHistory.options)
              FilterChip(
                key: Key('hist-$o'),
                label: Text(app.t('hist.a.$o')),
                selected: _applied.contains(o),
                onSelected: (on) => setState(() {
                  if (o == 'nothing') _applied.clear();
                  if (o != 'nothing') _applied.remove('nothing');
                  on ? _applied.add(o) : _applied.remove(o);
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(app.t('hist.lastSpray'), style: title),
        Wrap(
          spacing: 8,
          children: [
            for (final a in TreatmentHistory.sprayAges)
              ChoiceChip(
                key: Key('hist-spray-$a'),
                label: Text(app.t('hist.s.$a')),
                selected: _lastSpray == a,
                onSelected: (on) => setState(() => _lastSpray = on ? a : null),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('hist-drums'),
          controller: _drums,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: app.t('hist.drums')),
        ),
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('hist-continue'),
          onPressed: () => setState(
            () => _history = TreatmentHistory(
              applied: Set.of(_applied),
              lastSpray: _lastSpray,
              drumsPerRound: int.tryParse(_drums.text.trim()),
            ),
          ),
          child: Text(app.t('hist.continue')),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = widget.problem;
    final lat = widget.lat;
    final lon = widget.lon;
    final options = p.options;
    if (options.isNotEmpty && _history == null) {
      return Scaffold(
        appBar: AppBar(title: Text(_l(p.name, app))),
        body: _askHistory(app),
      );
    }
    final h = _history;
    Widget chem(String name, [Dose? dose]) => ActionChip(
      key: Key('guide-chem-$name'),
      avatar: Icon(
        Icons.storefront_outlined,
        size: 18,
        color: context.ink(_green),
      ),
      label: Text(dose == null ? name : '$name  ·  ${dose.label}'),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              InputsSearchScreen(lat: lat, lon: lon, initialQuery: name),
        ),
      ),
    );
    String speech() {
      final lines = <String>[_l(p.name, app)];
      if (p.notes.isNotEmpty) lines.add(_l(p.notes, app));
      if (p.items.isNotEmpty) lines.add(p.items.join(', '));
      for (final (i, r) in options.indexed) {
        String named(String n) {
          final d = r.doses[n];
          return d == null ? n : '$n, ${d.label}';
        }

        lines.add(
          [
            '${app.t('guide.option')} ${i + 1}: ${named(r.main)}',
            if (r.partners.isNotEmpty)
              '${r.together
                      ? app.t('guide.withAll')
                      : r.partners.length > 1
                      ? app.t('guide.oneOf')
                      : app.t('guide.with')} '
                  '${r.partners.map(named).join(', ')}',
            if (r.note.isNotEmpty) _l(r.note, app),
            if (r.dose != null) '${app.t('guide.dose')}: ${r.dose!.label}',
          ].join('. '),
        );
      }
      return lines.join('.\n');
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_l(p.name, app)),
        actions: [SpeakButton(key: const Key('speak-guide'), text: speech)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            key: const Key('guide-draft'),
            color: context.tint(Color(0xFFFFF4E0)),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                app.t('guide.draftNote'),
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (h != null) ...[
            Text(
              '${app.t('hist.youSaid')}: '
              '${[for (final a in h.applied) app.t('hist.a.$a'), if (h.lastSpray != null) app.t('hist.s.${h.lastSpray}'), if (h.drumsPerRound != null) '${h.drumsPerRound} × 200 L'].join(', ')}',
              key: const Key('hist-summary'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (h.sprayedRecently)
              Card(
                key: const Key('hist-recent'),
                color: context.tint(Color(0xFFFDECEC)),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(app.t('hist.recent')),
                ),
              ),
            if (h.drumsPerRound != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(app.t('hist.drumsNote')),
              ),
            const SizedBox(height: 8),
          ],
          if (p.notes.isNotEmpty)
            Card(
              key: const Key('guide-notes'),
              color: context.tint(Color(0xFFE8F1EA)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_l(p.notes, app)),
              ),
            ),
          if (options.isEmpty && p.items.isEmpty && p.notes.isEmpty)
            Card(
              child: ListTile(
                key: const Key('guide-pending'),
                leading: Icon(
                  Icons.hourglass_empty,
                  color: context.ink(_green),
                ),
                title: Text(app.t('guide.pending')),
              ),
            ),
          if (p.items.isNotEmpty) ...[
            Text(
              app.t('guide.items'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final i in p.items) chem(i)],
            ),
          ],
          if (options.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(app.t('guide.tapToFind')),
            ),
          for (final (i, r) in options.indexed)
            Card(
              key: Key('guide-option-${i + 1}'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${app.t('guide.option')} ${i + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: context.ink(_green),
                      ),
                    ),
                    const SizedBox(height: 6),
                    chem(r.main, r.doses[r.main]),
                    if (r.partners.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        r.together
                            ? app.t('guide.withAll')
                            : r.partners.length > 1
                            ? app.t('guide.oneOf')
                            : app.t('guide.with'),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final x in r.partners) chem(x, r.doses[x]),
                        ],
                      ),
                    ],
                    if (r.partnersPending)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          app.t('guide.partnerPending'),
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ),
                    if (r.note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _l(r.note, app),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    const SizedBox(height: 6),
                    if (r.dose != null || r.doses.isEmpty && r.note.isEmpty)
                      Text(
                        r.dose == null
                            ? app.t('guide.doseTbd')
                            : '${app.t('guide.dose')}: ${r.dose!.label}'
                                  '${r.dose!.litres == 200 ? '' : ' (${r.dose!.perDrum})'}',
                        style: const TextStyle(fontSize: 13),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
