import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../staff/pay.dart';
import '../../staff/staff.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../dryer/receipt_card.dart' show capturePng;
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

/// Shares a pay slip picture; tests replace it.
Future<void> Function(List<XFile> files, String text) sharePayFiles =
    (files, text) async {
      await SharePlus.instance.share(ShareParams(files: files, text: text));
    };

String _monthName(AppState app, DateTime m) =>
    '${app.t('month.${m.month}')} ${m.year}';

String _days(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

double? _money(String s) {
  final v = double.tryParse(s.replaceAll(',', '').trim());
  return v == null ? null : round2(v);
}

/// Owner, on a staff member's month: salary, advances and the pay slip.
class PayCard extends StatefulWidget {
  const PayCard({
    super.key,
    required this.member,
    required this.month,
    required this.summary,
  });
  final StaffMember member;
  final DateTime month;
  final MonthSummary summary;

  @override
  State<PayCard> createState() => _PayCardState();
}

class _PayCardState extends State<PayCard> {
  StaffPay? _pay;
  List<StaffAdvance> _advances = [];
  PaySlip? _slip;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(PayCard old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) unawaited(_load());
  }

  Future<void> _load() async {
    final app = AppScope.read(context);
    final me = app.profile!.id;
    setState(() => _loading = true);
    try {
      final pays = await app.pay.pays(me);
      final adv = await app.pay.advances(me, widget.month);
      final slips = await app.pay.slips(me, widget.month);
      if (!mounted) return;
      setState(() {
        _pay = pays[widget.member.id];
        _advances = [
          for (final a in adv)
            if (a.staffId == widget.member.id) a,
        ];
        _slip = slips.where((s) => s.staffId == widget.member.id).firstOrNull;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _editPay() async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final got = await showDialog<StaffPay>(
      context: context,
      builder: (_) => _RateDialog(start: _pay),
    );
    if (got == null) return;
    try {
      await app.pay.savePay(app.profile!.id, widget.member.id, got);
      await _load();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('pay.failed'))));
    }
  }

  Future<void> _addAdvance() async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final got = await showDialog<(double, String)>(
      context: context,
      builder: (_) => const _AdvanceDialog(),
    );
    if (got == null) return;
    final now = app.clock();
    final m = widget.month;
    // Given today, or on the last day of a past month being settled.
    final day = now.year == m.year && now.month == m.month
        ? DateTime(now.year, now.month, now.day)
        : DateTime(m.year, m.month + 1, 0);
    try {
      await app.pay.addAdvance(
        app.profile!.id,
        StaffAdvance(
          id: '',
          staffId: widget.member.id,
          day: day,
          amount: got.$1,
          note: got.$2,
        ),
      );
      await _load();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('pay.failed'))));
    }
  }

  Future<void> _openSlip() async {
    final pay = _pay;
    if (pay == null) return;
    final slip =
        _slip ??
        draftSlip(
          staffId: widget.member.id,
          month: widget.month,
          pay: pay,
          s: widget.summary,
          advances: _advances,
        );
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PaySlipScreen(member: widget.member, slip: slip),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final bold = Theme.of(context).textTheme.titleMedium;
    final pay = _pay;
    final advTotal = _advances.fold(0.0, (t, a) => t + a.amount);
    return Card(
      key: const Key('pay-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.payments_outlined, color: context.ink(_green)),
                const SizedBox(width: 8),
                Expanded(child: Text(app.t('pay.title'), style: bold)),
              ],
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(8),
                child: LinearProgressIndicator(),
              )
            else if (_error != null)
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(app.t('pay.failed')),
              )
            else ...[
              ListTile(
                key: const Key('pay-rate-tile'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  pay == null
                      ? app.t('pay.notSet')
                      : '${app.t('pay.type.${pay.type.name}')}: ${formatInr(pay.rate)}',
                ),
                subtitle: Text(app.t('pay.tapToChange')),
                trailing: const Icon(Icons.edit_outlined),
                onTap: _editPay,
              ),
              Text(
                '${app.t('pay.advances')} (${_monthName(app, widget.month)}): ${formatInr(advTotal)}',
                key: const Key('pay-adv-total'),
              ),
              for (final a in _advances)
                ListTile(
                  key: Key('adv-${a.id}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${a.day.day}/${a.day.month} · ${formatInr(a.amount)}',
                  ),
                  subtitle: a.note.isEmpty ? null : Text(a.note),
                  trailing: _slip?.paidOn != null
                      ? null
                      : IconButton(
                          key: Key('adv-del-${a.id}'),
                          tooltip: app.t('pay.delete'),
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await app.pay.deleteAdvance(a);
                            await _load();
                          },
                        ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('adv-add'),
                  onPressed: _addAdvance,
                  icon: const Icon(Icons.add),
                  label: Text(app.t('pay.advanceAdd')),
                ),
              ),
              const SizedBox(height: 4),
              FilledButton.icon(
                key: const Key('pay-slip'),
                style: FilledButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: _green,
                ),
                onPressed: pay == null ? null : _openSlip,
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(
                  _slip == null
                      ? app.t('pay.makeSlip')
                      : app.t(
                          _slip!.paidOn == null
                              ? 'pay.openSlip'
                              : 'pay.paidSlip',
                        ),
                ),
              ),
              if (pay == null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    app.t('pay.setFirst'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RateDialog extends StatefulWidget {
  const _RateDialog({this.start});
  final StaffPay? start;

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  late var _type = widget.start?.type ?? PayType.month;
  late final _rate = TextEditingController(
    text: widget.start == null ? '' : widget.start!.rate.round().toString(),
  );

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  void _save() {
    final v = _money(_rate.text);
    if (v == null || v <= 0) return;
    Navigator.pop(context, StaffPay(type: _type, rate: v));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('pay.setTitle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<PayType>(
              segments: [
                for (final t in PayType.values)
                  ButtonSegment(
                    value: t,
                    label: Text(
                      app.t('pay.type.${t.name}'),
                      key: Key('pay-type-${t.name}'),
                    ),
                  ),
              ],
              selected: {_type},
              onSelectionChanged: (v) => setState(() => _type = v.first),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('pay-rate'),
              controller: _rate,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: app.t('pay.rate.${_type.name}'),
                prefixText: '₹ ',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(app.t('pay.cancel')),
        ),
        TextButton(
          key: const Key('pay-rate-save'),
          onPressed: _save,
          child: Text(app.t('pay.save')),
        ),
      ],
    );
  }
}

class _AdvanceDialog extends StatefulWidget {
  const _AdvanceDialog();

  @override
  State<_AdvanceDialog> createState() => _AdvanceDialogState();
}

class _AdvanceDialogState extends State<_AdvanceDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final v = _money(_amount.text);
    if (v == null || v <= 0) return;
    Navigator.pop(context, (v, _note.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('pay.advanceAdd')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('adv-amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: app.t('pay.amount'),
                prefixText: '₹ ',
              ),
            ),
            TextField(
              key: const Key('adv-note'),
              controller: _note,
              maxLength: 200,
              decoration: InputDecoration(labelText: app.t('pay.note')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(app.t('pay.cancel')),
        ),
        TextButton(
          key: const Key('adv-save'),
          onPressed: _save,
          child: Text(app.t('pay.save')),
        ),
      ],
    );
  }
}

/// Make, change, share and mark paid one month's slip.
class PaySlipScreen extends StatefulWidget {
  const PaySlipScreen({super.key, required this.member, required this.slip});
  final StaffMember member;
  final PaySlip slip;

  @override
  State<PaySlipScreen> createState() => _PaySlipScreenState();
}

class _PaySlipScreenState extends State<PaySlipScreen> {
  late PaySlip _slip = widget.slip;
  late final _daysCtl = TextEditingController(text: _days(_slip.paidDays));
  late final _extra = TextEditingController(text: _amt(_slip.extra));
  late final _deduction = TextEditingController(text: _amt(_slip.deduction));
  late final _note = TextEditingController(text: _slip.note);
  final _boundary = GlobalKey();
  bool _busy = false;

  static String _amt(double v) => v == 0 ? '' : _days(v);

  bool get _paid => _slip.paidOn != null;

  @override
  void dispose() {
    _daysCtl.dispose();
    _extra.dispose();
    _deduction.dispose();
    _note.dispose();
    super.dispose();
  }

  void _recalc() {
    final days = _money(_daysCtl.text);
    setState(() {
      _slip = _slip.copyWith(
        paidDays: days == null
            ? _slip.paidDays
            : days.clamp(0, _slip.daysInMonth).toDouble(),
        extra: _money(_extra.text) ?? 0,
        deduction: _money(_deduction.text) ?? 0,
        note: _note.text,
      );
    });
  }

  Future<void> _save({PaidBy? paidBy}) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    _recalc();
    if (_slip.net < 0) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('pay.negative'))));
      return;
    }
    setState(() => _busy = true);
    try {
      final now = app.clock();
      final saved = await app.pay.saveSlip(
        app.profile!.id,
        paidBy == null
            ? _slip
            : _slip.copyWith(
                paidOn: DateTime(now.year, now.month, now.day),
                paidBy: paidBy,
              ),
      );
      if (!mounted) return;
      setState(() => _slip = saved);
      messenger.showSnackBar(
        SnackBar(
          content: Text(app.t(paidBy == null ? 'pay.saved' : 'pay.markedPaid')),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('pay.failed'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _paidWith() async {
    final app = AppScope.read(context);
    final by = await showModalBottomSheet<PaidBy>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final b in PaidBy.values)
              ListTile(
                key: Key('paid-${b.name}'),
                leading: const Icon(Icons.check_circle_outline),
                title: Text(app.t('pay.by.${b.name}')),
                onTap: () => Navigator.pop(c, b),
              ),
          ],
        ),
      ),
    );
    if (by != null) await _save(paidBy: by);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final saved = _slip.id != null;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('pay.slipTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (!_paid) ...[
            TextField(
              key: const Key('slip-days'),
              controller: _daysCtl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _recalc(),
              decoration: InputDecoration(
                labelText: app.t('pay.paidDays'),
                helperText: app
                    .t('pay.paidDaysHelp')
                    .replaceAll('{n}', '${_slip.daysInMonth}'),
              ),
            ),
            TextField(
              key: const Key('slip-extra'),
              controller: _extra,
              keyboardType: TextInputType.number,
              onChanged: (_) => _recalc(),
              decoration: InputDecoration(
                labelText: app.t('pay.extra'),
                prefixText: '₹ ',
              ),
            ),
            TextField(
              key: const Key('slip-deduction'),
              controller: _deduction,
              keyboardType: TextInputType.number,
              onChanged: (_) => _recalc(),
              decoration: InputDecoration(
                labelText: app.t('pay.deduction'),
                prefixText: '₹ ',
              ),
            ),
            TextField(
              key: const Key('slip-note'),
              controller: _note,
              maxLength: 300,
              onChanged: (_) => _recalc(),
              decoration: InputDecoration(labelText: app.t('pay.note')),
            ),
            const SizedBox(height: 8),
          ],
          RepaintBoundary(
            key: _boundary,
            child: LightPicture(
              child: PaySlipCard(
                slip: _slip,
                staffName: widget.member.name,
                storeName: app.profile?.name ?? '',
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_busy) const LinearProgressIndicator(),
          if (!_paid)
            FilledButton.icon(
              key: const Key('slip-save'),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: _green,
              ),
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(app.t('pay.saveSlip')),
            ),
          if (saved && !_paid) ...[
            const SizedBox(height: 6),
            OutlinedButton.icon(
              key: const Key('slip-paid'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _busy ? null : _paidWith,
              icon: const Icon(Icons.price_check),
              label: Text(app.t('pay.markPaid')),
            ),
          ],
          if (saved) ...[
            const SizedBox(height: 6),
            PayShareButton(
              boundary: _boundary,
              caption:
                  '${app.t('pay.slipTitle')} · ${widget.member.name} · ${_monthName(app, _slip.month)}',
            ),
          ],
        ],
      ),
    );
  }
}

/// "Send on WhatsApp" for a slip picture.
class PayShareButton extends StatefulWidget {
  const PayShareButton({
    super.key,
    required this.boundary,
    required this.caption,
  });
  final GlobalKey boundary;
  final String caption;

  @override
  State<PayShareButton> createState() => _PayShareButtonState();
}

class _PayShareButtonState extends State<PayShareButton> {
  bool _busy = false;

  Future<void> _share() async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final png = await capturePng(widget.boundary);
      final dir = await getTemporaryDirectory();
      final f = File(
        '${dir.path}/payslip_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await f.writeAsBytes(png);
      await sharePayFiles([
        XFile(f.path, mimeType: 'image/png'),
      ], widget.caption);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('pay.failed'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    key: const Key('slip-share'),
    style: FilledButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: const Color(0xFF1F8F4E),
    ),
    onPressed: _busy ? null : _share,
    icon: const Icon(Icons.share_outlined),
    label: Text(AppScope.of(context).t('pay.share')),
  );
}

/// The slip as a picture: always on white.
class PaySlipCard extends StatelessWidget {
  const PaySlipCard({
    super.key,
    required this.slip,
    required this.staffName,
    required this.storeName,
  });
  final PaySlip slip;
  final String staffName;
  final String storeName;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = slip;
    const ink = Color(0xFF1B1B1B);
    const soft = Color(0xFF5B6B61);
    Widget row(String label, String value, {bool strong = false, Key? key}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: strong ? ink : soft,
                    fontWeight: strong ? FontWeight.w700 : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                value,
                key: key,
                style: TextStyle(
                  color: context.ink(ink),
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                  fontSize: strong ? 18 : null,
                ),
              ),
            ],
          ),
        );
    return Material(
      key: const Key('slip-card'),
      color: context.tint(Colors.white),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: DefaultTextStyle(
        style: TextStyle(color: context.ink(ink), fontSize: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: _green,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${app.t('pay.slipTitle')} · ${_monthName(app, s.month)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Text(
                    staffName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (storeName.isNotEmpty)
                    Text(
                      storeName,
                      style: const TextStyle(color: Colors.white),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    [
                      '${app.t('pay.present')}: ${_days(s.present)}',
                      if (s.halfDays > 0) '${app.t('pay.half')}: ${s.halfDays}',
                      if (s.leaveDays > 0)
                        '${app.t('pay.leave')}: ${s.leaveDays}',
                      if (s.offDays > 0) '${app.t('pay.off')}: ${s.offDays}',
                      if (s.absentDays > 0)
                        '${app.t('pay.absent')}: ${s.absentDays}',
                      if (s.lateDays > 0) '${app.t('pay.late')}: ${s.lateDays}',
                    ].join(' · '),
                    style: TextStyle(color: context.ink(soft), fontSize: 13),
                  ),
                  const Divider(),
                  row(
                    s.type == PayType.month
                        ? app
                              .t('pay.lineMonth')
                              .replaceAll('{rate}', formatInr(s.rate))
                              .replaceAll('{d}', _days(s.paidDays))
                              .replaceAll('{n}', '${s.daysInMonth}')
                        : app
                              .t('pay.lineDay')
                              .replaceAll('{rate}', formatInr(s.rate))
                              .replaceAll('{d}', _days(s.paidDays)),
                    formatInr(s.gross),
                  ),
                  if (s.extra > 0)
                    row(app.t('pay.extra'), '+ ${formatInr(s.extra)}'),
                  if (s.advances > 0)
                    row(app.t('pay.advances'), '− ${formatInr(s.advances)}'),
                  if (s.deduction > 0)
                    row(app.t('pay.deduction'), '− ${formatInr(s.deduction)}'),
                  const Divider(),
                  row(
                    app.t('pay.net'),
                    formatInr(s.net),
                    strong: true,
                    key: const Key('slip-net'),
                  ),
                  if (s.note.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(s.note.trim()),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    s.paidOn == null
                        ? app.t('pay.notPaid')
                        : app
                              .t('pay.paidOn')
                              .replaceAll(
                                '{date}',
                                '${s.paidOn!.day} ${app.t('month.${s.paidOn!.month}')} ${s.paidOn!.year}',
                              )
                              .replaceAll(
                                '{by}',
                                app.t(
                                  'pay.by.${(s.paidBy ?? PaidBy.cash).name}',
                                ),
                              ),
                    key: const Key('slip-status'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: s.paidOn == null
                          ? const Color(0xFFB26A00)
                          : const Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ElaCare · elacare.in',
                    style: TextStyle(color: context.ink(soft), fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Staff: their own pay slips.
class MySlipsScreen extends StatefulWidget {
  const MySlipsScreen({super.key, required this.job});
  final StaffJob job;

  @override
  State<MySlipsScreen> createState() => _MySlipsScreenState();
}

class _MySlipsScreenState extends State<MySlipsScreen> {
  late Future<List<PaySlip>> _load = AppScope.read(context).pay
      .mySlips(widget.job);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('pay.mySlips'))),
      body: FutureBuilder<List<PaySlip>>(
        future: _load,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _load = app.pay.mySlips(widget.job);
                }),
                icon: const Icon(Icons.refresh),
                label: Text(app.t('pay.failed')),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  app.t('pay.noSlips'),
                  key: const Key('my-slips-empty'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final s in list) ...[
                _MySlip(slip: s, job: widget.job),
                const SizedBox(height: 16),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MySlip extends StatelessWidget {
  _MySlip({required this.slip, required this.job});
  final PaySlip slip;
  final StaffJob job;
  final _boundary = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _boundary,
          child: LightPicture(
            child: PaySlipCard(
              slip: slip,
              staffName: job.staffName,
              storeName: job.storeName,
            ),
          ),
        ),
        const SizedBox(height: 6),
        PayShareButton(
          boundary: _boundary,
          caption:
              '${app.t('pay.slipTitle')} · ${job.staffName} · ${_monthName(app, slip.month)}',
        ),
      ],
    );
  }
}
