import 'package:material_ui/material_ui.dart';

import '../../advisory/crop_calendar.dart';
import '../../advisory/farm.dart';
import '../../advisory/places.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import 'map_pick_screen.dart';

/// Planter enters place, crops, plant age and acreage.
class FarmSetupScreen extends StatefulWidget {
  const FarmSetupScreen({super.key, this.initial, this.canDelete = false});
  final FarmProfile? initial;

  /// Only when the planter has more than one farm.
  final bool canDelete;

  @override
  State<FarmSetupScreen> createState() => _FarmSetupScreenState();
}

class _FarmSetupScreenState extends State<FarmSetupScreen> {
  final _form = GlobalKey<FormState>();
  late Place _point = widget.initial?.place ?? idukkiPlaces.first;
  late final _placeName = TextEditingController(text: _point.name);
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  bool _pickedOnMap = false;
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
    for (final c in [
      _placeName,
      _name,
      ..._age.values,
      ..._acres.values,
      ..._plants.values,
    ]) {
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
    final typed = _placeName.text.trim();
    final known = idukkiPlaces.where((p) => p.name == typed);
    // A known town keeps its own point unless the planter picked the map.
    final place = !_pickedOnMap && known.isNotEmpty
        ? known.first
        : Place(typed, _point.lat, _point.lon);
    final farm = FarmProfile(
      id: widget.initial?.id,
      name: _name.text.trim().isEmpty ? null : _name.text.trim(),
      place: place,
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
    final saved = await app.farms.save(app.profile!.id, farm);
    app.farms.activeId = saved.id;
    nav.pop(saved);
  }

  Future<void> _pickOnMap() async {
    final picked = await Navigator.of(context).push<Place>(
      MaterialPageRoute(builder: (_) => MapPickScreen(start: _point)),
    );
    if (picked == null) return;
    setState(() {
      final oldAuto =
          _placeName.text.trim().isEmpty ||
          idukkiPlaces.any((p) => p.name == _placeName.text.trim());
      _point = picked;
      _pickedOnMap = true;
      if (oldAuto) _placeName.text = picked.name;
    });
  }

  Future<void> _delete(AppState app) async {
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(app.t('farm.deleteAsk')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.t('cancel.short')),
          ),
          FilledButton(
            key: const Key('farm-delete-yes'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('farm.delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.farms.delete(app.profile!.id, widget.initial!.id!);
    if (app.farms.activeId == widget.initial!.id) app.farms.activeId = null;
    nav.pop();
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
            TextFormField(
              key: const Key('farm-name'),
              controller: _name,
              decoration: InputDecoration(labelText: app.t('farm.name')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('farm-place'),
              controller: _placeName,
              decoration: InputDecoration(
                labelText: app.t('farm.placeName'),
                suffixIcon: PopupMenuButton<String>(
                  key: const Key('farm-town'),
                  icon: const Icon(Icons.arrow_drop_down),
                  onSelected: (v) => setState(() {
                    _placeName.text = v;
                    _point = placeByName(v);
                    _pickedOnMap = false;
                  }),
                  itemBuilder: (_) => [
                    for (final p in placesSorted(app.lang.name))
                      PopupMenuItem(
                        value: p.name,
                        child: Text(placeLabel(p.name, app.lang.name)),
                      ),
                  ],
                ),
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? app.t('form.required') : null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Flexible(
                  child: OutlinedButton.icon(
                    key: const Key('pick-map'),
                    onPressed: _pickOnMap,
                    icon: const Icon(Icons.map_outlined),
                    label: Text(app.t('farm.pickMap')),
                  ),
                ),
                const SizedBox(width: 10),
                if (_pickedOnMap ||
                    !idukkiPlaces.any((p) => p.name == _point.name))
                  Expanded(
                    child: Text(
                      '📍 ${_point.lat.toStringAsFixed(4)}, '
                      '${_point.lon.toStringAsFixed(4)}',
                      key: const Key('farm-point'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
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
              if (_on[c]!) const SizedBox(height: 12),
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
            if (widget.initial?.id != null && widget.canDelete) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('farm-delete'),
                onPressed: () => _delete(app),
                icon: const Icon(Icons.delete_outline),
                label: Text(app.t('farm.delete')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
