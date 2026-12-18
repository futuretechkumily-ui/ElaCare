import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../dryer/book.dart';
import '../../dryer/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/photo_strip.dart';
import 'dryer_money.dart';
import 'dryer_widgets.dart';

/// Receiving form: planter, green kg, bags, quality; labour shown live.
class ReceiveTab extends StatefulWidget {
  const ReceiveTab({super.key, required this.book, required this.onChanged});
  final DryerBook book;
  final Future<void> Function() onChanged;

  @override
  State<ReceiveTab> createState() => _ReceiveTabState();
}

class _ReceiveTabState extends State<ReceiveTab> {
  String? _planter;
  late DateTime _day = AppScope.read(context).clock();
  final _kg = TextEditingController();
  final _bags = TextEditingController();
  final _weights = TextEditingController();
  final _quality = TextEditingController();
  final _moisture = TextEditingController();
  final _by = TextEditingController();
  final _remarks = TextEditingController();
  var _photos = <Uint8List>[];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _kg.addListener(() => setState(() {}));
  }

  Future<void> _newPlanter() async {
    final p = await addPlanterDialog(context, widget.book.dryer.id);
    if (p == null) return;
    await widget.onChanged();
    if (mounted) setState(() => _planter = p);
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final kg = parseNumber(_kg.text);
    final bags = int.tryParse(_bags.text.trim()) ?? 0;
    if (_planter == null || kg == null || kg <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
      return;
    }
    final weights = [
      for (final x in _weights.text.split(','))
        if (parseNumber(x) != null) parseNumber(x)!,
    ];
    setState(() => _saving = true);
    try {
      final r = await app.dryer.addReceipt(
        widget.book.dryer.id,
        planterRef: _planter!,
        receivedAt: _day,
        greenKg: kg,
        bags: bags == 0 && weights.isNotEmpty ? weights.length : bags,
        bagWeights: weights,
        quality: _quality.text.trim().isEmpty ? null : _quality.text.trim(),
        moisture: parseNumber(_moisture.text),
        receivedBy: _by.text.trim().isEmpty ? null : _by.text.trim(),
        remarks: _remarks.text.trim().isEmpty ? null : _remarks.text.trim(),
        photos: _photos,
      );
      await widget.onChanged();
      if (!mounted) return;
      setState(() => _photos = []);
      for (final c in [_kg, _bags, _weights, _quality, _moisture, _remarks]) {
        c.clear();
      }
      final book = await app.dryer.book(widget.book.dryer.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReceiptScreen(
            dryerId: book.dryer.id,
            receiptId: r.id,
            onChanged: widget.onChanged,
          ),
        ),
      );
    } catch (e) {
      if (mounted) showDryerError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = widget.book;
    final rate = book.dryer.ratePerKg;
    final kg = parseNumber(_kg.text) ?? 0;
    InputDecoration dec(String k) => InputDecoration(labelText: app.t(k));
    const num = TextInputType.numberWithOptions(decimal: true);
    final planters = book.planters.where((p) => p.active).toList();
    return ListView(
      key: const Key('dry-receive'),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          app.t('dry.receive'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: dryerColor, fontWeight: FontWeight.w700),
        ),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: const Key('rcv-planter'),
                initialValue: _planter,
                isExpanded: true,
                decoration: dec('dry.pickPlanter'),
                items: [
                  for (final p in planters)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(
                        '${p.code}  ${p.name}${p.phone == null ? '' : '  ${p.phone}'}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _planter = v),
              ),
            ),
            IconButton(
              key: const Key('rcv-new-planter'),
              tooltip: app.t('dry.newPlanter'),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              onPressed: _newPlanter,
            ),
          ],
        ),
        const SizedBox(height: 12),
        DayField(
          label: app.t('dry.date'),
          value: _day,
          onChanged: (d) => setState(() => _day = d),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('rcv-kg'),
          controller: _kg,
          keyboardType: num,
          decoration: dec('dry.greenKg'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('rcv-bags'),
          controller: _bags,
          keyboardType: TextInputType.number,
          decoration: dec('dry.bags'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _weights, decoration: dec('dry.bagWeights')),
        const SizedBox(height: 12),
        TextField(controller: _quality, decoration: dec('dry.quality')),
        const SizedBox(height: 12),
        TextField(
          controller: _moisture,
          keyboardType: num,
          decoration: dec('dry.moisture'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _by, decoration: dec('dry.receivedBy')),
        const SizedBox(height: 12),
        TextField(controller: _remarks, decoration: dec('dry.remarks')),
        const SizedBox(height: 12),
        Card(
          color: const Color(0xFFFFF4E0),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              app
                  .t('dry.labourPreview')
                  .replaceAll('{kg}', kgText(kg))
                  .replaceAll('{rate}', kgText(rate))
                  .replaceAll('{amt}', inr(labourCharge(kg, rate))),
              key: const Key('rcv-labour'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          app.t('dry.weighPhotos'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        Text(
          app.t('dry.weighPhotosHint'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        PhotoStrip(
          key: const Key('rcv-photos'),
          photos: _photos,
          max: 10,
          addLabel: app.t('dry.addPhoto'),
          onChanged: (v) => setState(() => _photos = v),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('rcv-save'),
          style: FilledButton.styleFrom(backgroundColor: dryerColor),
          onPressed: _saving ? null : _save,
          child: Text(app.t('dry.save')),
        ),
        const SizedBox(height: 16),
        _RecentReceipts(book: book, onChanged: widget.onChanged),
      ],
    );
  }
}

class _RecentReceipts extends StatelessWidget {
  const _RecentReceipts({required this.book, required this.onChanged});
  final DryerBook book;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = [...book.receipts]..sort((a, b) => b.no.compareTo(a.no));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          app.t('dry.receipts'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        for (final r in list.take(30))
          ListTile(
            key: Key('receipt-${r.no}'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              '#${r.no}  ${book.planterName(r.planterRef)}  •  ${kgText(r.greenKg)} kg',
            ),
            subtitle: Text(
              '${dayText(r.receivedAt)}  •  ${app.t('dry.unbatched')}: ${kgText(book.unbatchedGreen(r))}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ReceiptScreen(
                  dryerId: book.dryer.id,
                  receiptId: r.id,
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One receipt: details, share to the planter, start a batch.
class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({
    super.key,
    required this.dryerId,
    required this.receiptId,
    required this.onChanged,
  });
  final String dryerId;
  final String receiptId;
  final Future<void> Function() onChanged;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen>
    with LoadGuard<ReceiptScreen> {
  DryerBook? _book;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final b = await AppScope.read(context).dryer.book(widget.dryerId);
    if (mounted) setState(() => _book = b);
  });

  Future<void> _startBatch(DryerReceipt r) async {
    final app = AppScope.of(context);
    final book = _book!;
    final left = book.unbatchedGreen(r);
    final kg = TextEditingController(text: kgText(left));
    var ratio = book.dryer.ratios.isEmpty ? 6.0 : book.dryer.ratios.last;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(app.t('dry.startBatch')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('batch-kg'),
                controller: kg,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: app.t('dry.greenKg')),
                onChanged: (_) => set(() {}),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final x in book.dryer.ratios)
                    ChoiceChip(
                      key: Key('ratio-${kgText(x)}'),
                      label: Text(ratioLabel(x)),
                      selected: ratio == x,
                      onSelected: (_) => set(() => ratio = x),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${app.t('dry.expectedDry')}: ${kgText(expectedDry(parseNumber(kg.text) ?? 0, ratio))}',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(app.t('cancel.short')),
            ),
            FilledButton(
              key: const Key('batch-ok'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(app.t('dry.startBatch')),
            ),
          ],
        ),
      ),
    );
    final green = parseNumber(kg.text);
    if (ok != true || green == null || green <= 0 || !mounted) return;
    if (await dryerTry(
      context,
      () => app.dryer.addBatch(
        widget.dryerId,
        receipt: r,
        greenKg: green,
        ratio: ratio,
      ),
    )) {
      await widget.onChanged();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = _book;
    final r = book?.receipt(widget.receiptId);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text('${app.t('dry.receipt')} #${r?.no ?? ''}'),
      ),
      body: book == null || r == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      receiptText(book, r, app.t),
                      key: const Key('receipt-text'),
                    ),
                  ),
                ),
                if (r.photos.isNotEmpty) ...[
                  ReceiptPhotos(receipt: r, size: 96),
                  const SizedBox(height: 8),
                ],
                ShareRow(
                  id: 'receipt',
                  text: receiptText(book, r, app.t),
                  phone: book.planter(r.planterRef)?.phone,
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(app.t('dry.unbatched')),
                  trailing: Text(
                    kgText(book.unbatchedGreen(r)),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (book.unbatchedGreen(r) > 0)
                  FilledButton.icon(
                    key: const Key('start-batch'),
                    style: FilledButton.styleFrom(backgroundColor: dryerColor),
                    icon: const Icon(Icons.local_fire_department_outlined),
                    label: Text(app.t('dry.startBatch')),
                    onPressed: () => _startBatch(r),
                  ),
                const SizedBox(height: 12),
                for (final b in book.batches.where((b) => b.receiptId == r.id))
                  BatchTile(
                    book: book,
                    batch: b,
                    onChanged: () async {
                      await widget.onChanged();
                      await _load();
                    },
                  ),
              ],
            ),
    );
  }
}

class BatchTile extends StatelessWidget {
  const BatchTile({
    super.key,
    required this.book,
    required this.batch,
    required this.onChanged,
  });
  final DryerBook book;
  final DryerBatch batch;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final b = batch;
    return Card(
      child: ListTile(
        key: Key('batch-${b.no}'),
        title: Text(
          '${app.t('dry.batch')} #${b.no}  •  ${book.planterName(b.planterRef)}',
        ),
        subtitle: Text(
          '${kgText(b.greenKg)} kg  •  ${ratioLabel(b.ratio)}  •  ${app.t('dry.expected')} ${kgText(b.expected)}'
          '${b.dryKg == null ? '' : '  •  ${app.t('dry.actual')} ${kgText(b.dryKg!)}'}',
        ),
        trailing: StatusChip(b.status),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BatchScreen(
              dryerId: book.dryer.id,
              batchId: b.id,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );
  }
}

/// All batches, newest first, with a status filter.
class BatchesTab extends StatefulWidget {
  const BatchesTab({
    super.key,
    required this.book,
    required this.access,
    required this.onChanged,
  });
  final DryerBook book;
  final DryerAccess access;
  final Future<void> Function() onChanged;

  @override
  State<BatchesTab> createState() => _BatchesTabState();
}

class _BatchesTabState extends State<BatchesTab> {
  BatchStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = widget.book;
    final waiting = book.receipts.where((r) => book.unbatchedGreen(r) > 0);
    final list =
        book.batches
            .where((b) => _filter == null || b.status == _filter)
            .toList()
          ..sort((a, b) => b.no.compareTo(a.no));
    return ListView(
      key: const Key('dry-batches'),
      padding: const EdgeInsets.all(12),
      children: [
        if (waiting.isNotEmpty) ...[
          Text(
            app.t('dry.unbatched'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final r in waiting)
            ListTile(
              key: Key('waiting-${r.no}'),
              dense: true,
              leading: const Icon(Icons.hourglass_bottom),
              title: Text(
                '#${r.no}  ${book.planterName(r.planterRef)}  •  ${kgText(book.unbatchedGreen(r))} kg',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReceiptScreen(
                    dryerId: book.dryer.id,
                    receiptId: r.id,
                    onChanged: widget.onChanged,
                  ),
                ),
              ),
            ),
          const Divider(),
        ],
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: Text(app.t('dry.all')),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final s in BatchStatus.values)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(app.t('dry.status.${s.name}')),
                    selected: _filter == s,
                    onSelected: (_) => setState(() => _filter = s),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(app.t('dry.none'))),
          ),
        for (final b in list)
          BatchTile(book: book, batch: b, onChanged: widget.onChanged),
      ],
    );
  }
}

/// One batch: move status, enter dry kg + machine hours, deliver.
class BatchScreen extends StatefulWidget {
  const BatchScreen({
    super.key,
    required this.dryerId,
    required this.batchId,
    required this.onChanged,
  });
  final String dryerId;
  final String batchId;
  final Future<void> Function() onChanged;

  @override
  State<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState extends State<BatchScreen> with LoadGuard<BatchScreen> {
  DryerBook? _book;
  final _dry = TextEditingController();
  final _hours = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => guard(() async {
    final b = await AppScope.read(context).dryer.book(widget.dryerId);
    if (!mounted) return;
    final batch = b.batch(widget.batchId);
    setState(() {
      _book = b;
      if (batch?.dryKg != null) _dry.text = kgText(batch!.dryKg!);
      if (batch?.machineHours != null) {
        _hours.text = kgText(batch!.machineHours!);
      }
    });
  });

  Future<void> _update(DryerBatch b, {BatchStatus? status}) async {
    final app = AppScope.of(context);
    final now = app.clock();
    final dry = parseNumber(_dry.text);
    final hours = parseNumber(_hours.text);
    final next = b.copyWith(
      status: status,
      dryKg: dry,
      machineHours: hours,
      startedOn: status == BatchStatus.drying && b.startedOn == null
          ? now
          : null,
      completedOn:
          (status == BatchStatus.completed || status == BatchStatus.ready) &&
              b.completedOn == null
          ? now
          : null,
    );
    if (await dryerTry(context, () => app.dryer.updateBatch(next))) {
      await widget.onChanged();
      await _load();
      if (mounted) showSaved(context);
    }
  }

  Future<void> _deliver(DryerBatch b) async {
    final app = AppScope.of(context);
    final book = _book!;
    final kg = TextEditingController(text: kgText(book.dryInHand(b)));
    final bags = TextEditingController(text: '1');
    final by = TextEditingController();
    final to = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.t('dry.deliver')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('del-kg'),
                controller: kg,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: app.t('dry.dry')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bags,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: app.t('dry.bags')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: by,
                decoration: InputDecoration(
                  labelText: app.t('dry.deliveredBy'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: to,
                decoration: InputDecoration(
                  labelText: app.t('dry.receivedByPlanter'),
                ),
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
            key: const Key('del-ok'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(app.t('dry.deliver')),
          ),
        ],
      ),
    );
    final dry = parseNumber(kg.text);
    if (ok != true || dry == null || dry <= 0 || !mounted) return;
    DryerDelivery? d;
    if (await dryerTry(context, () async {
      d = await app.dryer.addDelivery(
        widget.dryerId,
        batch: b,
        dryKg: dry,
        day: app.clock(),
        bags: int.tryParse(bags.text.trim()) ?? 1,
        deliveredBy: by.text.trim().isEmpty ? null : by.text.trim(),
        receivedBy: to.text.trim().isEmpty ? null : to.text.trim(),
      );
    })) {
      await widget.onChanged();
      await _load();
      if (!mounted || d == null) return;
      final p = book.planter(b.planterRef);
      final text = [
        '*${book.dryer.name}*',
        '${app.t('dry.delivery')} #${d!.no}  ${dayText(d!.deliveredOn)}',
        '${app.t('dry.planter')}: ${p?.name ?? ''}',
        '${app.t('dry.batch')} #${b.no}: ${kgText(dry)} kg ${app.t('dry.dry')}',
        '- ElaCare',
      ].join('\n');
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(text),
          actions: [ShareRow(id: 'delivery', text: text, phone: p?.phone)],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final book = _book;
    final b = book?.batch(widget.batchId);
    final h = const TextStyle(fontWeight: FontWeight.w700);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: dryerColor,
        foregroundColor: Colors.white,
        title: Text('${app.t('dry.batch')} #${b?.no ?? ''}'),
      ),
      body: book == null || b == null
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(book.planterName(b.planterRef), style: h),
                    ),
                    StatusChip(b.status),
                  ],
                ),
                const SizedBox(height: 8),
                MetricGrid([
                  Metric(app.t('dry.greenKg'), kgText(b.greenKg)),
                  Metric(app.t('dry.ratio'), ratioLabel(b.ratio)),
                  Metric(app.t('dry.expectedDry'), kgText(b.expected)),
                  Metric(
                    app.t('dry.actualDry'),
                    b.dryKg == null ? '-' : kgText(b.dryKg!),
                  ),
                  if (b.dryKg != null) ...[
                    Metric(
                      app.t('dry.yield'),
                      b.yieldPercent!.toStringAsFixed(2),
                    ),
                    Metric(
                      app.t('dry.difference'),
                      kgText(b.difference!),
                      color: b.difference! < 0 ? Colors.red : null,
                    ),
                    Metric(app.t('dry.loss'), kgText(b.loss!)),
                    Metric(app.t('dry.dryInHand'), kgText(book.dryInHand(b))),
                  ],
                ]),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('batch-dry'),
                  controller: _dry,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: app.t('dry.enterDry')),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('batch-hours'),
                  controller: _hours,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: app.t('dry.machineHours'),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('batch-save'),
                  onPressed: () => _update(b),
                  child: Text(app.t('dry.update')),
                ),
                const SizedBox(height: 12),
                if (b.status != BatchStatus.delivered) ...[
                  Text(app.t('dry.nextStatus'), style: h),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final s in [
                        BatchStatus.drying,
                        BatchStatus.partial,
                        BatchStatus.completed,
                        BatchStatus.ready,
                      ])
                        if (s.index > b.status.index)
                          ActionChip(
                            key: Key('status-${s.name}'),
                            label: Text(app.t('dry.status.${s.name}')),
                            onPressed: () => _update(b, status: s),
                          ),
                    ],
                  ),
                ],
                if (b.dryKg != null && book.dryInHand(b) > 0) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('batch-deliver'),
                    style: FilledButton.styleFrom(backgroundColor: dryerColor),
                    icon: const Icon(Icons.local_shipping_outlined),
                    label: Text(app.t('dry.deliver')),
                    onPressed: () => _deliver(b),
                  ),
                ],
                const SizedBox(height: 12),
                for (final d in book.deliveries.where((d) => d.batchId == b.id))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(
                      '${app.t('dry.delivery')} #${d.no}  •  ${kgText(d.dryKg)} kg',
                    ),
                    subtitle: Text(dayText(d.deliveredOn)),
                  ),
              ],
            ),
    );
  }
}
