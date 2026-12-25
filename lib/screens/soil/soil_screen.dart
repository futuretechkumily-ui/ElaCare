import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../advisory/crop_calendar.dart';
import '../../advisory/farm.dart';
import '../../soil/soil.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../inputs/inputs_search_screen.dart';
import '../market/lot_widgets.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);
const _amber = Color(0xFFE08A00);
const _red = Color(0xFFB3261E);

Color _ratingColor(Rating r) => switch (r) {
  Rating.low => _red,
  Rating.medium => _amber,
  Rating.high => _green,
};

Color _phColor(PhBand b) => switch (b) {
  PhBand.veryAcidic => _red,
  PhBand.acidic => _amber,
  PhBand.good => _green,
  PhBand.high => _amber,
};

/// List of the planter's soil reports, newest first.
class SoilScreen extends StatefulWidget {
  const SoilScreen({super.key, required this.lat, required this.lon});
  final double lat;
  final double lon;

  @override
  State<SoilScreen> createState() => _SoilScreenState();
}

class _SoilScreenState extends State<SoilScreen> with LoadGuard<SoilScreen> {
  List<SoilTest>? _tests;
  List<FarmProfile> _farms = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tests == null) _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final t = await app.soil.list(app.profile!.id);
    if (mounted) setState(() => _tests = t);
    try {
      final f = await app.farms.list(app.profile!.id);
      if (mounted) setState(() => _farms = f);
    } catch (_) {} // Only for the farm names.
  });

  /// For a test saved before tests had a farm.
  Future<void> _pickFarm(SoilTest t) async {
    final app = AppScope.of(context);
    final id = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(app.t('hist.farm')),
        children: [
          for (final f in _farms)
            SimpleDialogOption(
              key: Key('soil-pick-${f.id}'),
              onPressed: () => Navigator.of(c).pop(f.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(f.label),
              ),
            ),
        ],
      ),
    );
    if (id == null) return;
    try {
      await app.soil.setFarm(app.profile!.id, t, id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              app.t(isNetworkError(e) ? 'hist.needNet' : 'hist.failed'),
            ),
          ),
        );
      }
      return;
    }
    if (mounted) await _load();
  }

  void _open(SoilTest t) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          SoilResultScreen(test: t, lat: widget.lat, lon: widget.lon),
    ),
  );

  Future<void> _add() async {
    final app = AppScope.of(context);
    final t = await Navigator.of(
      context,
    ).push<SoilTest>(MaterialPageRoute(builder: (_) => const SoilFormScreen()));
    if (t == null) return;
    await app.soil.add(app.profile!.id, t);
    await _load();
    if (mounted) _open(t);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tests = _tests;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('soil.title'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('soil-add'),
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(app.t('soil.add')),
      ),
      body: tests == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : tests.isEmpty
          ? Center(child: Text(app.t('soil.empty')))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                for (final t in tests)
                  Card(
                    child: ListTile(
                      key: Key('soil-${t.id}'),
                      leading: CircleAvatar(
                        backgroundColor: _phColor(phBand(t.ph, t.crop)),
                        foregroundColor:
                            ThemeData.estimateBrightnessForColor(
                                  _phColor(phBand(t.ph, t.crop)),
                                ) ==
                                Brightness.dark
                            ? Colors.white
                            : const Color(0xFF1B1B1B),
                        child: Text(t.ph.toStringAsFixed(1)),
                      ),
                      title: Text(
                        '${app.t('crop.${t.crop.name}')} · ${formatDate(t.testedOn)}',
                      ),
                      // The farm button sits under the text: as a trailing
                      // widget it took the whole width on small phones with
                      // large fonts.
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              app.t('ph.${phBand(t.ph, t.crop).name}'),
                              if (t.lab.isNotEmpty) t.lab,
                              if (_farms
                                      .where((f) => f.id == t.farmId)
                                      .firstOrNull
                                  case final f?)
                                f.label,
                            ].join(' · '),
                          ),
                          if (t.farmId == null && _farms.isNotEmpty)
                            TextButton(
                              key: Key('soil-farm-${t.id}'),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(48, 36),
                              ),
                              onPressed: () => _pickFarm(t),
                              child: Text(app.t('hist.farm')),
                            ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(t),
                    ),
                  ),
              ],
            ),
    );
  }
}

class SoilFormScreen extends StatefulWidget {
  const SoilFormScreen({super.key});

  @override
  State<SoilFormScreen> createState() => _SoilFormScreenState();
}

class _SoilFormScreenState extends State<SoilFormScreen> {
  Crop _crop = Crop.cardamom;
  DateTime _day = DateTime.now();
  final _ph = TextEditingController();
  final _oc = TextEditingController();
  final _p = TextEditingController();
  final _k = TextEditingController();
  final _lab = TextEditingController();
  List<FarmProfile> _farms = const [];
  String? _farmId;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    _loadFarms();
  }

  Future<void> _loadFarms() async {
    final app = AppScope.of(context);
    try {
      final f = await app.farms.list(app.profile!.id);
      if (!mounted) return;
      setState(() {
        _farms = f;
        if (f.length == 1) _farmId = f.single.id;
      });
    } catch (_) {} // The test can be saved without a farm.
  }

  @override
  void dispose() {
    for (final c in [_ph, _oc, _p, _k, _lab]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _num(String key, String label, TextEditingController c) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      key: Key(key),
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final ph = parseNumber(_ph.text);
    final valid = ph != null && ph >= 2 && ph <= 10;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('soil.add'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(app.t('soil.hint')),
          const SizedBox(height: 12),
          SegmentedButton<Crop>(
            segments: [
              for (final c in Crop.values)
                ButtonSegment(value: c, label: Text(app.t('crop.${c.name}'))),
            ],
            selected: {_crop},
            onSelectionChanged: (s) => setState(() => _crop = s.first),
          ),
          const SizedBox(height: 12),
          if (_farms.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              // Built again when the only farm is chosen by itself.
              key: ValueKey('soil-farm-${_farms.length}'),
              isExpanded: true,
              initialValue: _farmId,
              hint: Text(app.t('hist.farmNone')),
              decoration: InputDecoration(labelText: app.t('hist.farm')),
              items: [
                for (final f in _farms)
                  DropdownMenuItem(
                    value: f.id,
                    child: Text(f.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _farmId = v),
            ),
            const SizedBox(height: 10),
          ],
          _num('soil-ph', app.t('soil.ph'), _ph),
          _num('soil-oc', app.t('soil.oc'), _oc),
          _num('soil-p', app.t('soil.p'), _p),
          _num('soil-k', app.t('soil.k'), _k),
          TextField(
            controller: _lab,
            decoration: InputDecoration(labelText: app.t('soil.lab')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _day,
                firstDate: DateTime(2018),
                lastDate: DateTime.now(),
              );
              if (d != null) setState(() => _day = d);
            },
            icon: const Icon(Icons.event),
            label: Text('${app.t('diary.date')}: ${formatDate(_day)}'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('soil-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _green,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: !valid
                ? null
                : () => Navigator.of(context).pop(
                    SoilTest(
                      id: '',
                      testedOn: DateTime(_day.year, _day.month, _day.day),
                      crop: _crop,
                      ph: ph,
                      organicCarbon: parseNumber(_oc.text),
                      phosphorus: parseNumber(_p.text),
                      potassium: parseNumber(_k.text),
                      lab: _lab.text.trim(),
                      farmId: _farmId,
                    ),
                  ),
            child: Text(app.t('soil.save')),
          ),
        ],
      ),
    );
  }
}

class SoilResultScreen extends StatelessWidget {
  const SoilResultScreen({
    super.key,
    required this.test,
    required this.lat,
    required this.lon,
  });
  final SoilTest test;
  final double lat;
  final double lon;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = test;
    final band = phBand(t.ph, t.crop);
    Widget row(
      String label,
      String value,
      String rating,
      Color c,
      String key,
    ) => ListTile(
      key: Key(key),
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(value),
      trailing: Container(
        constraints: const BoxConstraints(maxWidth: 120),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          rating,
          style: TextStyle(color: context.ink(c), fontWeight: FontWeight.w700),
        ),
      ),
    );
    final advice = soilAdvice(t);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('soil.result'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${app.t('crop.${t.crop.name}')} · ${formatDate(t.testedOn)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          row(
            app.t('soil.ph'),
            t.ph.toStringAsFixed(1),
            app.t('ph.${band.name}'),
            _phColor(band),
            'row-ph',
          ),
          if (t.organicCarbon case final v?)
            row(
              app.t('soil.oc'),
              '$v',
              app.t('rating.${rateOrganicCarbon(v).name}'),
              _ratingColor(rateOrganicCarbon(v)),
              'row-oc',
            ),
          if (t.phosphorus case final v?)
            row(
              app.t('soil.p'),
              '$v',
              app.t('rating.${ratePhosphorus(v).name}'),
              _ratingColor(ratePhosphorus(v)),
              'row-p',
            ),
          if (t.potassium case final v?)
            row(
              app.t('soil.k'),
              '$v',
              app.t('rating.${ratePotassium(v).name}'),
              _ratingColor(ratePotassium(v)),
              'row-k',
            ),
          const Divider(height: 24),
          Text(
            app.t('soil.advice'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          for (final a in advice)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    a.urgent ? Icons.priority_high : Icons.check_circle_outline,
                    color: context.ink(a.urgent ? _red : _green),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(app.t(a.key), key: Key('advice-${a.topic}')),
                  ),
                ],
              ),
            ),
          if (band == PhBand.veryAcidic || band == PhBand.acidic)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const Key('find-lime'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InputsSearchScreen(
                      lat: lat,
                      lon: lon,
                      initialQuery: 'Dolomite',
                    ),
                  ),
                ),
                icon: const Icon(Icons.storefront_outlined),
                label: Text(app.t('soil.findLime')),
              ),
            ),
          if (limeGramsPerPlant(t.ph) != null && t.crop == Crop.cardamom)
            _LimeCard(ph: t.ph),
          const SizedBox(height: 16),
          Text(
            app.t('soil.draft'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Total lime for the farm from the expert's per-plant rule.
class _LimeCard extends StatelessWidget {
  const _LimeCard({required this.ph});
  final double ph;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final grams = limeGramsPerPlant(ph)!;
    return Card(
      key: const Key('lime-card'),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FutureBuilder<FarmProfile?>(
          future: app.farms.load(app.profile!.id),
          builder: (context, snap) {
            final plot = snap.data?.crops[Crop.cardamom];
            final count = plot?.plantCount ?? 0;
            final plan = LimePlan(gramsPerPlant: grams, plants: count);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.t('lime.title'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text('$grams g ${app.t('lime.perPlant')}'),
                if (count > 0)
                  Text(
                    '$grams g × $count ${app.t('lime.plants')} = '
                    '${plan.totalKg.toStringAsFixed(plan.totalKg < 10 ? 1 : 0)} kg',
                    key: const Key('lime-total'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.ink(_green),
                    ),
                  )
                else
                  Text(app.t('lime.noFarm')),
                if (count > 0 && plot?.plants == null)
                  Text(
                    app.t('lime.estimated'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (LimePlan.moreLikelyNeeded(ph))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(app.t('lime.more')),
                  ),
                const SizedBox(height: 6),
                Text(app.t('lime.when')),
              ],
            );
          },
        ),
      ),
    );
  }
}
