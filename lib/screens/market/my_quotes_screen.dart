import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../../util/format.dart';
import 'deal_contact.dart';
import 'lot_widgets.dart';
import '../common/app_theme.dart';

/// Buyer's history: every quote sent (with the price the lot finally sold
/// for, when someone else won it) and the lots bought, by month.
class MyQuotesScreen extends StatefulWidget {
  const MyQuotesScreen({super.key});

  @override
  State<MyQuotesScreen> createState() => _MyQuotesScreenState();
}

class _MyQuotesScreenState extends State<MyQuotesScreen> {
  Future<List<Quote>>? _quotes;

  /// Month shown, as year*100+month; null = all months.
  int? _month;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _quotes ??= app.market.myQuotes(app.profile!.id);
  }

  static int _key(DateTime d) => d.year * 100 + d.month;

  static DateTime _when(Quote q) =>
      q.outcome?.soldAt ?? q.createdAt ?? q.validUntil;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.t('qh.title')),
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('tab-quotes'), text: app.t('qh.quotes')),
              Tab(key: const Key('tab-bought'), text: app.t('qh.bought')),
            ],
          ),
        ),
        body: FutureBuilder<List<Quote>>(
          future: _quotes,
          builder: (context, snap) {
            if (snap.hasError) {
              return LoadError(
                error: snap.error!,
                onRetry: () => setState(
                  () => _quotes = app.market.myQuotes(app.profile!.id),
                ),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = snap.data!;
            if (all.isEmpty) return Center(child: Text(app.t('quotes.none')));
            final months = {for (final q in all) _key(_when(q))}.toList()
              ..sort((a, b) => b.compareTo(a));
            final shown = [
              for (final q in all)
                if (_month == null || _key(_when(q)) == _month) q,
            ];
            final bought = [
              for (final q in shown)
                if (q.status == QuoteStatus.accepted) q,
            ];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: DropdownButtonFormField<int?>(
                    key: const Key('hist-month'),
                    isExpanded: true,
                    initialValue: _month,
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(app.t('qh.allMonths')),
                      ),
                      for (final m in months)
                        DropdownMenuItem(
                          value: m,
                          child: Text(
                            '${app.t('month.${m % 100}')} ${m ~/ 100}',
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _month = v),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _list(app, shown, showTotal: false),
                      _list(app, bought, showTotal: true),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(AppState app, List<Quote> quotes, {required bool showTotal}) {
    if (quotes.isEmpty) return Center(child: Text(app.t('qh.none')));
    final now = DateTime.now();
    final kg = quotes.fold<double>(0, (s, q) => s + q.quantityKg);
    final rupees = quotes.fold<double>(0, (s, q) => s + q.total);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (showTotal)
          Card(
            key: const Key('hist-total'),
            color: context.tint(Color(0xFFE8F3EA)),
            child: ListTile(
              title: Text(
                '${app.t('qh.total')}: ${formatKg(kg)} · ${formatInr(rupees)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        for (final q in quotes) _QuoteCard(quote: q, now: now),
      ],
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.now});
  final Quote quote;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final q = quote;
    final status = q.effectiveStatus(now);
    final o = q.outcome;
    final lostSale =
        o != null &&
        o.status == LotStatus.sold &&
        o.soldPrice != null &&
        status != QuoteStatus.accepted;
    return Card(
      key: Key('hist-${q.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(
              [
                q.lotCode,
                if ((o?.sizeGrade ?? '').isNotEmpty) o!.sizeGrade,
                formatKg(q.quantityKg),
              ].join(' · '),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            // Status sits under the text: as a trailing widget it took the
            // whole width on small phones with large fonts.
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${app.t('qh.yourQuote')}: ${formatInr(q.pricePerKg)}${app.t('perKg')} · ${formatInr(q.total)}'
                  '${q.createdAt == null ? '' : ' · ${formatDate(q.createdAt!)}'}',
                ),
                const SizedBox(height: 6),
                StatusChip(
                  label: app.t('quote.status.${status.name}'),
                  color: quoteStatusColor(status),
                ),
              ],
            ),
          ),
          if (lostSale)
            Padding(
              key: Key('sold-price-${q.id}'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _SoldPrice(quote: q),
            ),
          if (o?.status == LotStatus.withdrawn)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(app.t('qh.withdrawn')),
            ),
          if (status == QuoteStatus.accepted)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: DealContact(
                quoteId: q.id,
                labelKey: 'call.planter',
                b2b: app.profile?.role == UserRole.b2b,
              ),
            ),
        ],
      ),
    );
  }
}

/// "Sold at ₹2,450/kg on 17 Dec · your quote ₹2,400 (−₹50)". No names.
class _SoldPrice extends StatelessWidget {
  const _SoldPrice({required this.quote});
  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final o = quote.outcome!;
    final diff = quote.pricePerKg - o.soldPrice!;
    final sign = diff > 0 ? '+' : (diff < 0 ? '−' : '±');
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.tint(Color(0xFFFFF5E0)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.t('qh.soldAt'), style: const TextStyle(fontSize: 12)),
          Text(
            '${formatInr(o.soldPrice!)}${app.t('perKg')}'
            '${o.soldAt == null ? '' : ' · ${formatDate(o.soldAt!)}'}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(
            '${app.t('qh.yourQuote')} ${formatInr(quote.pricePerKg)} '
            '($sign${formatInr(diff.abs())})',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
