import 'package:material_ui/material_ui.dart';

import '../account/extras_screens.dart';

import '../../inputs/models.dart';
import '../../state/app_state.dart';
import 'chemical_picker.dart';
import '../common/call_buttons.dart';
import '../../util/format.dart';
import '../market/lot_widgets.dart';
import 'my_bookings_screen.dart';
import '../groups/group_orders_screen.dart';

const _green = Color(0xFF1E5B3A);

/// Planter searches by active chemical and compares nearby store prices.
class InputsSearchScreen extends StatefulWidget {
  const InputsSearchScreen({
    super.key,
    required this.lat,
    required this.lon,
    this.initialQuery = '',
  });
  final double lat;
  final double lon;
  final String initialQuery;

  @override
  State<InputsSearchScreen> createState() => _InputsSearchScreenState();
}

class _InputsSearchScreenState extends State<InputsSearchScreen> {
  late final _query = TextEditingController(text: widget.initialQuery);
  OfferSort _sort = OfferSort.cheapest;
  List<Chemical> _chemicals = const [];
  Future<List<ProductOffer>>? _results;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_results == null) {
      final app = AppScope.of(context);
      app.inputs.chemicals().then(
        (c) => mounted ? setState(() => _chemicals = c) : null,
      );
      if (widget.initialQuery.isNotEmpty) {
        _results = app.inputs.search(
          widget.initialQuery,
          widget.lat,
          widget.lon,
        );
      }
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search(AppState app, String q) {
    _query.text = q;
    setState(() {
      _results = q.trim().isEmpty
          ? null
          : app.inputs.search(q, widget.lat, widget.lon);
    });
  }

  Future<void> _book(AppState app, StoreProduct p) async {
    final booked = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppScope(
        state: app,
        child: _BookingSheet(product: p),
      ),
    );
    if (booked == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('inputs.booked'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('inputs.title')),
        actions: [
          IconButton(
            key: const Key('group-orders'),
            tooltip: app.t('grp.title'),
            icon: const Icon(Icons.groups_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    GroupOrdersScreen(lat: widget.lat, lon: widget.lon),
              ),
            ),
          ),
          IconButton(
            key: const Key('my-bookings'),
            tooltip: app.t('inputs.myBookings'),
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const MyBookingsScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InkWell(
            key: const Key('chem-pick'),
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              final c = await pickChemical(context, _chemicals);
              if (c != null && mounted) _search(app, c.name);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: app.t('inputs.pick'),
                helperText: app.t('inputs.pickHint'),
                prefixIcon: const Icon(Icons.science_outlined),
                suffixIcon: const Icon(Icons.arrow_drop_down),
              ),
              child: Text(
                _query.text.isEmpty ? '—' : _query.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<OfferSort>(
            segments: [
              ButtonSegment(
                value: OfferSort.cheapest,
                label: Text(app.t('inputs.cheapest')),
                icon: const Icon(Icons.currency_rupee),
              ),
              ButtonSegment(
                value: OfferSort.nearest,
                label: Text(app.t('inputs.nearest')),
                icon: const Icon(Icons.near_me_outlined),
              ),
            ],
            selected: {_sort},
            onSelectionChanged: (s) => setState(() => _sort = s.first),
          ),
          const PlanterRadiusBar(),
          const SizedBox(height: 4),
          if (_results != null)
            FutureBuilder<List<ProductOffer>>(
              future: _results,
              builder: (context, snap) {
                if (snap.hasError) return Text(app.t('error.generic'));
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final km = app.radiusKm;
                final offers = sortOffers([
                  for (final o in snap.data!)
                    if (km == null || o.distanceKm <= km) o,
                ], _sort);
                if (offers.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(app.t('inputs.noResults'))),
                  );
                }
                final inStock = offers.where((o) => o.product.stock > 0);
                final lowest = inStock.isEmpty
                    ? null
                    : inStock
                          .map((o) => o.product.price)
                          .reduce((a, b) => a < b ? a : b);
                return Column(
                  children: [
                    for (final o in offers)
                      _OfferCard(
                        offer: o,
                        isLowest:
                            o.product.stock > 0 && o.product.price == lowest,
                        onBook: () => _book(app, o.product),
                        onGroup: () => startGroupOrder(
                          context,
                          o.product,
                          widget.lat,
                          widget.lon,
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.isLowest,
    required this.onBook,
    required this.onGroup,
  });
  final ProductOffer offer;
  final bool isLowest;
  final VoidCallback onBook;
  final VoidCallback onGroup;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = offer.product;
    final out = p.stock <= 0;
    return Card(
      shape: isLowest
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: _green, width: 1.5),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    p.store.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  formatInr(p.price),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${p.chemical.name} · ${p.brand} · ${p.packSize}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Text(
              '${p.store.place} · ${offer.distanceKm.toStringAsFixed(1)} ${app.t('inputs.km')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (isLowest)
                  StatusChip(label: app.t('inputs.lowest'), color: _green),
                StatusChip(
                  label: app.t(
                    out
                        ? 'inputs.outOfStock'
                        : p.stock <= 5
                        ? 'inputs.fewLeft'
                        : 'inputs.inStock',
                  ),
                  color: out
                      ? const Color(0xFF9B2C2C)
                      : p.stock <= 5
                      ? const Color(0xFF8A5A12)
                      : _green,
                ),
                if (p.store.delivers)
                  StatusChip(
                    label: app.t('inputs.delivers'),
                    color: const Color(0xFF24507F),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                  key: Key('book-${p.id}'),
                  onPressed: out ? null : onBook,
                  child: Text(app.t('inputs.book')),
                ),
                OutlinedButton.icon(
                  key: Key('group-start-${p.id}'),
                  onPressed: out ? null : onGroup,
                  icon: const Icon(Icons.groups_outlined),
                  label: Text(app.t('grp.start')),
                ),
              ],
            ),
            if (p.store.phone != null) ...[
              const SizedBox(height: 4),
              CallButtons(id: 'store-${p.id}', phone: p.store.phone!),
            ],
          ],
        ),
      ),
    );
  }
}

class _BookingSheet extends StatefulWidget {
  const _BookingSheet({required this.product});
  final StoreProduct product;

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  int _qty = 1;
  BookingMode _mode = BookingMode.pickup;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = widget.product;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            p.store.name,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Text(
            '${p.chemical.name} · ${p.brand} · ${p.packSize} · ${formatInr(p.price)}',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(app.t('inputs.quantity'))),
              IconButton.outlined(
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                icon: const Icon(Icons.remove),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '$_qty',
                  key: const Key('book-qty'),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              IconButton.outlined(
                key: const Key('qty-plus'),
                onPressed: _qty < p.stock ? () => setState(() => _qty++) : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (p.store.delivers)
            SegmentedButton<BookingMode>(
              segments: [
                ButtonSegment(
                  value: BookingMode.pickup,
                  label: Text(app.t('inputs.pickup')),
                ),
                ButtonSegment(
                  value: BookingMode.delivery,
                  label: Text(app.t('inputs.delivery')),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(app.t('inputs.estimate'))),
              Text(
                formatInr(p.price * _qty),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('confirm-booking'),
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    final nav = Navigator.of(context);
                    await app.inputs.book(p, _qty, _mode, app.profile!);
                    nav.pop(true);
                  },
            child: Text(app.t('inputs.confirm')),
          ),
        ],
      ),
    );
  }
}
