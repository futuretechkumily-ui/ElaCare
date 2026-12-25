import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../advisory/places.dart';
import '../../dryer/book.dart';
import '../../dryer/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../account/account_screen.dart';
import '../account/extras_screens.dart';
import '../common/brand.dart';
import '../notify/notifications_screen.dart';
import '../planter/map_pick_screen.dart';
import 'dryer_money.dart';
import 'dryer_ops.dart';
import 'dryer_widgets.dart';
import '../common/app_theme.dart';

/// Home of the "Cardamom dryer" login: unit setup, then the drying ERP.
class DryerHome extends StatefulWidget {
  const DryerHome({super.key});

  @override
  State<DryerHome> createState() => _DryerHomeState();
}

class _DryerHomeState extends State<DryerHome> with LoadGuard<DryerHome> {
  bool _loading = true;
  Dryer? _dryer;
  DryerAccess _access = DryerAccess.owner;
  DryerBook? _book;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.read(context);
    final mine = await app.dryer.myDryer(app.profile!);
    DryerBook? book;
    if (mine != null) book = await app.dryer.book(mine.$1.id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _dryer = mine?.$1;
      _access = mine?.$2 ?? DryerAccess.owner;
      _book = book;
    });
  });

  Future<void> reload() async {
    final d = _dryer;
    if (d == null) return _load();
    final app = AppScope.read(context);
    final book = await app.dryer.book(d.id);
    if (mounted) {
      setState(() {
        _book = book;
        _dryer = book.dryer;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final bar = AppBar(
      backgroundColor: dryerColor,
      foregroundColor: Colors.white,
      title: Text(_dryer?.name ?? app.t('role.dryer')),
      actions: const [PlanterViewButton(), NotificationBell(), AccountButton()],
    );
    if (_loading) {
      return Scaffold(
        appBar: bar,
        body: loadError != null
            ? LoadError(error: loadError!, onRetry: _load)
            : const Center(child: CircularProgressIndicator()),
      );
    }
    if (_dryer == null || _book == null) {
      return Scaffold(
        appBar: bar,
        body: DryerSetupForm(
          onSaved: (_) {
            setState(() => _loading = true);
            _load();
          },
        ),
      );
    }
    final book = _book!;
    final pages = [
      DryerDashboard(book: book, access: _access, onChanged: reload),
      ReceiveTab(book: book, onChanged: reload),
      BatchesTab(book: book, access: _access, onChanged: reload),
      PlantersTab(book: book, access: _access, onChanged: reload),
      MoreTab(book: book, access: _access, onChanged: reload),
    ];
    return Scaffold(
      appBar: bar,
      body: RefreshIndicator(onRefresh: reload, child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            key: const Key('dry-tab-dash'),
            icon: const Icon(Icons.dashboard_outlined),
            label: app.t('dry.nav.dash'),
          ),
          NavigationDestination(
            key: const Key('dry-tab-receive'),
            icon: const Icon(Icons.move_to_inbox_outlined),
            label: app.t('dry.nav.receive'),
          ),
          NavigationDestination(
            key: const Key('dry-tab-batches'),
            icon: const Icon(Icons.local_fire_department_outlined),
            label: app.t('dry.nav.batches'),
          ),
          NavigationDestination(
            key: const Key('dry-tab-planters'),
            icon: const Icon(Icons.people_outline),
            label: app.t('dry.nav.planters'),
          ),
          NavigationDestination(
            key: const Key('dry-tab-more'),
            icon: const Icon(Icons.more_horiz),
            label: app.t('dry.nav.more'),
          ),
        ],
      ),
    );
  }
}

/// Create or edit the unit: name, place on map, capacity, rate, services.
class DryerSetupForm extends StatefulWidget {
  const DryerSetupForm({super.key, this.dryer, required this.onSaved});
  final Dryer? dryer;
  final ValueChanged<Dryer> onSaved;

  @override
  State<DryerSetupForm> createState() => _DryerSetupFormState();
}

class _DryerSetupFormState extends State<DryerSetupForm> {
  late final _name = TextEditingController(text: widget.dryer?.name);
  late final _place = TextEditingController(text: widget.dryer?.place);
  late final _phone = TextEditingController(text: widget.dryer?.phone);
  late final _cap = TextEditingController(
    text: widget.dryer == null ? '' : kgText(widget.dryer!.capacityKg),
  );
  late final _rate = TextEditingController(
    text: kgText(widget.dryer?.ratePerKg ?? 12),
  );
  late final _methods = TextEditingController(
    text: widget.dryer?.methods.join(', ') ?? 'Electric, Firewood',
  );
  late final _services = TextEditingController(
    text: widget.dryer?.services.join(', '),
  );
  late final _hours = TextEditingController(text: widget.dryer?.hours);
  late final _ratios = TextEditingController(
    text: (widget.dryer?.ratios ?? const [5, 6]).map(kgText).join(', '),
  );
  late Place? _point = widget.dryer == null
      ? null
      : Place(widget.dryer!.place, widget.dryer!.lat, widget.dryer!.lon);
  bool _saving = false;

  List<String> _list(String s) => [
    for (final x in s.split(','))
      if (x.trim().isNotEmpty) x.trim(),
  ];

  Future<void> _save() async {
    final app = AppScope.of(context);
    final cap = parseNumber(_cap.text);
    final rate = parseNumber(_rate.text);
    final ratios = [
      for (final x in _list(_ratios.text))
        if ((parseNumber(x) ?? 0) > 1) parseNumber(x)!,
    ];
    if (_name.text.trim().isEmpty ||
        cap == null ||
        cap <= 0 ||
        rate == null ||
        rate < 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
      return;
    }
    final p = _point ?? idukkiPlaces.first;
    final base =
        widget.dryer ??
        Dryer(
          id: '',
          ownerId: app.profile!.id,
          name: '',
          place: '',
          lat: p.lat,
          lon: p.lon,
          capacityKg: cap,
          phone: app.profile!.phone,
        );
    final d = base.copyWith(
      name: _name.text.trim(),
      place: _place.text.trim().isEmpty ? p.name : _place.text.trim(),
      lat: p.lat,
      lon: p.lon,
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      capacityKg: cap,
      ratePerKg: rate,
      methods: _list(_methods.text),
      services: _list(_services.text),
      hours: _hours.text.trim(),
      ratios: ratios.isEmpty ? const [5, 6] : ratios,
    );
    setState(() => _saving = true);
    try {
      final saved = await app.dryer.saveDryer(app.profile!, d);
      if (!mounted) return;
      showSaved(context);
      widget.onSaved(saved);
    } catch (e) {
      if (mounted) showDryerError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    InputDecoration dec(String k) => InputDecoration(labelText: app.t(k));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          app.t('dry.setup'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: context.ink(dryerColor),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('dry-name'),
          controller: _name,
          decoration: dec('dry.name'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('dry-place'),
          controller: _place,
          decoration: dec('dry.place'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('dry-map'),
          icon: Icon(
            _point == null ? Icons.add_location_alt_outlined : Icons.place,
          ),
          label: Text(
            _point == null
                ? app.t('loc.markMap')
                : '${_point!.lat.toStringAsFixed(5)}, ${_point!.lon.toStringAsFixed(5)}',
          ),
          onPressed: () async {
            final picked = await Navigator.of(context).push<Place>(
              MaterialPageRoute(
                builder: (_) => MapPickScreen(
                  start: _point ?? idukkiPlaces.first,
                  titleKey: 'loc.markMap',
                ),
              ),
            );
            if (picked != null) setState(() => _point = picked);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('dry-phone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: dec('dry.phone'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('dry-capacity'),
          controller: _cap,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: dec('dry.capacity'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('dry-rate'),
          controller: _rate,
          enabled: widget.dryer == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: dec('dry.ratePerKg'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('dry-ratios'),
          controller: _ratios,
          decoration: dec('dry.ratios'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _methods, decoration: dec('dry.methods')),
        const SizedBox(height: 12),
        TextField(
          key: const Key('dry-services'),
          controller: _services,
          decoration: dec('dry.services'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _hours, decoration: dec('dry.hours')),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('dry-save'),
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: dryerColor,
          ),
          onPressed: _saving ? null : _save,
          child: Text(app.t('dry.save')),
        ),
        const PoweredBy(),
      ],
    );
  }
}

/// Today / month figures, free space, slot requests, 7-day chart.
class DryerDashboard extends StatelessWidget {
  const DryerDashboard({
    super.key,
    required this.book,
    required this.access,
    required this.onChanged,
  });
  final DryerBook book;
  final DryerAccess access;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.clock();
    final today = DayRange.day(now);
    final month = DayRange.month(now);
    final free = book.dryer.freeToday(now);
    final slots = book.slots.where((s) => s.status == 'requested').toList();
    final h = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700);
    return ListView(
      key: const Key('dry-dashboard'),
      padding: const EdgeInsets.all(12),
      children: [
        if (!book.dryer.approved)
          Card(
            color: context.tint(Color(0xFFFFF4E0)),
            child: ListTile(
              leading: const Icon(Icons.hourglass_top),
              title: Text(app.t('dry.notApproved')),
            ),
          ),
        Card(
          child: ListTile(
            key: const Key('dry-free'),
            leading: Icon(
              Icons.event_available,
              color: context.ink(dryerColor),
            ),
            title: Text(app.t('dry.free')),
            subtitle: Text(
              free == null
                  ? app.t('dry.freeNotSet')
                  : '${kgText(free)} kg  •  ${app.t('dry.capacityShort').replaceAll('{kg}', kgText(book.dryer.capacityKg))}',
            ),
            trailing: access.canRunBatches
                ? TextButton(
                    key: const Key('dry-free-set'),
                    onPressed: () => _setFree(context),
                    child: Text(app.t('dry.update')),
                  )
                : null,
          ),
        ),
        if (slots.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(app.t('dry.slots'), style: h),
          for (final s in slots)
            Card(
              child: ListTile(
                key: Key('slot-${s.id}'),
                title: Text(
                  '${s.planterName ?? ''}  •  ${kgText(s.approxKg)} kg',
                ),
                subtitle: Text(
                  [
                    dayText(s.day),
                    if (s.planterPhone != null) s.planterPhone!,
                    if (s.note != null && s.note!.isNotEmpty) s.note!,
                  ].join('  •  '),
                ),
                trailing: access.canRunBatches
                    ? Wrap(
                        children: [
                          IconButton(
                            key: Key('slot-yes-${s.id}'),
                            tooltip: app.t('dry.slotAccept'),
                            icon: Icon(
                              Icons.check_circle_outline,
                              color: context.ink(Color(0xFF1B7F4B)),
                            ),
                            onPressed: () => _answer(context, s.id, true),
                          ),
                          IconButton(
                            key: Key('slot-no-${s.id}'),
                            tooltip: app.t('dry.slotDecline'),
                            icon: const Icon(
                              Icons.cancel_outlined,
                              color: Colors.red,
                            ),
                            onPressed: () => _answer(context, s.id, false),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
        ],
        const SizedBox(height: 8),
        Text(app.t('dry.today'), style: h),
        const SizedBox(height: 6),
        MetricGrid([
          Metric(
            app.t('dry.received0'),
            kgText(book.receivedIn(today)),
            icon: Icons.move_to_inbox_outlined,
          ),
          Metric(
            app.t('dry.processed0'),
            kgText(book.processedIn(today)),
            icon: Icons.local_fire_department_outlined,
          ),
          Metric(
            app.t('dry.produced0'),
            kgText(book.producedIn(today)),
            icon: Icons.inventory_outlined,
          ),
          Metric(
            app.t('dry.dash.pending'),
            kgText(book.pendingDrying()),
            icon: Icons.hourglass_bottom,
          ),
          Metric(
            app.t('dry.dash.dryStock'),
            kgText(book.dryStock()),
            icon: Icons.warehouse_outlined,
          ),
          Metric(
            app.t('dry.dash.pendingDel'),
            '${book.pendingDeliveries.length}',
            icon: Icons.local_shipping_outlined,
          ),
          if (access.canMoney) ...[
            Metric(
              app.t('dry.labourToday'),
              inr(book.labourIn(today)),
              icon: Icons.currency_rupee,
            ),
            Metric(
              app.t('dry.expToday'),
              inr(book.expensesIn(today)),
              icon: Icons.receipt_long_outlined,
            ),
          ],
          Metric(
            app.t('dry.dash.planters'),
            '${book.planters.length}',
            icon: Icons.people_outline,
          ),
        ]),
        if (access.canMoney) ...[
          const SizedBox(height: 8),
          Text(app.t('dry.thisMonth'), style: h),
          const SizedBox(height: 6),
          MetricGrid([
            Metric(app.t('dry.income'), inr(book.incomeIn(month))),
            Metric(app.t('dry.dash.monthExp'), inr(book.expensesIn(month))),
            Metric(
              app.t('dry.net'),
              inr(book.netIn(month)),
              color: book.netIn(month) < 0 ? Colors.red : null,
            ),
            Metric(app.t('dry.produced0'), kgText(book.producedIn(month))),
          ]),
        ],
        const SizedBox(height: 8),
        Text(app.t('dry.dash.chart'), style: h),
        const SizedBox(height: 6),
        _WeekChart(book: book, now: now),
        const SizedBox(height: 8),
        _RatioCompare(book: book),
        const PoweredBy(),
      ],
    );
  }

  Future<void> _answer(BuildContext context, String id, bool yes) async {
    final app = AppScope.of(context);
    if (await dryerTry(context, () => app.dryer.answerSlot(id, yes))) {
      await onChanged();
    }
  }

  Future<void> _setFree(BuildContext context) async {
    final app = AppScope.of(context);
    final ctrl = TextEditingController(
      text: kgText(book.dryer.freeToday(app.clock()) ?? 0),
    );
    final kg = await showDialog<double>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.t('dry.freeSet')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('dry-free-kg'),
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: app.t('dry.free')),
            ),
            const SizedBox(height: 8),
            Text(
              app.t('dry.freeHint'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(app.t('cancel.short')),
          ),
          FilledButton(
            key: const Key('dry-free-ok'),
            onPressed: () => Navigator.pop(c, parseNumber(ctrl.text)),
            child: Text(app.t('dry.save')),
          ),
        ],
      ),
    );
    if (kg == null || kg < 0 || !context.mounted) return;
    if (await dryerTry(
      context,
      () => app.dryer.setFreeSpace(book.dryer.id, kg, app.clock()),
    )) {
      await onChanged();
    }
  }
}

/// Simple bar pairs: green received vs dry produced, last 7 days.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.book, required this.now});
  final DryerBook book;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final days = [
      for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final green = [for (final d in days) book.receivedIn(DayRange.day(d))];
    final dry = [for (final d in days) book.producedIn(DayRange.day(d))];
    final top = [...green, ...dry, 1.0].reduce((a, b) => a > b ? a : b);
    Widget bar(double v, Color c) => Container(
      width: 10,
      height: 4 + 90 * v / top,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    const g = Color(0xFF4C9A2A);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < days.length; i++)
                    Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            bar(green[i], g),
                            const SizedBox(width: 2),
                            bar(dry[i], dryerColor),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${days[i].day}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 10, height: 10, color: g),
                const SizedBox(width: 4),
                Text(app.t('dry.green')),
                const SizedBox(width: 16),
                Container(width: 10, height: 10, color: dryerColor),
                const SizedBox(width: 4),
                Text(app.t('dry.dry')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Average yield per ratio (5:1 vs 6:1 ...).
class _RatioCompare extends StatelessWidget {
  const _RatioCompare({required this.book});
  final DryerBook book;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final byRatio = <double, (double, double)>{};
    for (final b in book.batches.where((b) => b.dryKg != null)) {
      final v = byRatio[b.ratio] ?? (0, 0);
      byRatio[b.ratio] = (v.$1 + b.greenKg, v.$2 + b.dryKg!);
    }
    if (byRatio.isEmpty) return const SizedBox();
    final keys = byRatio.keys.toList()..sort();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              app.t('dry.dash.ratioCmp'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final r in keys)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${ratioLabel(r)}:  ${kgText(byRatio[r]!.$1)} → ${kgText(byRatio[r]!.$2)} kg  •  ${app.t('dry.yield')} ${yieldPct(byRatio[r]!.$1, byRatio[r]!.$2).toStringAsFixed(1)}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
