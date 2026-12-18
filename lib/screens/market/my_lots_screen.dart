import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../../market/models.dart';
import '../../state/app_state.dart';
import 'lot_quotes_screen.dart';
import 'lot_widgets.dart';
import 'sell_lot_screen.dart';

/// Planter's lots, newest first. Tap a lot to see buyer quotes.
class MyLotsScreen extends StatefulWidget {
  const MyLotsScreen({super.key});

  @override
  State<MyLotsScreen> createState() => _MyLotsScreenState();
}

class _MyLotsScreenState extends State<MyLotsScreen> {
  Future<List<Lot>>? _lots;

  void _load(AppState app) => setState(() {
    _lots = app.market.myLots(app.profile!.id);
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lots ??= AppScope.of(context).market
        .myLots(AppScope.of(context).profile!.id);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('lots.mine'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-lot'),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(app.t('sell.title')),
        onPressed: () async {
          await Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const SellLotScreen()));
          _load(app);
        },
      ),
      body: FutureBuilder<List<Lot>>(
        future: _lots,
        builder: (context, snap) {
          if (snap.hasError) {
            return LoadError(error: snap.error!, onRetry: () => _load(app));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final lots = snap.data!;
          if (lots.isEmpty) return Center(child: Text(app.t('lots.none')));
          return RefreshIndicator(
            onRefresh: () async => _load(app),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                for (final lot in lots)
                  LotCard(
                    lot: lot,
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LotQuotesScreen(lot: lot),
                        ),
                      );
                      _load(app);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
