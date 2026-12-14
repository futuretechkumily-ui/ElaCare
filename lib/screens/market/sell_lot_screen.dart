import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import 'lot_widgets.dart';

/// Planter posts a cardamom lot: photos, quantity, quality and asking price.
class SellLotScreen extends StatefulWidget {
  const SellLotScreen({super.key});

  @override
  State<SellLotScreen> createState() => _SellLotScreenState();
}

class _SellLotScreenState extends State<SellLotScreen> {
  final _form = GlobalKey<FormState>();
  final _qty = TextEditingController();
  final _lw = TextEditingController();
  final _moisture = TextEditingController();
  final _asking = TextEditingController();
  final _place = TextEditingController();
  final List<Uint8List> _photos = [];
  String _size = sizeGrades.first;
  String _colour = lotColours.first;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_qty, _lw, _moisture, _asking, _place]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addPhoto(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _photos.add(bytes));
  }

  String? _required(String? v, AppState app) =>
      (v == null || v.trim().isEmpty) ? app.t('form.required') : null;

  String? _number(
    String? v,
    AppState app, {
    bool required = false,
    double min = 0,
    double max = double.infinity,
  }) {
    if (v == null || v.trim().isEmpty) {
      return required ? app.t('form.required') : null;
    }
    final n = parseNumber(v);
    if (n == null || n <= min || n > max) return app.t('form.number');
    return null;
  }

  Future<void> _submit(AppState app) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      final lot = await app.market.createLot(
        LotDraft(
          quantityKg: parseNumber(_qty.text)!,
          sizeGrade: _size,
          colour: _colour,
          place: _place.text.trim(),
          literWeight: parseNumber(_lw.text)?.round(),
          moisturePct: parseNumber(_moisture.text),
          askingPrice: parseNumber(_asking.text),
          photos: List.of(_photos),
        ),
        app.profile!,
      );
      messenger.showSnackBar(
        SnackBar(content: Text('${app.t('sell.posted')}: ${lot.code}')),
      );
      nav.pop(lot);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('sell.title'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              app.t('sell.photos'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _photos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          LotPhotoView(
                            photo: LotPhoto(bytes: _photos[i]),
                            size: 96,
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: IconButton.filledTonal(
                              iconSize: 16,
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  setState(() => _photos.removeAt(i)),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_photos.length < 4) ...[
                    _AddPhotoButton(
                      icon: Icons.photo_camera_outlined,
                      label: app.t('sell.addPhoto'),
                      onTap: () => _addPhoto(ImageSource.camera),
                    ),
                    const SizedBox(width: 8),
                    _AddPhotoButton(
                      icon: Icons.photo_library_outlined,
                      label: '',
                      onTap: () => _addPhoto(ImageSource.gallery),
                    ),
                  ],
                ],
              ),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('qty'),
                    controller: _qty,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: app.t('lot.quantity'),
                    ),
                    validator: (v) =>
                        _number(v, app, required: true, max: 100000),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _size,
                    decoration: InputDecoration(labelText: app.t('lot.size')),
                    items: [
                      for (final s in sizeGrades)
                        DropdownMenuItem(value: s, child: Text(s)),
                    ],
                    onChanged: (v) => setState(() => _size = v!),
                  ),
                ),
              ],
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('lw'),
                    controller: _lw,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: app.t('lot.literWeight'),
                    ),
                    validator: (v) => _number(v, app, max: 600),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('moisture'),
                    controller: _moisture,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: app.t('lot.moisture'),
                    ),
                    validator: (v) => _number(v, app, max: 40),
                  ),
                ),
              ],
            ),
            gap,
            Text(
              app.t('lot.colour'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final c in lotColours)
                  ChoiceChip(
                    label: Text(app.t('colour.$c')),
                    selected: _colour == c,
                    onSelected: (_) => setState(() => _colour = c),
                  ),
              ],
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('asking'),
                    controller: _asking,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: app.t('lot.asking')),
                    validator: (v) => _number(v, app, max: 100000),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('place'),
                    controller: _place,
                    decoration: InputDecoration(labelText: app.t('lot.place')),
                    validator: (v) => _required(v, app),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('post-lot'),
              onPressed: _busy ? null : () => _submit(app),
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(app.t('sell.post')),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  const _AddPhotoButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon),
          if (label.isNotEmpty)
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
        ],
      ),
    ),
  );
}
