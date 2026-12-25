import 'package:material_ui/material_ui.dart';

import '../common/voice_widgets.dart';

import '../../doctor/diseases.dart';
import '../../doctor/plant_protection_code.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../common/photo_viewer.dart';
import '../inputs/inputs_search_screen.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);
const _red = Color(0xFF9B2C2C);

String _l(Map<AppLang, String> m, AppLang lang) => m[lang] ?? m[AppLang.en]!;

/// "May, Jun, Sep" for a disease's season.
String monthsLabel(List<int> months, AppLang lang) =>
    [for (final m in months) tr('month.$m', lang)].join(', ');

/// Reference photos from the expert's disease library, swipeable.
class DiseasePhotos extends StatelessWidget {
  const DiseasePhotos({super.key, required this.disease, this.height = 200});
  final Disease disease;
  final double height;

  @override
  Widget build(BuildContext context) {
    final photos = disease.photoAssets;
    return SizedBox(
      height: height,
      child: ListView.separated(
        key: Key('photos-${disease.id}'),
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => GestureDetector(
          key: Key('photo-${disease.id}-$i'),
          onTap: () => PhotoViewerScreen.open(
            context,
            photos,
            index: i,
            title: _l(disease.name, AppScope.of(context).lang),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                Image.asset(
                  photos[i],
                  height: height,
                  // Fixed width so the strip doesn't jump while photos load.
                  width: height * 4 / 3,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: height * 4 / 3,
                    height: height,
                    color: context.tint(Color(0xFFDCE7DA)),
                    child: Icon(Icons.eco_outlined, color: context.ink(_green)),
                  ),
                ),
                // Hint that the photo opens bigger.
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.zoom_in,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One medicine with the Code's dose per litre, per 200 L drum and the
/// waiting period before picking. Tap opens store prices.
class PpcProductCard extends StatelessWidget {
  const PpcProductCard({
    super.key,
    required this.name,
    required this.lat,
    required this.lon,
  });

  /// Chemical name as written in the disease entry.
  final String name;
  final double lat;
  final double lon;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = ppcProductFor(name);
    final theme = Theme.of(context);
    final lines = <Widget>[];
    if (p != null) {
      if (p.dose != null) {
        lines.add(
          Text(
            '${p.dose!.label}   ·   ${app.t('ppc.drum')}: ${p.dose!.perDrum.split(' / ').first}',
            key: Key('dose-${p.id}'),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        );
      }
      if (p.changedAt != null) {
        lines.add(
          Text(
            app.t('ppc.changed').replaceAll('{date}', shortDate(p.changedAt!)),
            key: Key('changed-${p.id}'),
            style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
          ),
        );
      }
      if (p.doseNote != null) {
        lines.add(
          Text(_l(p.doseNote!, app.lang), style: theme.textTheme.bodySmall),
        );
      }
      if (p.kind != PpcKind.bio) {
        lines.add(
          Text(
            p.waitDays == null
                ? app.t('ppc.noWait')
                : tr('ppc.wait', app.lang).replaceAll('{n}', '${p.waitDays}'),
            key: Key('wait-${p.id}'),
            style: TextStyle(
              color: p.waitDays == null ? theme.hintColor : context.ink(_red),
              fontSize: 13,
            ),
          ),
        );
      }
    }
    final badge = p == null
        ? null
        : p.bannedInKerala
        ? (app.t('ppc.banned'), _red)
        : p.registered
        ? (app.t('ppc.approved'), _green)
        : p.kind == PpcKind.bio
        ? null
        : (app.t('ppc.codeText'), const Color(0xFF7A5B12));
    return Card(
      child: InkWell(
        key: Key('medicine-$name'),
        borderRadius: BorderRadius.circular(12),
        onTap: p?.bannedInKerala == true
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => InputsSearchScreen(
                    lat: lat,
                    lon: lon,
                    initialQuery: name,
                  ),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                p?.kind == PpcKind.bio
                    ? Icons.spa_outlined
                    : Icons.science_outlined,
                color: context.ink(_green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p?.name ?? name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (badge != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 2),
                        child: Text(
                          badge.$1,
                          style: TextStyle(
                            color: context.ink(badge.$2),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ...lines,
                  ],
                ),
              ),
              if (p?.bannedInKerala != true)
                Icon(Icons.storefront_outlined, color: context.ink(_green)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Code at a glance: approved products and the main rules.
class PpcScreen extends StatelessWidget {
  const PpcScreen({super.key, required this.lat, required this.lon});
  final double lat;
  final double lon;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final head = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('ppc.title')),
        actions: [
          SpeakButton(
            key: const Key('speak-ppc'),
            text: () => [
              app.t('ppc.intro'),
              app.t('ppc.rules'),
              for (final r in ppcRules) _l(r, app.lang),
              app.t('ppc.expert'),
              for (final r in expertRules) _l(r, app.lang),
            ].join('.\n'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(app.t('ppc.intro')),
          const SizedBox(height: 16),
          Text(app.t('ppc.products'), style: head),
          for (final p in ppcProducts)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PpcProductCard(name: p.name, lat: lat, lon: lon),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Text(
                    _l(p.targets, app.lang),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Text(app.t('ppc.rules'), style: head),
          const SizedBox(height: 6),
          for (final (i, r) in ppcRules.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: _green,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 11, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_l(r, app.lang))),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(app.t('ppc.expert'), key: const Key('ppc-expert'), style: head),
          const SizedBox(height: 6),
          for (final r in expertRules)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    size: 20,
                    color: context.ink(_green),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_l(r, app.lang))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            app.t('ppc.src.code'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Day/month/year, for "checked on" lines.
String shortDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
