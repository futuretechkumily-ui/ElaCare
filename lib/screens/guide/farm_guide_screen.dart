import 'package:material_ui/material_ui.dart';

import '../../guide/farm_guide.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../inputs/inputs_search_screen.dart';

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
      final subtitle = p.remedies.isNotEmpty
          ? '${p.remedies.length} ${app.t('guide.options')}'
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
                builder: (_) => GuideProblemScreen(problem: p, lat: lat, lon: lon),
              ),
            ),
          ),
        ),
      );
    }
    return ListView(padding: const EdgeInsets.all(12), children: rows);
  }
}

class GuideProblemScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = problem;
    Widget chem(String name) => ActionChip(
      key: Key('guide-chem-$name'),
      avatar: const Icon(Icons.storefront_outlined, size: 18, color: _green),
      label: Text(name),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              InputsSearchScreen(lat: lat, lon: lon, initialQuery: name),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(_l(p.name, app))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            key: const Key('guide-draft'),
            color: const Color(0xFFFFF4E0),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                app.t('guide.draftNote'),
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (p.remedies.isEmpty && p.items.isEmpty)
            Card(
              child: ListTile(
                key: const Key('guide-pending'),
                leading: const Icon(Icons.hourglass_empty, color: _green),
                title: Text(app.t('guide.pending')),
              ),
            ),
          if (p.items.isNotEmpty) ...[
            Text(
              app.t('guide.items'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final i in p.items) chem(i)]),
          ],
          if (p.remedies.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(app.t('guide.tapToFind')),
            ),
          for (final (i, r) in p.remedies.indexed)
            Card(
              key: Key('guide-option-${i + 1}'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${app.t('guide.option')} ${i + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _green,
                      ),
                    ),
                    const SizedBox(height: 6),
                    chem(r.main),
                    if (r.partners.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        r.partners.length > 1
                            ? app.t('guide.oneOf')
                            : app.t('guide.with'),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [for (final x in r.partners) chem(x)],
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
                    const SizedBox(height: 6),
                    Text(
                      r.dose == null
                          ? app.t('guide.doseTbd')
                          : '${app.t('guide.dose')}: ${r.dose}',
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
