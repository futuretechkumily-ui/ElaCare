import '../common/voice_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../../advisory/crop_calendar.dart';
import '../../auction/auction.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../market/lot_widgets.dart';
import '../../auction/price_tools.dart';
import 'price_tools_screens.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);
const _red = Color(0xFFB3261E);

/// Up/down badge for a day-on-day change.
class ChangeBadge extends StatelessWidget {
  const ChangeBadge(this.percent, {super.key});
  final double? percent;

  @override
  Widget build(BuildContext context) {
    final p = percent;
    if (p == null) return const SizedBox.shrink();
    final up = p >= 0;
    final c = up ? _green : _red;
    // Shrinks a little (never grows) when a large phone font would not fit.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? Icons.arrow_upward : Icons.arrow_downward,
            size: 14,
            color: context.ink(c),
          ),
          Text(
            '${p.abs().toStringAsFixed(1)}%',
            style: TextStyle(
              color: context.ink(c),
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact card for home screens: today's average for both crops.
class AuctionSummaryCard extends StatefulWidget {
  const AuctionSummaryCard({super.key});

  @override
  State<AuctionSummaryCard> createState() => _AuctionSummaryCardState();
}

class _AuctionSummaryCardState extends State<AuctionSummaryCard> {
  Future<List<List<AuctionPrice>>>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _data ??= Future.wait([
      for (final c in Crop.values) app.auction.recent(c, days: 2),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      key: const Key('auction-card'),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AuctionScreen())),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: FutureBuilder(
            future: _data,
            builder: (context, snap) {
              final data = snap.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.show_chart, color: context.ink(_green)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          app.t('auction.title'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      if (data != null)
                        SpeakButton(
                          key: const Key('speak-price'),
                          text: () => priceSpeech(app, data),
                        ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (snap.hasError)
                    Text(app.t('err.load'))
                  else if (data == null)
                    const LinearProgressIndicator()
                  else
                    Row(
                      children: [
                        for (final (i, c) in Crop.values.indexed)
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app.t('crop.${c.name}'),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (data[i].isEmpty)
                                  Text(app.t('auction.empty'))
                                else ...[
                                  Text(
                                    formatInr(data[i].first.avgPrice),
                                    key: Key('auction-${c.name}'),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  ChangeBadge(dayChangePercent(data[i])),
                                  AuctionDayLine(
                                    key: Key('auction-day-${c.name}'),
                                    day: data[i].first.day,
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  if (app.isDemo) ...[
                    const SizedBox(height: 6),
                    Text(
                      app.t('auction.sample'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.ink(Colors.orange.shade800),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// "Auction of 17-12-2026": so an old price is never taken for today's.
/// Orange when the newest result is older than yesterday.
class AuctionDayLine extends StatelessWidget {
  const AuctionDayLine({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.clock();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(day.year, day.month, day.day);
    final age = today.difference(d).inDays;
    final old = age > 1;
    return Text(
      [
        app.t('auction.dayOf').replaceAll('{date}', formatDate(day)),
        if (old) app.t('auction.notNew'),
      ].join(' · '),
      style: TextStyle(
        fontSize: 11.5,
        color: old ? Colors.orange.shade900 : context.ink(Colors.black54),
        fontWeight: old ? FontWeight.w600 : null,
      ),
    );
  }
}

/// The latest prices as one sentence to read aloud.
String priceSpeech(AppState app, List<List<AuctionPrice>> data) {
  final parts = <String>[];
  for (final (i, c) in Crop.values.indexed) {
    if (i >= data.length || data[i].isEmpty) continue;
    final p = data[i].first;
    parts.add(
      app
          .t('voice.price')
          .replaceAll('{crop}', app.t('crop.${c.name}'))
          .replaceAll('{date}', formatDate(p.day))
          .replaceAll('{price}', '${p.avgPrice.round()}'),
    );
  }
  return parts.isEmpty ? app.t('auction.empty') : parts.join('. ');
}

/// Full price view: latest result, 30-day chart and daily list per crop.
class AuctionScreen extends StatelessWidget {
  const AuctionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return DefaultTabController(
      length: Crop.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.t('auction.title')),
          actions: [
            IconButton(
              key: const Key('price-alerts'),
              tooltip: app.t('pa.title'),
              icon: const Icon(Icons.notifications_active_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PriceAlertsScreen()),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              for (final c in Crop.values)
                Tab(key: Key('tab-${c.name}'), text: app.t('crop.${c.name}')),
            ],
          ),
        ),
        body: TabBarView(
          children: [for (final c in Crop.values) _CropPrices(crop: c)],
        ),
      ),
    );
  }
}

class _CropPrices extends StatefulWidget {
  const _CropPrices({required this.crop});
  final Crop crop;

  @override
  State<_CropPrices> createState() => _CropPricesState();
}

class _CropPricesState extends State<_CropPrices> {
  Future<List<AuctionPrice>>? _data;
  Future<List<AuctionSlot>>? _slots;
  PriceRange _range = PriceRange.m1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    // Enough auction days for "ALL" (about four years).
    _data ??= app.auction.recent(widget.crop, days: 1200);
    if (widget.crop == Crop.cardamom) {
      _slots ??= app.priceTools
          .schedule(app.clock())
          .catchError((_) => const <AuctionSlot>[]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final perKg = app.t('auction.perKg');
    return FutureBuilder(
      future: _data,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('${snap.error}'));
        final list = snap.data;
        if (list == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (list.isEmpty) return Center(child: Text(app.t('auction.empty')));
        final latest = list.first;
        final shown = pricesInRange(list, _range);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (app.isDemo)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  app.t('auction.sample'),
                  style: TextStyle(color: Colors.orange.shade800),
                ),
              ),
            Card(
              color: context.tint(Color(0xFFE8F1EA)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatDate(latest.day),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      app.t(
                        latest.sessions.length > 1
                            ? 'auction.dayAvg'
                            : 'auction.avg',
                      ),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          '${formatInr(latest.avgPrice)}$perKg',
                          key: const Key('latest-avg'),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: context.ink(_green),
                          ),
                        ),
                        ChangeBadge(dayChangePercent(list)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        if (latest.maxPrice != null)
                          Text(
                            '${app.t('auction.max')}: ${formatInr(latest.maxPrice!)}',
                          ),
                        if (latest.lotsSold != null)
                          Text('${app.t('auction.lots')}: ${latest.lotsSold}'),
                        if (latest.quantityKg != null)
                          Text(
                            '${app.t('auction.qty')}: ${formatKg(latest.quantityKg!)}',
                          ),
                      ],
                    ),
                    if (latest.source != null && latest.source != 'sample')
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${app.t('auction.source')}: ${latest.source}',
                          key: const Key('auction-source'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    // Google Play: apps showing government information must
                    // name the source and say they are not a government app.
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        app.t('auction.disclaimer'),
                        key: const Key('auction-disclaimer'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            for (final (i, s) in latest.sessions.indexed)
              _SessionCard(index: i, session: s),
            if (_slots != null) AuctionScheduleCard(slots: _slots!),
            const SizedBox(height: 16),
            Text(
              app.t('auction.trend'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                for (final r in PriceRange.values)
                  ChoiceChip(
                    key: Key('range-${r.label}'),
                    label: Text(r.label),
                    selected: _range == r,
                    onSelected: (_) => setState(() => _range = r),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            RangeSummary(prices: shown),
            SizedBox(
              height: 160,
              child: CustomPaint(
                key: const Key('trend-chart'),
                painter: _TrendPainter([
                  for (final p in shown.reversed) p.avgPrice,
                ]),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              app.t('auction.history'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final (i, p) in shown.take(90).indexed)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(formatDate(p.day)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatInr(p.avgPrice),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 76,
                      child: ChangeBadge(dayChangePercent(list.sublist(i))),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One of the day's auctions: auctioneer, lots, kg and prices.
class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.index, required this.session});
  final int index;
  final AuctionSession session;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = session;
    final perKg = app.t('auction.perKg');
    return Card(
      key: Key('auction-session-$index'),
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    app.t('auction.sessionN').replaceAll('{n}', '${index + 1}'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${formatInr(s.avgPrice)}$perKg',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.ink(_green),
                  ),
                ),
              ],
            ),
            Text(s.auctioneer, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text('${app.t('auction.max')}: ${formatInr(s.maxPrice)}'),
                if (s.minPrice != null)
                  Text('${app.t('auction.min')}: ${formatInr(s.minPrice!)}'),
                Text('${app.t('auction.lots')}: ${s.lots}'),
                if (s.arrivedKg != null)
                  Text(
                    '${app.t('auction.arrived')}: ${formatKg(s.arrivedKg!)}',
                  ),
                Text('${app.t('auction.sold')}: ${formatKg(s.soldKg)}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values);
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);
    final range = (hi - lo) == 0 ? 1 : hi - lo;
    Offset at(int i) => Offset(
      i / (values.length - 1) * size.width,
      size.height - 8 - (values[i] - lo) / range * (size.height - 16),
    );
    final grid = Paint()
      ..color = const Color(0xFFE3E7E1)
      ..strokeWidth = 1;
    for (var k = 0; k <= 2; k++) {
      final y = 8 + k * (size.height - 16) / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = _green.withValues(alpha: 0.10));
    canvas.drawPath(
      path,
      Paint()
        ..color = _green
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(at(values.length - 1), 4, Paint()..color = _green);
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.values != values;
}
