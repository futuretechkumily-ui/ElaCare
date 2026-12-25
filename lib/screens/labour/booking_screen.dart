import 'package:material_ui/material_ui.dart';

import '../../contact/contact.dart';
import '../../labour/labour.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/call_buttons.dart';
import '../common/location_actions.dart';
import 'labour_widgets.dart';
import '../common/app_theme.dart';

/// A booking in a list, opens [BookingScreen].
class BookingTile extends StatelessWidget {
  const BookingTile({
    super.key,
    required this.booking,
    required this.types,
    required this.planterSide,
    required this.onChanged,
  });
  final LabourBooking booking;
  final List<WorkType> types;
  final bool planterSide;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final b = booking;
    return Card(
      key: Key('booking-${b.id}'),
      color: b.status == BookingStatus.booked
          ? context.tint(Color(0xFFE6F0E8))
          : null,
      child: ListTile(
        leading: const Icon(Icons.handshake_outlined),
        title: Text(
          '${jobName(app, types, b.job)} · ${planterSide ? b.group.name : b.job.planterName}',
        ),
        subtitle: Text(
          '${b.workers} ${app.t('lab.people')} · ${wageText(app, b.wage)}\n${dateRange(b.job.startDate, b.job.endDate)} · ${app.t('lab.booking.${b.status.name}')}',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => BookingScreen(bookingId: b.id)),
          );
          await onChanged();
        },
      ),
    );
  }
}

/// Work slip, phone, daily attendance, pay confirmation, rating, complaint.
class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  LabourBooking? _b;
  Contact? _contact;
  List<WorkType> _types = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final b = await app.labour.booking(widget.bookingId, me.id);
    final types = await app.labour.workTypes();
    final c = b == null ? null : await app.labour.contact(me, b.id);
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _b = b;
      _types = types;
      _contact = c;
    });
  }

  bool get _planter =>
      _b != null && AppScope.of(context).profile!.id == _b!.job.planterId;

  Future<void> _step(String step) async {
    final app = AppScope.of(context);
    try {
      await app.labour.bookingStep(app.profile!, widget.bookingId, step);
    } catch (e) {
      if (mounted) showLabourError(context, e);
    }
    if (mounted) await _load();
  }

  Future<void> _rate(int stars) async {
    final app = AppScope.of(context);
    try {
      await app.labour.rate(app.profile!, widget.bookingId, stars);
      if (mounted) showLabourDone(context, 'lab.thanks');
    } catch (e) {
      if (mounted) showLabourError(context, e);
    }
    if (mounted) await _load();
  }

  Future<void> _report() async {
    final app = AppScope.of(context);
    final c = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.t('lab.report')),
        content: TextField(
          key: const Key('report-text'),
          controller: c,
          maxLines: 3,
          maxLength: 500,
          decoration: InputDecoration(hintText: app.t('lab.reportHint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(app.t('lab.cancel')),
          ),
          FilledButton(
            key: const Key('report-send'),
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(app.t('lab.send')),
          ),
        ],
      ),
    );
    if (text == null || text.length < 3 || !mounted) return;
    final b = _b!;
    await app.labour.report(
      app.profile!,
      text,
      bookingId: b.id,
      targetId: _planter ? b.group.leaderId : b.job.planterId,
    );
    if (mounted) showLabourDone(context, 'lab.reportSent');
  }

  Future<void> _attendance(DateTime day, int current) async {
    final app = AppScope.of(context);
    final c = TextEditingController(text: '$current');
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${app.t('lab.present')} · ${labourDate(day)}'),
        content: TextField(
          key: const Key('att-count'),
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
        ),
        actions: [
          FilledButton(
            key: const Key('att-save'),
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text.trim())),
            child: Text(app.t('lab.save')),
          ),
        ],
      ),
    );
    if (n == null || n < 0) return;
    await app.labour.setAttendance(widget.bookingId, day, n);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final b = _b;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: labourGreen,
        foregroundColor: Colors.white,
        title: Text(app.t('lab.slip')),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : b == null
          ? Center(child: Text(app.t('lab.err.generic')))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [_slip(app, b), ..._body(app, b)],
            ),
    );
  }

  Widget _slip(AppState app, LabourBooking b) {
    final j = b.job;
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              app.t(k),
              style: TextStyle(color: context.ink(Color(0xFF555555))),
            ),
          ),
          Expanded(
            child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    final extras = [
      if (j.food) app.t('lab.food'),
      if (j.stay) app.t('lab.stay'),
      if (j.transport) app.t('lab.transport'),
    ];
    return Card(
      key: const Key('work-slip'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: labourGreen, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              app.t('lab.slip'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.ink(labourGreen),
              ),
            ),
            const Divider(),
            row('lab.workType', jobName(app, _types, j)),
            row('lab.planter', j.planterName),
            row('lab.group', '${b.group.name} (${b.group.leaderName})'),
            row('lab.place', j.place),
            row(
              'lab.dates',
              '${dateRange(j.startDate, j.endDate)} (${j.days} ${app.t('lab.days')})',
            ),
            row('lab.workers', '${b.workers}'),
            row('lab.wagePerDay', formatInr(b.wage)),
            if (extras.isNotEmpty) row('lab.provided', extras.join(', ')),
            row('lab.status', app.t('lab.booking.${b.status.name}')),
            const SizedBox(height: 6),
            Text(
              app.t('lab.slipNote'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(AppState app, LabourBooking b) {
    final planter = _planter;
    final today = DateTime(
      app.clock().year,
      app.clock().month,
      app.clock().day,
    );
    final days = [
      for (var i = 0; i < b.job.days; i++)
        b.job.startDate.add(Duration(days: i)),
    ].where((d) => !d.isAfter(today)).toList();
    return [
      if (_contact != null) ...[
        SectionTitle(
          planter ? app.t('lab.leaderPhone') : app.t('lab.planterPhone'),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _contact!.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                CallButtons(id: 'labour', phone: _contact!.phone),
                if (planter && b.group.lat != null && b.group.lon != null) ...[
                  const SizedBox(height: 6),
                  LocationActions(
                    id: 'labour',
                    lat: b.group.lat!,
                    lon: b.group.lon!,
                    label: b.group.name,
                  ),
                ] else if (!planter &&
                    b.job.lat != null &&
                    b.job.lon != null) ...[
                  const SizedBox(height: 6),
                  LocationActions(
                    id: 'labour',
                    lat: b.job.lat!,
                    lon: b.job.lon!,
                    label: '${b.job.planterName} · ${b.job.place}',
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
      if (planter && b.group.members.isNotEmpty) ...[
        SectionTitle(app.t('lab.team')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(b.group.members.map((m) => m.name).join(', ')),
          ),
        ),
      ],
      SectionTitle(app.t('lab.attendance')),
      if (days.isEmpty)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(app.t('lab.notStarted')),
        ),
      for (final d in days)
        Card(
          child: ListTile(
            key: Key('att-${d.day}-${d.month}'),
            dense: true,
            title: Text(labourDate(d)),
            trailing: Text(
              b.attendance[d] == null
                  ? '—'
                  : '${b.attendance[d]} ${app.t('lab.people')}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            onTap: planter && b.status == BookingStatus.booked
                ? () => _attendance(d, b.attendance[d] ?? b.workers)
                : null,
          ),
        ),
      Card(
        color: context.tint(Color(0xFFF4F1E8)),
        child: ListTile(
          key: const Key('amount-due'),
          title: Text(app.t('lab.total')),
          subtitle: Text(
            '${b.workerDays} ${app.t('lab.workerDays')} × ${formatInr(b.wage)}',
          ),
          trailing: Text(
            formatInr(b.amountDue),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
      ),
      const SizedBox(height: 8),
      if (planter && b.status == BookingStatus.booked)
        FilledButton.icon(
          key: const Key('mark-paid'),
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: labourGreen,
          ),
          icon: const Icon(Icons.payments_outlined),
          label: Text(app.t('lab.markPaid')),
          onPressed: () => _step('paid'),
        ),
      if (b.paidMarked)
        ListTile(
          leading: Icon(
            b.paidConfirmed ? Icons.verified : Icons.hourglass_bottom,
            color: b.paidConfirmed
                ? labourGreen
                : context.ink(Color(0xFF9A6A00)),
          ),
          title: Text(
            app.t(b.paidConfirmed ? 'lab.paidConfirmed' : 'lab.paidMarked'),
          ),
        ),
      if (!planter && b.paidMarked && !b.paidConfirmed)
        FilledButton.icon(
          key: const Key('confirm-paid'),
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: labourPurple,
          ),
          icon: const Icon(Icons.check),
          label: Text(app.t('lab.confirmPaid')),
          onPressed: () => _step('received'),
        ),
      if (b.status == BookingStatus.done) ...[
        SectionTitle(
          planter ? app.t('lab.rateGroup') : app.t('lab.ratePlanter'),
        ),
        Row(
          children: [
            for (var s = 1; s <= 5; s++)
              IconButton(
                key: Key('star-$s'),
                icon: Icon(
                  (b.myRating ?? 0) >= s ? Icons.star : Icons.star_border,
                  color: const Color(0xFFE0A100),
                  size: 32,
                ),
                onPressed: () => _rate(s),
              ),
          ],
        ),
      ],
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            key: const Key('report'),
            icon: const Icon(Icons.flag_outlined),
            label: Text(app.t('lab.report')),
            onPressed: _report,
          ),
          if (b.status == BookingStatus.booked)
            OutlinedButton(
              key: const Key('cancel-booking'),
              onPressed: () => _step('cancel'),
              child: Text(app.t('lab.cancelBooking')),
            ),
        ],
      ),
    ];
  }
}
