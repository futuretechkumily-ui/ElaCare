import '../staff/staff_owner_screens.dart';

import 'package:material_ui/material_ui.dart';

import '../account/extras_screens.dart';

import '../../advisory/places.dart';
import '../../inputs/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../market/lot_widgets.dart';
import '../market/deal_contact.dart';
import '../planter/map_pick_screen.dart';
import 'my_bookings_screen.dart';
import '../notify/notifications_screen.dart';
import '../../offline/offline.dart';
import '../../groups/group_orders.dart';
import '../groups/group_orders_screen.dart';
import '../account/account_screen.dart';
import '../common/app_theme.dart';

const _blue = Color(0xFF24507F);

/// Agri-input store owner's home: store setup, bookings, products and fees.
class StorePortalScreen extends StatefulWidget {
  const StorePortalScreen({super.key});

  @override
  State<StorePortalScreen> createState() => _StorePortalScreenState();
}

class _StorePortalScreenState extends State<StorePortalScreen> {
  Store? _store;
  bool _loading = true;
  List<Booking> _bookings = const [];
  List<StoreProduct> _products = const [];
  List<GroupOrder> _groups = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _reload();
  }

  Future<void> _reload() async {
    final app = AppScope.of(context);
    final store = await app.inputs.myStore(app.profile!.id);
    final bookings = store == null
        ? <Booking>[]
        : await app.inputs.storeBookings(store.id);
    final products = store == null
        ? <StoreProduct>[]
        : await app.inputs.storeProducts(store.id);
    final groups = store == null
        ? <GroupOrder>[]
        : await app.groups.forStore(store.id);
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _store = store;
      _bookings = bookings;
      _products = products;
      _loading = false;
    });
  }

  Future<void> _editStore(AppState app) async {
    final saved = await Navigator.of(context).push<Store>(
      MaterialPageRoute(builder: (_) => _StoreSetupScreen(initial: _store)),
    );
    if (saved != null) await _reload();
  }

  Future<void> _close(AppState app, Booking b) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => AppScope(
        state: app,
        child: _BillDialog(estimate: b.estimate),
      ),
    );
    if (amount == null || amount <= 0) return;
    await app.inputs.closeBooking(b, amount);
    await _reload();
  }

  Future<void> _editProduct(AppState app, [StoreProduct? p]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppScope(
        state: app,
        child: _ProductSheet(store: _store!, product: p),
      ),
    );
    if (saved == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final open = _bookings
        .where((b) => b.status == BookingStatus.reserved)
        .toList();
    final closed = _bookings.where((b) => b.status == BookingStatus.closed);
    final sales = closed.fold<double>(0, (s, b) => s + (b.billAmount ?? 0));
    final fee = closed.fold<double>(0, (s, b) => s + b.commission);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        title: Text(_store?.name ?? app.t('store.portal')),
        actions: [
          const PlanterViewButton(),
          IconButton(
            key: const Key('staff-attendance'),
            tooltip: app.t('stf.title'),
            icon: const Icon(Icons.fingerprint),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const StaffAttendanceScreen()),
            ),
          ),
          const NotificationBell(),
          if (_store != null)
            IconButton(
              tooltip: app.t('store.setup'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editStore(app),
            ),
          const AccountButton(),
        ],
      ),
      floatingActionButton: _store == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('add-product'),
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(app.t('store.addProduct')),
              onPressed: () => _editProduct(app),
            ),
      bottomNavigationBar: OfflineBanner(status: app.offline, lang: app.lang),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _store == null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    key: const Key('setup-store'),
                    leading: Icon(
                      Icons.storefront_outlined,
                      color: context.ink(_blue),
                    ),
                    title: Text(
                      app.t('store.setup'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _editStore(app),
                  ),
                ),
              ],
            )
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  Row(
                    children: [
                      _stat(app.t('store.newLeads'), '${open.length}'),
                      _stat(app.t('store.closedSales'), formatInr(sales)),
                      _stat('${app.t('store.fee')} (3%)', formatInr(fee)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    app.t('store.bookings'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_bookings.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(app.t('inputs.noBookings')),
                    ),
                  for (final b in _bookings)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    b.planterName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StatusChip(
                                  label: app.t(
                                    'booking.status.${b.status.name}',
                                  ),
                                  color: bookingStatusColor(b.status),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${b.product.chemical.name} · ${b.product.brand} · ${b.quantity} × ${b.product.packSize}',
                            ),
                            Text(
                              '${app.t(b.mode == BookingMode.pickup ? 'inputs.pickup' : 'inputs.delivery')} · ${formatInr(b.billAmount ?? b.estimate)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (b.status != BookingStatus.cancelled)
                              BookingContact(
                                key: Key('contact-${b.id}'),
                                bookingId: b.id,
                                labelKey: 'call.planter',
                              ),
                            if (b.status == BookingStatus.reserved) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton(
                                      key: Key('close-${b.id}'),
                                      style: FilledButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        backgroundColor: _blue,
                                      ),
                                      onPressed: () => _close(app, b),
                                      child: Text(app.t('store.markClosed')),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () async {
                                      await app.inputs.cancelBooking(b);
                                      await _reload();
                                    },
                                    child: Text(app.t('store.cancel')),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  StoreGroupOrders(groups: _groups, onChanged: _reload),
                  const SizedBox(height: 16),
                  Text(
                    app.t('store.products'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_products.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(app.t('store.noProducts')),
                    ),
                  for (final p in _products)
                    Card(
                      child: ListTile(
                        title: Text(
                          p.chemical.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${p.brand} · ${p.packSize} · ${app.t('store.stock')}: ${p.stock}',
                        ),
                        trailing: Text(
                          formatInr(p.price),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onTap: () => _editProduct(app, p),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Card(
                    color: context.tint(Color(0xFFE8F0FB)),
                    child: ListTile(
                      key: const Key('staff-attendance-card'),
                      leading: Icon(
                        Icons.fingerprint,
                        color: context.ink(_blue),
                      ),
                      title: Text(
                        app.t('stf.title'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(app.t('stf.cardSub')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const StaffAttendanceScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _stat(String label, String value) => Expanded(
    child: Card(
      color: context.tint(Color(0xFFE7EEF8)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: context.ink(Color(0xFF1D3F64)),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.ink(_blue),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StoreSetupScreen extends StatefulWidget {
  const _StoreSetupScreen({this.initial});
  final Store? initial;

  @override
  State<_StoreSetupScreen> createState() => _StoreSetupScreenState();
}

class _StoreSetupScreenState extends State<_StoreSetupScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late String _place = widget.initial?.place ?? idukkiPlaces.first.name;
  late bool _delivers = widget.initial?.delivers ?? false;

  /// Exact shop point picked on the map (null: centre of the town).
  late Place? _point = widget.initial == null
      ? null
      : Place(widget.initial!.place, widget.initial!.lat, widget.initial!.lon);
  late final _phone = TextEditingController(text: widget.initial?.phone ?? '');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('store.setup'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('store-name'),
              controller: _name,
              decoration: InputDecoration(labelText: app.t('store.name')),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? app.t('form.required') : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _place,
              decoration: InputDecoration(labelText: app.t('farm.place')),
              items: [
                for (final p in placesSorted(app.lang.name))
                  DropdownMenuItem(
                    value: p.name,
                    child: Text(placeLabel(p.name, app.lang.name)),
                  ),
              ],
              onChanged: (v) => setState(() {
                _place = v!;
                _point = null;
              }),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('store-map'),
              icon: const Icon(Icons.map_outlined),
              label: Text(
                _point == null
                    ? app.t('loc.markMap')
                    : '${app.t('loc.marked')} (${_point!.lat.toStringAsFixed(4)}, ${_point!.lon.toStringAsFixed(4)})',
              ),
              onPressed: () async {
                final picked = await Navigator.of(context).push<Place>(
                  MaterialPageRoute(
                    builder: (_) => MapPickScreen(
                      start: _point ?? placeByName(_place),
                      titleKey: 'loc.markMap',
                    ),
                  ),
                );
                if (picked != null) setState(() => _point = picked);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('store-phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: InputDecoration(
                labelText: app.t('store.phone'),
                helperText: app.t('store.phoneHint'),
                prefixText: '+91 ',
              ),
              validator: (v) {
                final d = (v ?? '').trim();
                if (d.isEmpty) return null;
                return RegExp(r'^[6-9][0-9]{9}$').hasMatch(d)
                    ? null
                    : app.t('store.phoneBad');
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(app.t('store.delivers')),
              value: _delivers,
              onChanged: (v) => setState(() => _delivers = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('save-store'),
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                final nav = Navigator.of(context);
                final place = placeByName(_place);
                final saved = await app.inputs.saveStore(
                  Store(
                    id: widget.initial?.id ?? '',
                    ownerId: app.profile!.id,
                    name: _name.text.trim(),
                    place: place.name,
                    lat: _point?.lat ?? place.lat,
                    lon: _point?.lon ?? place.lon,
                    delivers: _delivers,
                    phone: _phone.text.trim().isEmpty
                        ? null
                        : _phone.text.trim(),
                  ),
                );
                nav.pop(saved);
              },
              child: Text(app.t('farm.save')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductSheet extends StatefulWidget {
  const _ProductSheet({required this.store, this.product});
  final Store store;
  final StoreProduct? product;

  @override
  State<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<_ProductSheet> {
  final _form = GlobalKey<FormState>();
  List<Chemical> _chemicals = const [];
  late String? _chemId = widget.product?.chemical.id;
  late final _brand = TextEditingController(text: widget.product?.brand ?? '');
  late final _pack = TextEditingController(
    text: widget.product?.packSize ?? '',
  );
  late final _price = TextEditingController(
    text: widget.product?.price.round().toString() ?? '',
  );
  late final _stock = TextEditingController(
    text: widget.product?.stock.toString() ?? '',
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_chemicals.isEmpty) {
      AppScope.of(context).inputs
          .chemicals()
          .then((c) => mounted ? setState(() => _chemicals = c) : null);
    }
  }

  @override
  void dispose() {
    for (final c in [_brand, _pack, _price, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    String? req(String? v) =>
        v == null || v.trim().isEmpty ? app.t('form.required') : null;
    String? num(String? v) =>
        req(v) ?? ((parseNumber(v!) ?? -1) < 0 ? app.t('form.number') : null);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              app.t('store.addProduct'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('product-chemical'),
              isExpanded: true,
              initialValue: _chemId,
              decoration: InputDecoration(labelText: app.t('store.chemical')),
              items: [
                for (final c in _chemicals)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _chemId = v),
              validator: (v) => v == null ? app.t('form.required') : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('product-brand'),
                    controller: _brand,
                    decoration: InputDecoration(
                      labelText: app.t('store.brand'),
                    ),
                    validator: req,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    key: const Key('product-pack'),
                    controller: _pack,
                    decoration: InputDecoration(labelText: app.t('store.pack')),
                    validator: req,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('product-price'),
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: app.t('store.price'),
                    ),
                    validator: num,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    key: const Key('product-stock'),
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: app.t('store.stock'),
                    ),
                    validator: num,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('save-product'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: _blue,
              ),
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                final nav = Navigator.of(context);
                await app.inputs.saveProduct(
                  id: widget.product?.id,
                  store: widget.store,
                  chemical: _chemicals.firstWhere((c) => c.id == _chemId),
                  brand: _brand.text.trim(),
                  packSize: _pack.text.trim(),
                  price: parseNumber(_price.text)!,
                  stock: parseNumber(_stock.text)!.round(),
                );
                nav.pop(true);
              },
              child: Text(app.t('farm.save')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the final bill amount. Owns its controller so it is disposed
/// only after the dialog has closed.
class _BillDialog extends StatefulWidget {
  const _BillDialog({required this.estimate});
  final double estimate;

  @override
  State<_BillDialog> createState() => _BillDialogState();
}

class _BillDialogState extends State<_BillDialog> {
  late final _ctrl = TextEditingController(
    text: widget.estimate.round().toString(),
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('store.markClosed')),
      content: TextField(
        key: const Key('bill-amount'),
        controller: _ctrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: app.t('store.billAmount')),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('✕'),
        ),
        FilledButton(
          key: const Key('confirm-close'),
          onPressed: () => Navigator.pop(context, parseNumber(_ctrl.text)),
          child: Text(app.t('store.markClosed')),
        ),
      ],
    );
  }
}
