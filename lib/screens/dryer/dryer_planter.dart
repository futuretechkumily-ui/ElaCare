import 'package:material_ui/material_ui.dart';

import '../../trust/trust.dart';
import '../trust/trust_widgets.dart';
import '../account/extras_screens.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../dryer/book.dart';
import '../../dryer/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/call_buttons.dart';
import '../common/location_actions.dart';
import 'dryer_widgets.dart';
import 'receipt_card.dart';
import '../common/app_theme.dart';

/// Planter side: nearby dryers with today's free space, rate and contact.
class DryerFinderScreen extends StatefulWidget {
  const DryerFinderScreen({super.key, this.lat, this.lon});
  final double? lat;
  final double? lon;

  @override
  State<DryerFinderScreen> createState() => _DryerFinderScreenState();
}

class _DryerFinderScreenState extends State<DryerFinderScreen>
    with LoadGuard<DryerFinderScreen> {
  List<DryerListing>? _list;
  List<DryerSlot> _slots = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.read(context);
    final list = await app.dryer.finder(widget.lat, widget.lon);
    final slots = await app.dryer.mySlots(app.profile!);
    if (mounted) {
      setState(() {
        _list = list;
        _slots = slots;
      });
    }
  });

  Future<void> _ask(Dryer d) async {
    final app = AppScope.of(context);
    final kg = TextEditingController();
    final note = TextEditingController();
    var day = app.clock();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text('${app.t('dry.requestSlot')}: ${d.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DayField(
                  label: app.t('dry.slotDay'),
                  value: day,
                  onChanged: (v) => set(() => day = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('slot-kg'),
                  controller: kg,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: app.t('dry.approxKg')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  decoration: InputDecoration(labelText: app.t('dry.remarks')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(app.t('cancel.short')),
            ),
            FilledButton(
              key: const Key('slot-send'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(app.t('dry.requestSlot')),
            ),
          ],
        ),
      ),
    );
    final v = parseNumber(kg.text);
    if (ok != true || v == null || v <= 0 || !mounted) return;
    if (await dryerTry(
      context,
      () => app.dryer.requestSlot(
        app.profile!,
        d.id,
        day: day,
        approxKg: v,
        note: note.text.trim().isEmpty ? null : note.text.trim(),
      ),
    )) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('dry.slotSent'))));
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.clock();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(app.t('dry.finder')),
      ),
      body: _list == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                key: const Key('dryer-finder'),
                padding: const EdgeInsets.all(12),
                children: [
                  const InviteDryerCard(),
                  if (_slots.isNotEmpty) ...[
                    Text(
                      app.t('dry.mySlots'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final s in _slots)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.event_note_outlined),
                        title: Text(
                          '${s.dryerName ?? ''}  •  ${kgText(s.approxKg)} kg',
                        ),
                        subtitle: Text(dayText(s.day)),
                        trailing: Text(
                          app.t('dry.slot.${s.status}'),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: s.status == 'accepted'
                                ? context.ink(Color(0xFF1B7F4B))
                                : s.status == 'declined'
                                ? Colors.red
                                : null,
                          ),
                        ),
                      ),
                    const Divider(),
                  ],
                  const PlanterRadiusBar(),
                  if (_near(app).isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(child: Text(app.t('dry.none'))),
                    ),
                  for (final l in _near(app)) _card(context, app, l, now),
                ],
              ),
            ),
    );
  }

  /// Dryers within the planter's chosen distance (unknown distance stays).
  List<DryerListing> _near(AppState app) {
    final km = app.radiusKm;
    return [
      for (final l in _list!)
        if (km == null || l.km == null || l.km! <= km) l,
    ];
  }

  Widget _card(
    BuildContext context,
    AppState app,
    DryerListing l,
    DateTime now,
  ) {
    final d = l.dryer;
    final free = d.freeToday(now);
    final (color, label) = free == null
        ? (Colors.grey.shade700, app.t('dry.noFree'))
        : free <= 0
        ? (Colors.red.shade700, app.t('dry.full'))
        : (
            const Color(0xFF1B7F4B),
            app.t('dry.freeToday').replaceAll('{kg}', kgText(free)),
          );
    return Card(
      key: Key('dryer-${d.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    d.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                RatingBadge(userId: d.ownerId),
                const SizedBox(width: 8),
                if (l.km != null)
                  Text(
                    app
                        .t('dry.km')
                        .replaceAll('{km}', l.km!.toStringAsFixed(1)),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
            Text(d.place),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: context.ink(color),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              [
                app.t('dry.ratePer').replaceAll('{rate}', kgText(d.ratePerKg)),
                app
                    .t('dry.capacityShort')
                    .replaceAll('{kg}', kgText(d.capacityKg)),
                if (d.hours != null && d.hours!.isNotEmpty) d.hours!,
              ].join('  •  '),
            ),
            if (d.methods.isNotEmpty || d.services.isNotEmpty)
              Text(
                [...d.methods, ...d.services].join(', '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 8),
            if (l.contactPhone != null)
              CallButtons(id: 'dryer-${d.id}', phone: l.contactPhone!),
            LocationActions(
              id: 'dryer-${d.id}',
              lat: d.lat,
              lon: d.lon,
              label: d.name,
            ),
            const SizedBox(height: 6),
            FilledButton.icon(
              key: Key('ask-${d.id}'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: dryerColor,
              ),
              icon: const Icon(Icons.event_available),
              label: Text(app.t('dry.requestSlot')),
              onPressed: () => _ask(d),
            ),
          ],
        ),
      ),
    );
  }
}

/// Planter side: own receipts, batches, deliveries and balance at each unit.
class MyDryingScreen extends StatefulWidget {
  const MyDryingScreen({super.key});

  @override
  State<MyDryingScreen> createState() => _MyDryingScreenState();
}

class _MyDryingScreenState extends State<MyDryingScreen> {
  Future<List<DryerBook>>? _books;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load once; rebuilding the app state must not restart the query.
    _books ??= _fetch();
  }

  Future<List<DryerBook>> _fetch() {
    final app = AppScope.of(context);
    return app.dryer.myDrying(app.profile!);
  }

  void _retry() => setState(() => _books = _fetch());

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text(app.t('dry.myDrying')),
      ),
      body: FutureBuilder<List<DryerBook>>(
        future: _books,
        builder: (context, snap) {
          if (snap.hasError) {
            return LoadError(error: snap.error!, onRetry: _retry);
          }
          final books = snap.data;
          if (books == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (books.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(app.t('dry.none')),
              ),
            );
          }
          return ListView(
            key: const Key('my-drying'),
            padding: const EdgeInsets.all(12),
            children: [for (final b in books) _unit(context, app, b)],
          );
        },
      ),
    );
  }

  Widget _unit(BuildContext context, AppState app, DryerBook book) {
    final children = <Widget>[
      Text(
        book.dryer.name,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: context.ink(dryerColor),
        ),
      ),
    ];
    for (final p in book.planters) {
      final bal = book.balance(p.id);
      children.addAll([
        const SizedBox(height: 6),
        MetricGrid([
          Metric(
            app.t('dry.dash.pending'),
            kgText(book.pendingDrying(planterRef: p.id)),
          ),
          Metric(
            app.t('dry.dash.dryStock'),
            kgText(book.dryStock(planterRef: p.id)),
          ),
          Metric(
            bal >= 0 ? app.t('dry.youOwe') : app.t('dry.youGet'),
            inr(bal.abs()),
            color: bal > 0 ? Colors.red.shade700 : const Color(0xFF1B7F4B),
          ),
        ]),
        for (final r in book.receipts.where((r) => r.planterRef == p.id))
          ListTile(
            key: Key('my-receipt-${r.no}'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AppScope(
                  state: app,
                  child: Scaffold(
                    appBar: AppBar(
                      backgroundColor: dryerColor,
                      foregroundColor: Colors.white,
                      title: Text('${app.t('dry.receiptNo')} ${r.no}'),
                    ),
                    body: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        LightPicture(
                          child: ReceiptCard(book: book, receipt: r),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            trailing: const Icon(Icons.receipt_long_outlined),
            leading: const Icon(Icons.move_to_inbox_outlined),
            title: Text(
              '${app.t('dry.receipt')} #${r.no}  •  ${kgText(r.greenKg)} kg',
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dayText(r.receivedAt)}  •  ${app.t('dry.labour')} ${inr(r.labour)}',
                ),
                if (r.photos.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ReceiptPhotos(receipt: r),
                ],
              ],
            ),
          ),
        for (final b in book.batches.where((b) => b.planterRef == p.id))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.local_fire_department_outlined),
            title: Text(
              '${app.t('dry.batch')} #${b.no}  •  ${kgText(b.greenKg)} → ${b.dryKg == null ? '?' : kgText(b.dryKg!)} kg (${ratioLabel(b.ratio)})',
            ),
            trailing: StatusChip(b.status),
          ),
        for (final d in book.deliveries.where((d) => d.planterRef == p.id))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.local_shipping_outlined),
            title: Text(
              '${app.t('dry.delivery')} #${d.no}  •  ${kgText(d.dryKg)} kg',
            ),
            subtitle: Text(dayText(d.deliveredOn)),
          ),
      ]);
    }
    if (book.dryer.phone != null) {
      children.add(
        CallButtons(id: 'myd-${book.dryer.id}', phone: book.dryer.phone!),
      );
    }
    children.add(
      LocationActions(
        id: 'myd-${book.dryer.id}',
        lat: book.dryer.lat,
        lon: book.dryer.lon,
        label: book.dryer.name,
      ),
    );
    if (book.receipts.isNotEmpty) {
      children.addAll([
        const SizedBox(height: 6),
        TrustActions(
          context_: TrustContext.dryer,
          ref: book.dryer.id,
          targetId: book.dryer.ownerId,
        ),
      ]);
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

/// Admin: new drying units waiting for approval.
class DryerApprovalsScreen extends StatefulWidget {
  const DryerApprovalsScreen({super.key});

  @override
  State<DryerApprovalsScreen> createState() => _DryerApprovalsScreenState();
}

class _DryerApprovalsScreenState extends State<DryerApprovalsScreen>
    with LoadGuard<DryerApprovalsScreen> {
  List<Dryer>? _list;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final l = await AppScope.read(context).dryer.pendingDryers();
    if (mounted) setState(() => _list = l);
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('dry.adminTitle'))),
      body: _list == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : _list!.isEmpty
          ? Center(child: Text(app.t('dry.none')))
          : ListView(
              children: [
                for (final d in _list!)
                  Card(
                    child: ListTile(
                      key: Key('pending-${d.id}'),
                      title: Text(d.name),
                      subtitle: Text(
                        '${d.place}  •  ${d.phone ?? ''}\n${app.t('dry.capacityShort').replaceAll('{kg}', kgText(d.capacityKg))}  •  ₹${kgText(d.ratePerKg)}',
                      ),
                      isThreeLine: true,
                      trailing: FilledButton(
                        key: Key('approve-${d.id}'),
                        onPressed: () async {
                          if (await dryerTry(
                            context,
                            () => app.dryer.approveDryer(d.id, true),
                          )) {
                            await _load();
                          }
                        },
                        child: Text(app.t('dry.approve')),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// "My dryer is not on ElaCare": WhatsApp invite with the app link. When
/// the dryer joins and adds this planter's phone, the kg and money show
/// in My drying by themselves.
class InviteDryerCard extends StatelessWidget {
  const InviteDryerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      color: context.tint(Color(0xFFFFF4E0)),
      child: ListTile(
        key: const Key('invite-dryer'),
        leading: Icon(
          Icons.person_add_alt_1_outlined,
          color: context.ink(dryerColor),
        ),
        title: Text(app.t('dry.invite')),
        subtitle: Text(app.t('dry.inviteSub')),
        trailing: const Icon(Icons.share_outlined),
        onTap: () => shareText(
          app
              .t('dry.inviteText')
              .replaceAll('{name}', app.profile?.name ?? '')
              .replaceAll('{link}', appDownloadUrl),
        ),
      ),
    );
  }
}
