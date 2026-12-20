import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../../market/models.dart';
import '../../state/app_state.dart';
import 'lot_widgets.dart';
import 'quote_form_screen.dart';

/// Buyer browses open lots and quotes a price.
class BuyerLotsScreen extends StatefulWidget {
  const BuyerLotsScreen({super.key});

  @override
  State<BuyerLotsScreen> createState() => _BuyerLotsScreenState();
}

class _BuyerLotsScreenState extends State<BuyerLotsScreen> {
  Future<List<Lot>>? _lots;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lots ??= AppScope.of(context).market.openLots();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    const brown = Color(0xFF5A3D0E);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('buyer.lots'))),
      body: FutureBuilder<List<Lot>>(
        future: _lots,
        builder: (context, snap) {
          if (snap.hasError) {
            return LoadError(
              error: snap.error!,
              onRetry: () => setState(() => _lots = app.market.openLots()),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          // A dealer's own lots (posted in planter view) are not for quoting.
          final lots = [
            for (final l in snap.data!)
              if (l.planterId != app.profile?.id) l,
          ];
          if (lots.isEmpty) return Center(child: Text(app.t('buyer.noLots')));
          return RefreshIndicator(
            onRefresh: () async => setState(() {
              _lots = app.market.openLots();
            }),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final lot in lots)
                  LotCard(
                    lot: lot,
                    showOwner: true,
                    footer: FilledButton(
                      key: Key('quote-${lot.id}'),
                      style: FilledButton.styleFrom(backgroundColor: brown),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => QuoteFormScreen(lot: lot),
                        ),
                      ),
                      child: Text(app.t('buyer.quote')),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
