import 'package:material_ui/material_ui.dart';

import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import 'deal_contact.dart';
import 'lot_widgets.dart';

/// Buyer's sent quotes and their status.
class MyQuotesScreen extends StatelessWidget {
  const MyQuotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(app.t('buyer.myQuotes'))),
      body: FutureBuilder<List<Quote>>(
        future: app.market.myQuotes(app.profile!.id),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(app.t('error.generic')));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final quotes = snap.data!;
          if (quotes.isEmpty) return Center(child: Text(app.t('quotes.none')));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final q in quotes)
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        title: Text(
                          '${q.lotCode} · ${formatKg(q.quantityKg)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${formatInr(q.pricePerKg)}${app.t('perKg')} · ${formatInr(q.total)}',
                        ),
                        trailing: StatusChip(
                          label: app.t(
                            'quote.status.${q.effectiveStatus(now).name}',
                          ),
                          color: quoteStatusColor(q.effectiveStatus(now)),
                        ),
                      ),
                      if (q.effectiveStatus(now) == QuoteStatus.accepted)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: DealContact(
                            quoteId: q.id,
                            labelKey: 'call.planter',
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
