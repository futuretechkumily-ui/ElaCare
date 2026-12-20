import 'package:material_ui/material_ui.dart';

import '../trust/trust_widgets.dart';
import '../common/load_error.dart';
import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import 'deal_contact.dart';
import 'lot_widgets.dart';

/// Planter sees buyer quotes on one lot, best price first, and can accept one.
class LotQuotesScreen extends StatefulWidget {
  const LotQuotesScreen({super.key, required this.lot});
  final Lot lot;

  @override
  State<LotQuotesScreen> createState() => _LotQuotesScreenState();
}

class _LotQuotesScreenState extends State<LotQuotesScreen> {
  late Lot _lot = widget.lot;
  Future<List<Quote>>? _quotes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quotes ??= AppScope.of(context).market.quotesForLot(_lot.id);
  }

  Future<void> _accept(AppState app, Quote q) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${app.t('quotes.accept')}?'),
        content: Text(
          '${q.buyerName}\n${formatInr(q.pricePerKg)}${app.t('perKg')} · ${formatInr(q.total)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('✕'),
          ),
          FilledButton(
            key: const Key('confirm-accept'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('quotes.accept')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.market.acceptQuote(q);
    setState(() {
      _lot = _lot.copyWith(status: LotStatus.sold);
      _quotes = app.market.quotesForLot(_lot.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(app.t('quotes.title'))),
      body: FutureBuilder<List<Quote>>(
        future: _quotes,
        builder: (context, snap) {
          final children = <Widget>[
            LotCard(lot: _lot),
            const SizedBox(height: 8),
          ];
          if (snap.hasError) {
            children.add(
              LoadError(
                error: snap.error!,
                onRetry: () =>
                    setState(() => _quotes = app.market.quotesForLot(_lot.id)),
              ),
            );
          } else if (!snap.hasData) {
            children.add(const Center(child: CircularProgressIndicator()));
          } else if (snap.data!.isEmpty) {
            children.add(
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(app.t('quotes.none'))),
              ),
            );
          } else {
            final quotes = snap.data!;
            final bestPrice = quotes
                .map((q) => q.pricePerKg)
                .reduce((a, b) => a > b ? a : b);
            for (final q in quotes) {
              final status = q.effectiveStatus(now);
              final isBest =
                  q.pricePerKg == bestPrice && status == QuoteStatus.pending;
              children.add(
                Card(
                  shape: isBest
                      ? RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(
                            color: Color(0xFF1E5B3A),
                            width: 1.5,
                          ),
                        )
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                q.buyerName,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            RatingBadge(userId: q.buyerId),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (isBest)
                              StatusChip(
                                label: app.t('quotes.best'),
                                color: const Color(0xFF1E5B3A),
                              ),
                            StatusChip(
                              label: app.t('quote.status.${status.name}'),
                              color: quoteStatusColor(status),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          children: [
                            Text(
                              '${formatInr(q.pricePerKg)}${app.t('perKg')}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${app.t('buyer.total')}: ${formatInr(q.total)}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (q.pickupDate != null)
                              '${app.t('quotes.pickup')}: ${formatDate(q.pickupDate!)}',
                            '${app.t('quotes.validTill')}: ${formatDateTime(q.validUntil)}',
                          ].join(' · '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (status == QuoteStatus.pending &&
                            _lot.status == LotStatus.open) ...[
                          const SizedBox(height: 10),
                          FilledButton(
                            key: Key('accept-${q.id}'),
                            onPressed: () => _accept(app, q),
                            child: Text(app.t('quotes.accept')),
                          ),
                        ],
                        if (status == QuoteStatus.accepted)
                          DealContact(
                            key: Key('deal-${q.id}'),
                            quoteId: q.id,
                            labelKey: 'call.dealer',
                            b2b: widget.lot.isB2b,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: children,
          );
        },
      ),
    );
  }
}
