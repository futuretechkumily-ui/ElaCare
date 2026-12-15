import 'package:material_ui/material_ui.dart';

import '../../advisory/crop_calendar.dart';
import '../../advisory/farm.dart';
import '../../advisory/places.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';

/// Planter enters place, crops, plant age and acreage.
class FarmSetupScreen extends StatefulWidget {
  const FarmSetupScreen({super.key, this.initial});
  final FarmProfile? initial;

  @override
  State<FarmSetupScreen> createState() => _FarmSetupScreenState();
}

class _FarmSetupScreenState extends State<FarmSetupScreen> {
  final _form = GlobalKey<FormState>();
  late String _place = widget.initial?.place.name ?? idukkiPlaces.first.name;
  late final Map<Crop, bool> _on = {
    for (final c in Crop.values)
      c: widget.initial?.crops.containsKey(c) ?? c == Crop.cardamom,
  };
  late final Map<Crop, TextEditingController> _age = {
    for (final c in Crop.values)
      c: TextEditingController(
        text: widget.initial?.crops[c]?.ageYears.toString() ?? '',
      ),
  };
  late final Map<Crop, TextEditingController> _acres = {
    for (final c in Crop.values)
      c: TextEditingController(
        text: widget.initial?.crops[c]?.acres.toString() ?? '',
      ),
  };
  late final Map<Crop, TextEditingController> _plants = {
    for (final c in Crop.values)
      c: TextEditingController(
        text: widget.initial?.crops[c]?.plants?.toString() ?? '',
      ),
  };
  String? _error;

  @override
  void dispose() {
    for (final c in [..._age.values, ..._acres.values, ..._plants.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(AppState app) async {
    if (!_on.values.any((v) => v)) {
      setState(() => _error = app.t('farm.pickCrop'));
      return;
    }
    if (!_form.currentState!.validate()) return;
    final farm = FarmProfile(
      place: placeByName(_place),
      crops: {
        for (final c in Crop.values)
          if (_on[c]!)
            c: CropPlot(
              ageYears: parseNumber(_age[c]!.text)!.round(),
              acres: parseNumber(_acres[c]!.text) ?? 0,
              plants: parseNumber(_plants[c]!.text)?.round(),
            ),
      },
    );
    final nav = Navigator.of(context);
    await app.farms.save(app.profile!.id, farm);
    nav.pop(farm);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    String? ageCheck(String? v) {
      final n = parseNumber(v ?? '');
      if (v == null || v.trim().isEmpty) return app.t('form.required');
      return n == null || n < 0 || n > 80 ? app.t('form.number') : null;
    }

    return Scaffold(
      appBar: AppBar(title: Text(app.t('farm.title'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              key: const Key('place'),
              isExpanded: true,
              initialValue: _place,
              decoration: InputDecoration(labelText: app.t('farm.place')),
              items: [
                for (final p in idukkiPlaces)
                  DropdownMenuItem(value: p.name, child: Text(p.name)),
              ],
              onChanged: (v) => setState(() => _place = v!),
            ),
            const SizedBox(height: 16),
            for (final c in Crop.values) ...[
              CheckboxListTile(
                key: Key('crop-${c.name}'),
                contentPadding: EdgeInsets.zero,
                value: _on[c],
                title: Text(
                  app.t('crop.${c.name}'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onChanged: (v) => setState(() {
                  _on[c] = v!;
                  _error = null;
                }),
              ),
              if (_on[c]!)
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: Key('age-${c.name}'),
                        controller: _age[c],
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: app.t('farm.age'),
                        ),
                        validator: ageCheck,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: Key('acres-${c.name}'),
                        controller: _acres[c],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: app.t('farm.acres'),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_on[c]!)
                TextFormField(
                  key: Key('plants-${c.name}'),
                  controller: _plants[c],
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: app.t('farm.plants'),
                    helperText: app.t('farm.plantsHint'),
                  ),
                ),
              const SizedBox(height: 8),
            ],
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('save-farm'),
              onPressed: () => _save(app),
              child: Text(app.t('farm.save')),
            ),
          ],
        ),
      ),
    );
  }
}
