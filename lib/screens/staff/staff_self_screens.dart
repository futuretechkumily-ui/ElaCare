import 'package:material_ui/material_ui.dart';

import '../../staff/staff.dart';
import '../../state/app_state.dart';
import '../common/future_load.dart';
import 'pay_screens.dart';
import 'staff_widgets.dart';
import '../common/app_theme.dart';

const _blue = Color(0xFF1F5FAD);

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

/// "Attendance at (store)" cards for anyone a store has added as staff.
/// Shows nothing for everyone else.
class StaffJobsCard extends StatefulWidget {
  const StaffJobsCard({super.key});

  @override
  State<StaffJobsCard> createState() => _StaffJobsCardState();
}

class _StaffJobsCardState extends State<StaffJobsCard> {
  Future<List<StaffJob>>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _load ??= app.staff.myJobs(app.profile!);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<List<StaffJob>>(
      future: _load,
      builder: (context, snap) {
        final jobs = snap.data ?? const <StaffJob>[];
        if (jobs.isEmpty) return const SizedBox.shrink();
        return Column(
          children: [
            for (final j in jobs)
              Card(
                color: context.tint(Color(0xFFE8F0FB)),
                child: ListTile(
                  key: Key('job-${j.staffId}'),
                  leading: Icon(
                    Icons.fingerprint,
                    color: context.ink(_blue),
                    size: 32,
                  ),
                  title: Text(
                    app.t('stf.myTitle').replaceAll('{store}', j.storeName),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(app.t('stf.mySub')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => StaffPunchScreen(job: j)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Mine {
  _Mine(this.punches, this.marks, this.leaves, this.notices);
  final List<Punch> punches;
  final List<DayMark> marks;
  final List<LeaveRequest> leaves;
  final List<StaffNotice> notices;
}

/// Staff: punch in / out with a selfie, my month, leave, notices.
class StaffPunchScreen extends StatefulWidget {
  const StaffPunchScreen({super.key, required this.job});
  final StaffJob job;

  @override
  State<StaffPunchScreen> createState() => _StaffPunchScreenState();
}

class _StaffPunchScreenState extends State<StaffPunchScreen> {
  late DateTime _month;
  Future<_Mine>? _load;
  bool _busy = false;

  Future<_Mine> _fetch() async {
    final app = AppScope.of(context);
    final r = app.staff;
    final j = widget.job;
    final now = app.clock();
    final from = DateTime(_month.year, _month.month);
    var to = DateTime(_month.year, _month.month + 1, 0);
    // Always include today, for the punch button.
    if (to.isBefore(_d(now))) to = _d(now);
    final f = from.isAfter(_d(now)) ? _d(now) : from;
    return _Mine(
      await r.myPunches(j, f, to),
      await r.myMarks(j, f, to),
      await r.myLeaves(j),
      await r.myNotices(j),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_load != null) return;
    final now = AppScope.of(context).clock();
    _month = DateTime(now.year, now.month);
    _load = _fetch();
  }

  void _reload() {
    final next = _fetch();
    setState(() {
      _load = next;
    });
  }

  Future<void> _punch(String kind) async {
    final app = AppScope.of(context);
    final j = widget.job;
    setState(() => _busy = true);
    try {
      final pos = await StaffDevice.locate();
      if (!mounted) return;
      if (pos == null) {
        staffToast(context, app.t('stf.err.no_location'));
        return;
      }
      final photo = await StaffDevice.selfie();
      if (!mounted) return;
      if (photo == null || photo.isEmpty) {
        staffToast(context, app.t('stf.err.selfie_needed'));
        return;
      }
      final r = await app.staff.punch(
        app.profile!,
        j,
        kind,
        lat: pos.lat,
        lon: pos.lon,
        accuracy: pos.accuracy,
        selfie: photo,
      );
      if (!mounted) return;
      staffToast(
        context,
        r.late
            ? app.t('stf.doneLate')
            : app.t(kind == 'in' ? 'stf.doneIn' : 'stf.doneOut'),
      );
      _reload();
    } catch (e) {
      if (mounted) {
        staffToast(
          context,
          staffErrorText(app, mapStaffError(e), radius: j.radiusM),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LeaveSheet(job: widget.job),
    );
    if (sent == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final j = widget.job;
    final now = app.clock();
    final today = _d(now);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        title: Text(j.storeName),
      ),
      body: FutureLoad<_Mine>(
        future: _load!,
        onRetry: _reload,
        builder: (context, m) {
          final todays = [
            for (final p in m.punches)
              if (p.day == today) p,
          ]..sort((a, b) => a.at.compareTo(b.at));
          final inNow = todays.isNotEmpty && todays.last.isIn;
          final info = dayInfo(
            shift: j,
            day: today,
            punches: todays,
            now: now,
            mark: m.marks.where((x) => x.day == today).firstOrNull,
          );
          final monthPunches = [
            for (final p in m.punches)
              if (p.at.year == _month.year && p.at.month == _month.month) p,
          ];
          final sum = monthSummary(
            shift: j,
            month: _month,
            punches: monthPunches,
            marks: m.marks,
            leaves: m.leaves,
            now: now,
          );
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        j.staffName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        [
                          if (j.branchName != null) j.branchName!,
                          '${app.t('stf.shift')} ${hhmm(j.shiftStart)}–${hhmm(j.shiftEnd)}',
                        ].join(' · '),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusLabel(app, info) +
                            (info.late ? ' · ${app.t('stf.late')}' : ''),
                        key: const Key('my-status'),
                        style: TextStyle(
                          color: statusColors[info.status],
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (j.branchId == null)
                        Text(
                          app.t('stf.err.no_branch'),
                          style: TextStyle(
                            color: context.ink(Color(0xFFC62828)),
                          ),
                        )
                      else
                        FilledButton.icon(
                          key: const Key('punch-btn'),
                          style: FilledButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(64),
                            backgroundColor: inNow
                                ? const Color(0xFFC62828)
                                : const Color(0xFF2E7D32),
                            textStyle: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          onPressed: _busy
                              ? null
                              : () => _punch(inNow ? 'out' : 'in'),
                          icon: _busy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(inNow ? Icons.logout : Icons.camera_front),
                          label: Text(
                            app.t(inNow ? 'stf.punchOut' : 'stf.punchIn'),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        app
                            .t('stf.punchHelp')
                            .replaceAll('{r}', '${j.radiusM}'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              for (final p in todays) PunchTile(p: p),
              if (m.notices.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  app.t('stf.notices'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                for (final n in m.notices.take(3))
                  Card(
                    color: context.tint(Color(0xFFFFF8E1)),
                    child: ListTile(
                      key: Key('my-notice-${n.id}'),
                      leading: const Icon(Icons.campaign_outlined),
                      title: Text(n.body),
                      subtitle: Text('${n.createdAt.day}/${n.createdAt.month}'),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              MonthBar(
                month: _month,
                onChange: (v) {
                  _month = v;
                  _reload();
                },
              ),
              SummaryLine(s: sum),
              const SizedBox(height: 6),
              StaffMonthGrid(
                month: _month,
                info: (d) => dayInfo(
                  shift: j,
                  day: d,
                  punches: m.punches,
                  now: now,
                  mark: m.marks.where((x) => x.day == d).firstOrNull,
                  onLeave: m.leaves.any(
                    (l) => l.status == 'approved' && l.covers(d),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const StatusLegend(),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('my-slips'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => MySlipsScreen(job: j)),
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(app.t('pay.mySlips')),
              ),
              OutlinedButton.icon(
                key: const Key('leave-ask'),
                onPressed: _leave,
                icon: const Icon(Icons.event_busy_outlined),
                label: Text(app.t('stf.askLeave')),
              ),
              for (final l in m.leaves.take(5))
                ListTile(
                  key: Key('my-leave-${l.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_note_outlined),
                  title: Text(
                    '${l.from.day}/${l.from.month} – ${l.to.day}/${l.to.month}'
                    ' · ${app.t('stf.lk.${l.kind}')}',
                  ),
                  trailing: Text(
                    app.t('stf.ls.${l.status}'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: switch (l.status) {
                        'approved' => context.ink(Color(0xFF2E7D32)),
                        'rejected' => context.ink(Color(0xFFC62828)),
                        _ => context.ink(Color(0xFFEF6C00)),
                      },
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  app.t('stf.myPrivacy'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LeaveSheet extends StatefulWidget {
  const _LeaveSheet({required this.job});
  final StaffJob job;

  @override
  State<_LeaveSheet> createState() => _LeaveSheetState();
}

class _LeaveSheetState extends State<_LeaveSheet> {
  DateTime? _from;
  DateTime? _to;
  String _kind = 'casual';
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pick(bool from) async {
    final app = AppScope.of(context);
    final now = _d(app.clock());
    final d = await showDatePicker(
      context: context,
      initialDate: (from ? _from : _to) ?? _from ?? now,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now.add(const Duration(days: 180)),
    );
    if (d == null || !mounted) return;
    setState(() {
      if (from) {
        _from = d;
        if (_to == null || _to!.isBefore(d)) _to = d;
      } else {
        _to = d;
      }
    });
  }

  Future<void> _send() async {
    final app = AppScope.of(context);
    if (_from == null || _to == null) {
      staffToast(context, app.t('stf.leaveNeed'));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.staff.requestLeave(
        widget.job,
        _from!,
        _to!,
        _kind,
        _reason.text,
      );
      if (!mounted) return;
      staffToast(context, app.t('stf.leaveSent'));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    String show(DateTime? d) =>
        d == null ? '–' : '${d.day}/${d.month}/${d.year}';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              app.t('stf.askLeave'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('leave-from'),
                    onPressed: () => _pick(true),
                    child: Text('${app.t('stf.from')} ${show(_from)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    key: const Key('leave-to'),
                    onPressed: () => _pick(false),
                    child: Text('${app.t('stf.to')} ${show(_to)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final k in leaveKinds)
                  ChoiceChip(
                    key: Key('leave-kind-$k'),
                    label: Text(app.t('stf.lk.$k')),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('leave-reason'),
              controller: _reason,
              maxLength: 300,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: app.t('stf.reason'),
                border: const OutlineInputBorder(),
              ),
            ),
            FilledButton(
              key: const Key('leave-send'),
              onPressed: _busy ? null : _send,
              child: Text(app.t('stf.leaveSend')),
            ),
          ],
        ),
      ),
    );
  }
}
