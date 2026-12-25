import 'package:material_ui/material_ui.dart';

import '../../history/crop_history.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';

/// "2" / "2.5".
String shortNumber(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// Names written in one field, one per comma or line.
List<String> splitNames(String text) => [
  for (final n in text.split(RegExp(r'[,\n]')))
    if (n.trim().isNotEmpty) n.trim(),
];

/// A medicine or fertiliser, with the slot that keeps its dose.
typedef Treated = ({Object slot, String name});

List<Treated> treatedNames(String text) => [
  for (final (i, n) in splitNames(text).indexed) (slot: i, name: n),
];

/// How much was given, in lines for the timeline.
List<String> treatmentLines(AppState app, HistoryEntry e) {
  final per = e.litresPerPlant;
  return [
    if (e.method != null) app.t('hist.method.${e.method!.name}'),
    if (e.quantity.isNotEmpty) e.quantity,
    if (e.waterL != null)
      app.t('hist.waterLine').replaceAll('{n}', shortNumber(e.waterL!)),
    if (e.hours != null)
      app.t('hist.hoursLine').replaceAll('{n}', shortNumber(e.hours!)),
    if (e.plants != null)
      app.t('hist.plants').replaceAll('{n}', '${e.plants}') +
          (per == null
              ? ''
              : ' · ${app.t('hist.perPlant').replaceAll('{n}', per.toStringAsFixed(per < 1 ? 2 : 1))}'),
  ];
}

/// What was typed in [TreatmentFields].
class TreatmentInput {
  TreatmentInput({
    String quantity = '',
    double? waterL,
    int? plants,
    double? hours,
    this.method,
    List<Treated> names = const [],
  }) {
    if (waterL != null) water.text = shortNumber(waterL);
    if (plants != null) this.plants.text = '$plants';
    if (hours != null) this.hours.text = shortNumber(hours);
    final all = [for (final t in names) t.name];
    for (final t in names) {
      dose(t.slot).text = doseOf(quantity, all, t.name);
    }
    // Never lose a text that is not in the "name: dose" form.
    if (names.isNotEmpty && _doses.values.every((c) => c.text.isEmpty)) {
      dose(names.first.slot).text = quantity.replaceAll('\n', ', ');
    }
  }

  final Map<Object, TextEditingController> _doses = {};
  final water = TextEditingController();
  final plants = TextEditingController();
  final hours = TextEditingController();
  GiveMethod? method;

  TextEditingController dose(Object slot) =>
      _doses.putIfAbsent(slot, TextEditingController.new);

  double? _number(TextEditingController c, double max) {
    final v = parseNumber(c.text);
    return v == null || v < 0.1 || v > max ? null : v;
  }

  double? get waterL => _number(water, 9999999);
  double? get hoursValue => _number(hours, 999);
  int? get plantCount => _number(plants, 9999999)?.round();

  double? get litresPerPlant {
    final (w, p) = (waterL, plantCount);
    return w == null || p == null || p == 0 ? null : w / p;
  }

  String quantity(List<Treated> names) {
    final q = joinDoses([
      for (final t in names) t.name,
    ], (n) => dose(names.firstWhere((t) => t.name == n).slot).text);
    return q.length > 500 ? q.substring(0, 500) : q;
  }

  void dispose() {
    for (final c in [..._doses.values, water, plants, hours]) {
      c.dispose();
    }
  }
}

/// Dose of each medicine, water in all and number of plants. The app works
/// out the litres per plant.
class TreatmentFields extends StatelessWidget {
  const TreatmentFields({
    super.key,
    required this.input,
    required this.kind,
    required this.names,
    required this.onChanged,
  });
  final TreatmentInput input;

  /// Spray, fertilizer or water.
  final HistoryEntryKind kind;
  final List<Treated> names;
  final VoidCallback onChanged;

  Widget _number(String key, String label, TextEditingController c) =>
      TextField(
        key: Key(key),
        controller: c,
        maxLength: 9,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, counterText: ''),
        onChanged: (_) => onChanged(),
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final perPlant =
        kind == HistoryEntryKind.fertilizer && input.method != GiveMethod.leaf;
    final label = app.t(perPlant ? 'hist.dosePlant' : 'hist.doseLitre');
    final per = input.litresPerPlant;
    final water = _number('hist-water', app.t('hist.waterTotal'), input.water);
    final plants = _number(
      'hist-plants',
      app.t('hist.plantCount'),
      input.plants,
    );
    // Large letters on a small phone: one below the other.
    final media = MediaQuery.of(context);
    final narrow = media.size.width / media.textScaler.scale(1) < 330;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (kind == HistoryEntryKind.fertilizer) ...[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final m in GiveMethod.values)
                ChoiceChip(
                  key: Key('hist-method-${m.name}'),
                  label: Text(app.t('hist.method.${m.name}')),
                  selected: (input.method ?? GiveMethod.soil) == m,
                  onSelected: (_) {
                    input.method = m;
                    onChanged();
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (kind != HistoryEntryKind.water)
          for (final (i, t) in names.indexed) ...[
            TextField(
              key: Key('hist-dose-$i'),
              controller: input.dose(t.slot),
              maxLength: 100,
              decoration: InputDecoration(
                labelText: names.length < 2 ? label : '${t.name}: $label',
                hintText: perPlant ? '100 g' : '2 ml',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
          ],
        if (narrow) ...[
          water,
          const SizedBox(height: 12),
          plants,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: water),
              const SizedBox(width: 12),
              Expanded(child: plants),
            ],
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: per == null
              ? Text(app.t('hist.barrelHint'), style: small)
              : Text(
                  app
                      .t('hist.perPlant')
                      .replaceAll('{n}', per.toStringAsFixed(per < 1 ? 2 : 1)),
                  key: const Key('hist-per-plant'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
        ),
        if (kind == HistoryEntryKind.water) ...[
          const SizedBox(height: 12),
          _number('hist-hours', app.t('hist.hours'), input.hours),
        ],
      ],
    );
  }
}
