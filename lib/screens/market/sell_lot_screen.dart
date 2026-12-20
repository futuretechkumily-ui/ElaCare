import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/extras.dart';
import '../../advisory/crop_calendar.dart';
import '../../auction/auction.dart';
import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import 'lot_widgets.dart';

/// Planter posts a cardamom lot: photos, quantity, quality and asking price.
class SellLotScreen extends StatefulWidget {
  const SellLotScreen({super.key, this.kind = lotKindPlanter});

  /// [lotKindB2b]: a dealer's lot for B2B buyers from other states.
  final String kind;

  @override
  State<SellLotScreen> createState() => _SellLotScreenState();
}

class _SellLotScreenState extends State<SellLotScreen> {
  final _form = GlobalKey<FormState>();
  final _qty = TextEditingController();
  final _lw = TextEditingController(
    text: '${typicalLiterWeight[sizeGrades.first]}',
  );
  final _moisture = TextEditingController(
    text: typicalMoisturePct.toStringAsFixed(0),
  );
  final _asking = TextEditingController();
  final _place = TextEditingController();
  final List<Uint8List> _photos = [];
  String _crop = lotCropCardamom;
  String _size = sizeGrades.first;
  String _colour = lotColours.first;
  bool _busy = false;
  bool _lwEdited = false;
  bool _askingEdited = false;
  AuctionPrice? _auction;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _loadDefaults(AppScope.of(context));
  }

  /// Fills the expected price with the latest auction average (normally
  /// yesterday's) and the place with the planter's farm place.
  Future<void> _loadDefaults(AppState app) async {
    final crop = _crop;
    try {
      final prices = await app.auction.recent(
        crop == lotCropPepper ? Crop.pepper : Crop.cardamom,
        days: 7,
      );
      if (!mounted || prices.isEmpty || crop != _crop) return;
      setState(() {
        _auction = prices.first;
        if (!_askingEdited && _asking.text.isEmpty) {
          _asking.text = prices.first.avgPrice.round().toString();
        }
      });
    } catch (_) {
      // No price available offline: the planter types it.
    }
  }

  void _setSize(String v) {
    setState(() {
      _size = v;
      if (!_lwEdited) _lw.text = '${literWeightFor(_crop, v) ?? ''}';
    });
  }

  /// Cardamom or pepper: grades, typical weights and the price change.
  void _setCrop(String crop) {
    if (crop == _crop) return;
    setState(() {
      _crop = crop;
      _size = gradesFor(crop).first;
      _lwEdited = false;
      _lw.text = '${literWeightFor(crop, _size) ?? ''}';
      _moisture.text = moistureFor(crop).toStringAsFixed(0);
      _auction = null;
      if (!_askingEdited) _asking.clear();
    });
    _loadDefaults(AppScope.of(context));
  }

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
      // Big enough for buyers to zoom in on the pods.
      maxWidth: 2400,
      imageQuality: 85,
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
          colour: _crop == lotCropPepper ? 'mixed' : _colour,
          place: _place.text.trim(),
          literWeight: parseNumber(_lw.text)?.round(),
          moisturePct: parseNumber(_moisture.text),
          askingPrice: parseNumber(_asking.text),
          photos: List.of(_photos),
          kind: widget.kind,
          crop: _crop,
        ),
        app.profile!,
      );
      messenger.showSnackBar(
        SnackBar(content: Text('${app.t('sell.posted')}: ${lot.code}')),
      );
      nav.pop(lot);
    } catch (e) {
      final err = mapDbError(e);
      final code = err is ExtrasException ? err.code : null;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            code == 'gst_required'
                ? app.t('gst.needed')
                : code == 'b2b_dealer_only'
                ? app.t('b2b.wrongMarket')
                : app.t('error.generic'),
          ),
        ),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          app.t(widget.kind == lotKindB2b ? 'b2b.sell' : 'sell.title'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              key: const Key('sell-crop'),
              segments: [
                for (final c in lotCrops)
                  ButtonSegment(
                    value: c,
                    label: Text(app.t('crop.$c'), key: Key('sell-crop-$c')),
                  ),
              ],
              selected: {_crop},
              onSelectionChanged: (v) => _setCrop(v.first),
            ),
            const SizedBox(height: 12),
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
                    key: ValueKey('size-$_crop'),
                    isExpanded: true,
                    initialValue: _size,
                    decoration: InputDecoration(labelText: app.t('lot.size')),
                    items: [
                      for (final s in gradesFor(_crop))
                        DropdownMenuItem(value: s, child: Text(s)),
                    ],
                    onChanged: (v) => _setSize(v!),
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
                    onChanged: (_) => _lwEdited = true,
                    decoration: InputDecoration(
                      labelText: app.t('lot.literWeight'),
                      helperText: app.t('sell.typical'),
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
                      helperText: app.t('sell.typical'),
                    ),
                    validator: (v) => _number(v, app, max: 40),
                  ),
                ),
              ],
            ),
            if (_crop == lotCropCardamom) ...[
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
            ],
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('asking'),
                    controller: _asking,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _askingEdited = true,
                    decoration: InputDecoration(
                      labelText: app.t('lot.asking'),
                      helperText: _auction == null
                          ? null
                          : '${app.t('sell.auctionAvg')} '
                                '${_auction!.day.day}/${_auction!.day.month}',
                      helperMaxLines: 2,
                    ),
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
