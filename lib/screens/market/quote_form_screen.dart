import 'package:material_ui/material_ui.dart';

import '../../account/extras.dart';
import '../account/extras_screens.dart';

import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import 'lot_widgets.dart';
import '../common/app_theme.dart';

/// Buyer quotes a price per kg for a lot.
class QuoteFormScreen extends StatefulWidget {
  const QuoteFormScreen({super.key, required this.lot});
  final Lot lot;

  @override
  State<QuoteFormScreen> createState() => _QuoteFormScreenState();
}

class _QuoteFormScreenState extends State<QuoteFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _price = TextEditingController(
    text: widget.lot.askingPrice?.round().toString() ?? '',
  );
  late final _qty = TextEditingController(
    text: widget.lot.quantityKg.round().toString(),
  );
  late DateTime _pickup = DateTime.now().add(const Duration(days: 2));
  int _validHours = 8;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _price.addListener(() => setState(() {}));
    _qty.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _price.dispose();
    _qty.dispose();
    super.dispose();
  }

  String? _number(String? v, AppState app, double max) {
    final n = parseNumber(v ?? '');
    if (v == null || v.trim().isEmpty) return app.t('form.required');
    if (n == null || n <= 0 || n > max) return app.t('form.number');
    return null;
  }

  Future<void> _submit(AppState app) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await app.market.submitQuote(
        QuoteDraft(
          lotId: widget.lot.id,
          pricePerKg: parseNumber(_price.text)!,
          quantityKg: parseNumber(_qty.text)!,
          pickupDate: _pickup,
          validUntil: DateTime.now().add(Duration(hours: _validHours)),
        ),
        app.profile!,
      );
      messenger.showSnackBar(SnackBar(content: Text(app.t('buyer.sent'))));
      nav.pop(true);
    } catch (e) {
      final err = mapDbError(e);
      final code = err is ExtrasException ? err.code : null;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            code == 'gst_required'
                ? app.t('gst.needed')
                : code == 'own_lot'
                ? app.t('pv.ownLot')
                : code == 'wrong_market'
                ? app.t('b2b.wrongMarket')
                : app.t('error.generic'),
          ),
          action: code == 'gst_required'
              ? SnackBarAction(
                  label: app.t('gst.title'),
                  onPressed: () => nav.push(
                    MaterialPageRoute(builder: (_) => const GstScreen()),
                  ),
                )
              : null,
        ),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final price = parseNumber(_price.text);
    final qty = parseNumber(_qty.text);
    const brown = Color(0xFF5A3D0E);
    return Scaffold(
      appBar: AppBar(
        title: Text('${app.t('buyer.quote')} · ${widget.lot.code}'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            LotPhotoStrip(lot: widget.lot),
            const SizedBox(height: 8),
            LotCard(lot: widget.lot, showOwner: true),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('price'),
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: app.t('buyer.price'),
                    ),
                    validator: (v) => _number(v, app, 100000),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('quote-qty'),
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: app.t('lot.quantity'),
                    ),
                    validator: (v) => _number(v, app, widget.lot.quantityKg),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: ValueKey('pickup-${_pickup.toIso8601String()}'),
                    readOnly: true,
                    initialValue: formatDate(_pickup),
                    decoration: InputDecoration(
                      labelText: app.t('buyer.pickup'),
                      suffixIcon: const Icon(Icons.event_outlined),
                    ),
                    onTap: () async {
                      final now = DateTime.now();
                      final d = await showDatePicker(
                        context: context,
                        firstDate: now,
                        lastDate: now.add(const Duration(days: 30)),
                        initialDate: _pickup,
                      );
                      if (d != null) setState(() => _pickup = d);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _validHours,
                    decoration: InputDecoration(
                      labelText: app.t('buyer.validHours'),
                    ),
                    items: [
                      for (final h in [2, 4, 8, 24])
                        DropdownMenuItem(value: h, child: Text('$h h')),
                    ],
                    onChanged: (v) => setState(() => _validHours = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.tint(Color(0xFFF5E9D3)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      app.t('buyer.total'),
                      style: TextStyle(color: context.ink(brown)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      price != null && qty != null
                          ? formatInr(price * qty)
                          : '—',
                      key: const Key('quote-total'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.ink(brown),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('send-quote'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: brown,
              ),
              onPressed: _busy ? null : () => _submit(app),
              child: Text(app.t('buyer.send')),
            ),
          ],
        ),
      ),
    );
  }
}
