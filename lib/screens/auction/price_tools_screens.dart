import 'package:material_ui/material_ui.dart';

import '../../advisory/crop_calendar.dart';
import '../../auction/auction.dart';
import '../../auction/price_tools.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/future_load.dart';
import '../market/lot_widgets.dart' show formatDate;
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Newest-first prices within [range] counted back from the newest day.
List<AuctionPrice> pricesInRange(
  List<AuctionPrice> newestFirst,
  PriceRange range,
) {
  final days = range.days;
  if (days == null || newestFirst.isEmpty) return newestFirst;
  final from = newestFirst.first.day.subtract(Duration(days: days - 1));
  return [
    for (final p in newestFirst)
      if (!p.day.isBefore(from)) p,
  ];
}

/// Low, high and change over the chosen period.
class RangeSummary extends StatelessWidget {
  const RangeSummary({super.key, required this.prices});

  /// Newest first.
  final List<AuctionPrice> prices;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (prices.length < 2) return const SizedBox.shrink();
    final values = [for (final p in prices) p.avgPrice];
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);
    final first = prices.last.avgPrice;
    final change = first == 0
        ? 0.0
        : (prices.first.avgPrice - first) / first * 100;
    final up = change >= 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        key: const Key('range-summary'),
        spacing: 14,
        runSpacing: 2,
        children: [
          Text('${app.t('auction.low')}: ${formatInr(lo)}'),
          Text('${app.t('auction.high')}: ${formatInr(hi)}'),
          Text(
            '${up ? '▲' : '▼'} ${change.abs().toStringAsFixed(1)}%',
            style: TextStyle(
              color: up ? context.ink(_green) : context.ink(Color(0xFF9B2C2C)),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Coming auctions (date, place, auctioneer, time). Hidden when none.
class AuctionScheduleCard extends StatelessWidget {
  const AuctionScheduleCard({super.key, required this.slots});
  final Future<List<AuctionSlot>> slots;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<List<AuctionSlot>>(
      future: slots,
      builder: (context, snap) {
        final list = snap.data ?? const <AuctionSlot>[];
        if (list.isEmpty) return const SizedBox.shrink();
        return Card(
          key: const Key('auction-schedule'),
          margin: const EdgeInsets.only(top: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      color: context.ink(_green),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      app.t('sched.title'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                for (final s in list.take(6))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            formatDate(s.day),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            [
                              s.place,
                              s.auctioneer,
                              if ((s.starts ?? '').isNotEmpty) s.starts!,
                              if ((s.note ?? '').isNotEmpty) s.note!,
                            ].join(' · '),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The user's price alerts: add (above / below a price), switch off, delete.
class PriceAlertsScreen extends StatefulWidget {
  const PriceAlertsScreen({super.key});

  @override
  State<PriceAlertsScreen> createState() => _PriceAlertsScreenState();
}

class _PriceAlertsScreenState extends State<PriceAlertsScreen> {
  Future<List<PriceAlert>>? _load;
  final _price = TextEditingController();
  bool _above = true;
  Crop _crop = Crop.cardamom;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _load ??= app.priceTools.alerts(app.profile!);
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _reload() {
    final app = AppScope.of(context);
    final next = app.priceTools.alerts(app.profile!);
    setState(() {
      _load = next;
    });
  }

  Future<void> _add() async {
    final app = AppScope.of(context);
    final v = parseNumber(_price.text);
    if (v == null || v <= 0 || v > 20000) {
      _toast(context, app.t('pa.badPrice'));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.priceTools.addAlert(
        app.profile!,
        _crop,
        above: _above ? v : null,
        below: _above ? null : v,
      );
      if (!mounted) return;
      _price.clear();
      _toast(context, app.t('pa.saved'));
      _reload();
    } on StateError catch (e) {
      if (mounted) {
        _toast(
          context,
          app.t(e.message == 'alert_limit' ? 'pa.limit' : 'error.generic'),
        );
      }
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('pa.title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(app.t('pa.help')),
          const SizedBox(height: 12),
          SegmentedButton<Crop>(
            key: const Key('pa-crop'),
            segments: [
              for (final c in Crop.values)
                ButtonSegment(value: c, label: Text(app.t('crop.${c.name}'))),
            ],
            selected: {_crop},
            onSelectionChanged: (v) => setState(() => _crop = v.first),
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            key: const Key('pa-dir'),
            segments: [
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.trending_up),
                label: Text(app.t('pa.above')),
              ),
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.trending_down),
                label: Text(app.t('pa.below')),
              ),
            ],
            selected: {_above},
            onSelectionChanged: (v) => setState(() => _above = v.first),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('pa-price'),
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: app.t('pa.price'),
                    prefixText: '₹ ',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('pa-add'),
                // The theme makes filled buttons full width; in a row that
                // would ask for infinite width and break the screen.
                style: FilledButton.styleFrom(minimumSize: const Size(72, 52)),
                onPressed: _busy ? null : _add,
                child: Text(app.t('pa.add')),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureLoad<List<PriceAlert>>(
            future: _load!,
            onRetry: _reload,
            builder: (context, alerts) => Column(
              children: [
                if (alerts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(app.t('pa.none'), key: const Key('pa-none')),
                  ),
                for (final a in alerts)
                  Card(
                    key: Key('pa-${a.id}'),
                    child: SwitchListTile(
                      value: a.active,
                      onChanged: (v) async {
                        try {
                          await app.priceTools.setAlertActive(a, v);
                        } catch (_) {}
                        if (mounted) _reload();
                      },
                      title: Text(
                        '${app.t('crop.${a.crop.name}')}: '
                        '${a.above != null ? app.t('pa.above') : app.t('pa.below')} '
                        '${formatInr(a.above ?? a.below!)}',
                      ),
                      secondary: IconButton(
                        key: Key('pa-del-${a.id}'),
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          try {
                            await app.priceTools.deleteAlert(a);
                          } catch (_) {}
                          if (mounted) _reload();
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Admin: enter coming auctions from the Spices Board schedule.
class AuctionScheduleAdminScreen extends StatefulWidget {
  const AuctionScheduleAdminScreen({super.key});

  @override
  State<AuctionScheduleAdminScreen> createState() =>
      _AuctionScheduleAdminScreenState();
}

class _AuctionScheduleAdminScreenState
    extends State<AuctionScheduleAdminScreen> {
  Future<List<AuctionSlot>>? _load;
  final _place = TextEditingController(text: 'Puttady');
  final _auctioneer = TextEditingController();
  final _starts = TextEditingController();
  DateTime? _day;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _day ??= app.clock().add(const Duration(days: 1));
    _load ??= app.priceTools.schedule(app.clock());
  }

  @override
  void dispose() {
    for (final c in [_place, _auctioneer, _starts]) {
      c.dispose();
    }
    super.dispose();
  }

  void _reload() {
    final app = AppScope.of(context);
    final next = app.priceTools.schedule(app.clock());
    setState(() {
      _load = next;
    });
  }

  Future<void> _add() async {
    final app = AppScope.of(context);
    if (_place.text.trim().length < 2 || _auctioneer.text.trim().length < 2) {
      _toast(context, app.t('sched.need'));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.priceTools.addSlot(
        AuctionSlot(
          id: '',
          day: DateTime(_day!.year, _day!.month, _day!.day),
          place: _place.text,
          auctioneer: _auctioneer.text,
          starts: _starts.text,
        ),
      );
      if (!mounted) return;
      _auctioneer.clear();
      _starts.clear();
      _reload();
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    const gap = SizedBox(height: 10);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('sched.admin'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            key: const Key('sched-day'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(formatDate(_day!)),
            trailing: const Icon(Icons.edit_calendar_outlined),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _day!,
                firstDate: app.clock().subtract(const Duration(days: 1)),
                lastDate: app.clock().add(const Duration(days: 120)),
              );
              if (d != null) setState(() => _day = d);
            },
          ),
          TextField(
            key: const Key('sched-place'),
            controller: _place,
            decoration: InputDecoration(
              labelText: app.t('sched.place'),
              border: const OutlineInputBorder(),
            ),
          ),
          gap,
          TextField(
            key: const Key('sched-auctioneer'),
            controller: _auctioneer,
            decoration: InputDecoration(
              labelText: app.t('sched.auctioneer'),
              border: const OutlineInputBorder(),
            ),
          ),
          gap,
          TextField(
            key: const Key('sched-starts'),
            controller: _starts,
            decoration: InputDecoration(
              labelText: app.t('sched.starts'),
              hintText: '10:00 AM',
              border: const OutlineInputBorder(),
            ),
          ),
          gap,
          FilledButton.icon(
            key: const Key('sched-add'),
            onPressed: _busy ? null : _add,
            icon: const Icon(Icons.add),
            label: Text(app.t('sched.add')),
          ),
          const SizedBox(height: 16),
          FutureLoad<List<AuctionSlot>>(
            future: _load!,
            onRetry: _reload,
            builder: (context, list) => Column(
              children: [
                for (final s in list)
                  ListTile(
                    key: Key('sched-${s.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text('${formatDate(s.day)} · ${s.place}'),
                    subtitle: Text(
                      [
                        s.auctioneer,
                        if ((s.starts ?? '').isNotEmpty) s.starts!,
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      key: Key('sched-del-${s.id}'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        try {
                          await app.priceTools.deleteSlot(s);
                        } catch (_) {}
                        if (mounted) _reload();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
