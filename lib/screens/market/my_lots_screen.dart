import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../../market/models.dart';
import '../../state/app_state.dart';
import 'lot_quotes_screen.dart';
import 'lot_widgets.dart';
import 'sell_lot_screen.dart';
import '../common/app_theme.dart';

/// Planter's lots, newest first. Tap a lot to see buyer quotes.
class MyLotsScreen extends StatefulWidget {
  const MyLotsScreen({super.key, this.kind = lotKindPlanter});

  /// Shows only lots of this kind (a dealer's B2B lots are kept apart
  /// from lots they post in planter view).
  final String kind;

  @override
  State<MyLotsScreen> createState() => _MyLotsScreenState();
}

class _MyLotsScreenState extends State<MyLotsScreen> {
  Future<List<Lot>>? _lots;

  Future<List<Lot>> _fetch(AppState app) async => [
    for (final l in await app.market.myLots(app.profile!.id))
      if (l.kind == widget.kind) l,
  ];

  void _load(AppState app) => setState(() {
    _lots = _fetch(app);
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lots ??= _fetch(AppScope.of(context));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          app.t(widget.kind == lotKindB2b ? 'b2b.myLots' : 'lots.mine'),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-lot'),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(
          app.t(widget.kind == lotKindB2b ? 'b2b.sell' : 'sell.title'),
        ),
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => SellLotScreen(kind: widget.kind)),
          );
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
                    footer: _lifeFooter(app, lot),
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

  /// Auto close: a warning with "keep open" near the end, and "open
  /// again" after the lot closed by itself.
  Widget? _lifeFooter(AppState app, Lot lot) {
    final now = app.clock();
    if (lot.status == LotStatus.withdrawn && lot.autoClosed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            app.t('lots.autoClosed'),
            key: Key('lot-auto-closed-${lot.id}'),
            style: TextStyle(color: context.ink(Color(0xFF9B2C2C))),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: Key('lot-reopen-${lot.id}'),
            icon: const Icon(Icons.refresh),
            label: Text(app.t('lots.reopen')),
            onPressed: () => _reopen(app, lot),
          ),
        ],
      );
    }
    if (lot.status != LotStatus.open) return null;
    final left = lot.closesAt.difference(now);
    if (left > lotWarnBefore) return null;
    final hours = left.isNegative ? 0 : (left.inMinutes / 60).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          app.t('lots.closingSoon').replaceAll('{h}', '$hours'),
          key: Key('lot-closing-${lot.id}'),
          style: TextStyle(color: context.ink(Color(0xFF8A5A00))),
        ),
        const SizedBox(height: 6),
        FilledButton.tonalIcon(
          key: Key('lot-keep-${lot.id}'),
          icon: const Icon(Icons.timer_outlined),
          label: Text(app.t('lots.keepOpen')),
          onPressed: () => _reopen(app, lot),
        ),
      ],
    );
  }

  Future<void> _reopen(AppState app, Lot lot) async {
    try {
      await app.market.reopenLot(lot);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(app.t('lots.reopened'))));
    _load(app);
  }
}
