import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../groups/group_orders.dart';
import '../../inputs/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../market/lot_widgets.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

String _fill(String t, Map<String, Object> v) =>
    t.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => '${v[m[1]] ?? ''}');

String _pct(double p) =>
    p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(1);

Color groupStatusColor(GroupStatus s) => switch (s) {
  GroupStatus.open => _green,
  GroupStatus.placed => const Color(0xFF24507F),
  GroupStatus.ready => const Color(0xFF8A5A12),
  GroupStatus.cancelled => Colors.grey,
};

/// Asks how many units; returns null when dismissed.
Future<int?> askQuantity(BuildContext context, {int initial = 1}) =>
    showDialog<int>(
      context: context,
      builder: (ctx) {
        var qty = initial;
        final app = AppScope.of(context);
        return StatefulBuilder(
          builder: (ctx, set) => AlertDialog(
            title: Text(app.t('grp.qty')),
            content: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  key: const Key('qty-minus'),
                  onPressed: qty > 0 ? () => set(() => qty--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$qty',
                  key: const Key('qty-value'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  key: const Key('qty-plus'),
                  onPressed: () => set(() => qty++),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            actions: [
              FilledButton(
                key: const Key('qty-ok'),
                onPressed: () => Navigator.of(ctx).pop(qty),
                child: Text(app.t('grp.ok')),
              ),
            ],
          ),
        );
      },
    );

/// Starts a group for [product] and opens the group list.
Future<void> startGroupOrder(
  BuildContext context,
  StoreProduct product,
  double lat,
  double lon,
) async {
  final app = AppScope.of(context);
  final nav = Navigator.of(context);
  final qty = await askQuantity(context);
  if (qty == null || qty <= 0) return;
  await app.groups.create(
    product,
    app.profile!,
    qty,
    DateTime.now().add(const Duration(days: 3)),
  );
  nav.push(
    MaterialPageRoute(
      builder: (_) => GroupOrdersScreen(lat: lat, lon: lon),
    ),
  );
}

class GroupOrdersScreen extends StatefulWidget {
  const GroupOrdersScreen({super.key, required this.lat, required this.lon});
  final double lat;
  final double lon;

  @override
  State<GroupOrdersScreen> createState() => _GroupOrdersScreenState();
}

class _GroupOrdersScreenState extends State<GroupOrdersScreen>
    with LoadGuard<GroupOrdersScreen> {
  List<GroupOrder>? _groups;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_groups == null) _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final g = await app.groups.near(app.profile!.id, widget.lat, widget.lon);
    if (mounted) setState(() => _groups = g);
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final groups = _groups;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('grp.title'))),
      body: groups == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(app.t('grp.hint')),
                  const SizedBox(height: 12),
                  if (groups.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(app.t('grp.empty')),
                    ),
                  for (final g in groups)
                    _GroupCard(group: g, onChanged: _load),
                ],
              ),
            ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.onChanged});
  final GroupOrder group;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final me = app.profile!;
    final g = group;
    final mine = g.quantityOf(me.id);
    final next = nextTier(g.totalUnits);
    final prevMin = groupTiers
        .where((t) => t.$1 <= g.totalUnits)
        .fold<int>(0, (a, t) => t.$1);
    final progress = next == null
        ? 1.0
        : (g.totalUnits - prevMin) / (g.totalUnits + next.$1 - prevMin);
    return Card(
      key: Key('group-${g.id}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${g.product.brand} · ${g.product.packSize}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                StatusChip(
                  label: app.t('grp.status.${g.status.name}'),
                  color: groupStatusColor(g.status),
                ),
              ],
            ),
            Text(
              '${g.product.chemical.name} · ${g.product.store.name}, ${g.product.store.place}',
            ),
            Text(
              _fill(app.t('grp.by'), {
                'name': g.creatorName,
                'date': formatDate(g.deadline),
              }),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _fill(app.t('grp.units'), {
                    'n': g.totalUnits,
                    'm': g.members.length,
                  }),
                  key: Key('units-${g.id}'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (g.discountPct > 0)
                  Text(
                    _fill(app.t('grp.off'), {'pct': _pct(g.discountPct)}),
                    key: Key('off-${g.id}'),
                    style: TextStyle(
                      color: context.ink(_green),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                Text(
                  _fill(app.t('grp.unitPrice'), {
                    'price': formatInr(g.unitPrice),
                  }),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: progress.clamp(0, 1).toDouble(),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: context.ink(_green),
              backgroundColor: const Color(0xFFE3E7E1),
            ),
            const SizedBox(height: 4),
            Text(
              next == null
                  ? app.t('grp.top')
                  : _fill(app.t('grp.more'), {
                      'n': next.$1,
                      'pct': _pct(next.$2),
                    }),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (mine > 0) ...[
              const SizedBox(height: 6),
              Text(
                _fill(app.t('grp.mine'), {'n': mine}),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
            if (g.status == GroupStatus.open) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    key: Key('join-${g.id}'),
                    onPressed: () async {
                      final q = await askQuantity(
                        context,
                        initial: mine > 0 ? mine : 1,
                      );
                      if (q == null) return;
                      await app.groups.join(g.id, me, q);
                      await onChanged();
                    },
                    child: Text(app.t(mine > 0 ? 'grp.change' : 'grp.join')),
                  ),
                  if (g.creatorId == me.id)
                    FilledButton(
                      key: Key('place-${g.id}'),
                      style: FilledButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: _green,
                      ),
                      onPressed: () async {
                        await app.groups.setStatus(g.id, GroupStatus.placed);
                        await onChanged();
                      },
                      child: Text(app.t('grp.place')),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Store owner's view of group orders sent to the store.
class StoreGroupOrders extends StatelessWidget {
  const StoreGroupOrders({
    super.key,
    required this.groups,
    required this.onChanged,
  });
  final List<GroupOrder> groups;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (groups.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(
          app.t('grp.storeTitle'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        for (final g in groups)
          Card(
            key: Key('store-group-${g.id}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${g.product.brand} × ${g.totalUnits}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusChip(
                        label: app.t('grp.status.${g.status.name}'),
                        color: groupStatusColor(g.status),
                      ),
                    ],
                  ),
                  Text(
                    '${_fill(app.t('grp.off'), {'pct': _pct(g.discountPct)})} · '
                    '${_fill(app.t('grp.unitPrice'), {'price': formatInr(g.unitPrice)})} · '
                    '${formatInr(g.unitPrice * g.totalUnits)}',
                  ),
                  const SizedBox(height: 4),
                  for (final m in g.members) Text('• ${m.name}: ${m.quantity}'),
                  if (g.status == GroupStatus.placed)
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        key: Key('ready-${g.id}'),
                        onPressed: () async {
                          await app.groups.setStatus(g.id, GroupStatus.ready);
                          await onChanged();
                        },
                        child: Text(app.t('grp.markReady')),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
