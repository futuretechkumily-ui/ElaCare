import 'package:material_ui/material_ui.dart';

import '../../admin/admin.dart' show phone10;
import '../../advisory/places.dart';
import '../../staff/staff.dart';
import '../../state/app_state.dart';
import '../common/future_load.dart';
import '../dryer/dryer_widgets.dart' show ShareRow;
import '../planter/map_pick_screen.dart';
import 'pay_screens.dart';
import 'staff_widgets.dart';
import '../common/app_theme.dart';

const _blue = Color(0xFF1F5FAD);

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

/// Everything the owner's attendance home needs for one day.
class _Board {
  _Board(this.branches, this.staff, this.punches, this.marks, this.leaves);
  final List<Branch> branches;
  final List<StaffMember> staff;
  final List<Punch> punches;
  final List<DayMark> marks;
  final List<LeaveRequest> leaves;
}

/// Store owner: today's attendance and the jobs around it.
class StaffAttendanceScreen extends StatefulWidget {
  const StaffAttendanceScreen({super.key});

  @override
  State<StaffAttendanceScreen> createState() => _StaffAttendanceScreenState();
}

class _StaffAttendanceScreenState extends State<StaffAttendanceScreen> {
  Future<_Board>? _load;

  Future<_Board> _fetch() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final today = _d(app.clock());
    final r = app.staff;
    final results = await Future.wait([
      r.branches(me),
      r.staff(me),
      r.punches(me, today, today),
      r.marks(me, today, today),
      r.leaves(me),
    ]);
    return _Board(
      results[0] as List<Branch>,
      results[1] as List<StaffMember>,
      results[2] as List<Punch>,
      results[3] as List<DayMark>,
      results[4] as List<LeaveRequest>,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= _fetch();
  }

  void _reload() {
    final next = _fetch();
    setState(() {
      _load = next;
    });
  }

  Future<void> _go(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.clock();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        title: Text(app.t('stf.title')),
      ),
      body: FutureLoad<_Board>(
        future: _load!,
        onRetry: _reload,
        builder: (context, b) {
          final pending = b.leaves.where((l) => l.status == 'pending').length;
          final active = b.staff.where((s) => s.active).toList();
          Widget tile(
            String key,
            IconData icon,
            String title,
            String sub,
            Widget screen, {
            int badge = 0,
          }) => Card(
            child: ListTile(
              key: Key('stf-$key'),
              leading: Icon(icon, color: context.ink(_blue)),
              title: Text(title),
              subtitle: Text(sub),
              trailing: badge > 0
                  ? Badge(
                      label: Text('$badge'),
                      child: const Icon(Icons.chevron_right),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () => _go(screen),
            ),
          );
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (b.branches.isEmpty)
                Card(
                  color: context.tint(Color(0xFFFFF4E0)),
                  child: ListTile(
                    key: const Key('stf-first-branch'),
                    leading: const Icon(Icons.add_location_alt_outlined),
                    title: Text(app.t('stf.firstBranch')),
                    subtitle: Text(app.t('stf.firstBranchSub')),
                    onTap: () => _go(const BranchEditorScreen()),
                  ),
                ),
              Text(
                app.t('stf.today'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (active.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(app.t('stf.noStaff'), key: const Key('stf-none')),
                ),
              for (final s in active)
                _todayRow(
                  app,
                  s,
                  dayInfo(
                    shift: s,
                    day: now,
                    punches: [
                      for (final p in b.punches)
                        if (p.staffId == s.id) p,
                    ],
                    now: now,
                    mark: b.marks.where((m) => m.staffId == s.id).firstOrNull,
                    onLeave: b.leaves.any(
                      (l) =>
                          l.staffId == s.id &&
                          l.status == 'approved' &&
                          l.covers(now),
                    ),
                  ),
                  b,
                ),
              const SizedBox(height: 12),
              tile(
                'staff',
                Icons.badge_outlined,
                app.t('stf.staff'),
                app.t('stf.staffSub'),
                const StaffListScreen(),
              ),
              tile(
                'branches',
                Icons.store_mall_directory_outlined,
                app.t('stf.branches'),
                app.t('stf.branchesSub'),
                const BranchesScreen(),
              ),
              tile(
                'leaves',
                Icons.event_busy_outlined,
                app.t('stf.leaves'),
                app.t('stf.leavesSub'),
                const LeavesAdminScreen(),
                badge: pending,
              ),
              tile(
                'notices',
                Icons.campaign_outlined,
                app.t('stf.notices'),
                app.t('stf.noticesSub'),
                const StaffNoticesScreen(),
              ),
              tile(
                'report',
                Icons.summarize_outlined,
                app.t('stf.report'),
                app.t('stf.reportSub'),
                const StaffReportScreen(),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  app.t('stf.privacy'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _todayRow(AppState app, StaffMember s, DayInfo i, _Board b) {
    final color = statusColors[i.status] ?? const Color(0xFF757575);
    final times = [
      if (i.firstIn != null) '${app.t('stf.in')} ${clockText(i.firstIn!)}',
      if (i.lastOut != null) '${app.t('stf.out')} ${clockText(i.lastOut!)}',
    ].join(' · ');
    return Card(
      child: ListTile(
        key: Key('stf-row-${s.id}'),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Text(
            s.name.isEmpty ? '?' : s.name.characters.first.toUpperCase(),
            style: TextStyle(
              color: context.ink(color),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        title: Text(s.name),
        subtitle: Text(
          [
            statusLabel(app, i),
            if (times.isNotEmpty) times,
            if (i.late) app.t('stf.late'),
          ].join(' · '),
        ),
        trailing: const Icon(Icons.calendar_month_outlined),
        onTap: () => _go(StaffMonthScreen(member: s)),
      ),
    );
  }
}

// ------------------------------------------------------------- branches

class BranchesScreen extends StatefulWidget {
  const BranchesScreen({super.key});

  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> {
  Future<List<Branch>>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _load ??= app.staff.branches(app.profile!);
  }

  void _reload() {
    final app = AppScope.of(context);
    final next = app.staff.branches(app.profile!);
    setState(() {
      _load = next;
    });
  }

  Future<void> _edit([Branch? b]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BranchEditorScreen(branch: b)),
    );
    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('stf.branches'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('branch-add'),
        onPressed: _edit,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(app.t('stf.addBranch')),
      ),
      body: FutureLoad<List<Branch>>(
        future: _load!,
        onRetry: _reload,
        builder: (context, list) => ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          children: [
            Text(app.t('stf.branchHelp')),
            const SizedBox(height: 8),
            for (final b in list)
              Card(
                child: ListTile(
                  key: Key('branch-${b.id}'),
                  leading: const Icon(Icons.store_mall_directory_outlined),
                  title: Text(b.name),
                  subtitle: Text(
                    '${b.lat.toStringAsFixed(5)}, ${b.lon.toStringAsFixed(5)}'
                    ' · ${b.radiusM} m',
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _edit(b),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BranchEditorScreen extends StatefulWidget {
  const BranchEditorScreen({super.key, this.branch});
  final Branch? branch;

  @override
  State<BranchEditorScreen> createState() => _BranchEditorScreenState();
}

class _BranchEditorScreenState extends State<BranchEditorScreen> {
  late final _name = TextEditingController(text: widget.branch?.name ?? '');
  double? _lat;
  double? _lon;
  late int _radius = widget.branch?.radiusM ?? 100;
  bool _busy = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _lat = widget.branch?.lat;
    _lon = widget.branch?.lon;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _gps() async {
    final app = AppScope.of(context);
    setState(() => _locating = true);
    final p = await StaffDevice.locate();
    if (!mounted) return;
    setState(() => _locating = false);
    if (p == null) {
      staffToast(context, app.t('loc.gpsFailed'));
      return;
    }
    setState(() {
      _lat = p.lat;
      _lon = p.lon;
    });
  }

  Future<void> _map() async {
    final start = _lat == null ? idukkiPlaces.first : Place('', _lat!, _lon!);
    final picked = await Navigator.of(context).push<Place>(
      MaterialPageRoute(
        builder: (_) => MapPickScreen(start: start, titleKey: 'stf.pickMap'),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _lat = picked.lat;
        _lon = picked.lon;
      });
    }
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    if (_name.text.trim().isEmpty || _lat == null) {
      staffToast(context, app.t('stf.branchNeed'));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.staff.saveBranch(
        app.profile!,
        Branch(
          id: widget.branch?.id ?? '',
          name: _name.text.trim(),
          lat: _lat!,
          lon: _lon!,
          radiusM: _radius,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final app = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(app.t('stf.deleteBranch')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.t('cancel.short')),
          ),
          FilledButton(
            key: const Key('branch-delete-yes'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('todo.delete')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await app.staff.deleteBranch(widget.branch!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          app.t(widget.branch == null ? 'stf.addBranch' : 'stf.editBranch'),
        ),
        actions: [
          if (widget.branch != null)
            IconButton(
              key: const Key('branch-delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('branch-name'),
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: app.t('stf.branchName'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(app.t('stf.branchWhere')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('branch-gps'),
                onPressed: _locating ? null : _gps,
                icon: _locating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: Text(app.t('stf.useGps')),
              ),
              OutlinedButton.icon(
                key: const Key('branch-map'),
                onPressed: _map,
                icon: const Icon(Icons.map_outlined),
                label: Text(app.t('stf.pickMap')),
              ),
            ],
          ),
          if (_lat != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '📍 ${_lat!.toStringAsFixed(5)}, ${_lon!.toStringAsFixed(5)}',
                key: const Key('branch-point'),
              ),
            ),
          const SizedBox(height: 16),
          Text(app.t('stf.radius')),
          Wrap(
            spacing: 6,
            children: [
              for (final r in const [50, 100, 200, 500])
                ChoiceChip(
                  key: Key('branch-r-$r'),
                  label: Text('$r m'),
                  selected: _radius == r,
                  onSelected: (_) => setState(() => _radius = r),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('branch-save'),
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(app.t('todo.save')),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- staff

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  Future<(List<StaffMember>, List<Branch>)>? _load;

  Future<(List<StaffMember>, List<Branch>)> _fetch() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    return (await app.staff.staff(me), await app.staff.branches(me));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= _fetch();
  }

  void _reload() {
    final next = _fetch();
    setState(() {
      _load = next;
    });
  }

  Future<void> _edit(List<Branch> branches, [StaffMember? s]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StaffEditorScreen(member: s, branches: branches),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('stf.staff'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('staff-add'),
        onPressed: () async {
          final (_, branches) = await _load!;
          if (mounted) await _edit(branches);
        },
        icon: const Icon(Icons.person_add_alt),
        label: Text(app.t('stf.addStaff')),
      ),
      body: FutureLoad<(List<StaffMember>, List<Branch>)>(
        future: _load!,
        onRetry: _reload,
        builder: (context, data) {
          final (staff, branches) = data;
          final names = {for (final b in branches) b.id: b.name};
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            children: [
              Text(app.t('stf.staffHelp')),
              const SizedBox(height: 8),
              for (final s in staff)
                Card(
                  child: ListTile(
                    key: Key('staff-${s.id}'),
                    leading: Icon(
                      Icons.badge_outlined,
                      color: s.active ? context.ink(_blue) : Colors.grey,
                    ),
                    title: Text(s.name),
                    subtitle: Text(
                      [
                        s.phone,
                        names[s.branchId] ?? app.t('stf.noBranch'),
                        '${hhmm(s.shiftStart)}–${hhmm(s.shiftEnd)}',
                        if (!s.active) app.t('stf.inactive'),
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _edit(branches, s),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class StaffEditorScreen extends StatefulWidget {
  const StaffEditorScreen({super.key, this.member, required this.branches});
  final StaffMember? member;
  final List<Branch> branches;

  @override
  State<StaffEditorScreen> createState() => _StaffEditorScreenState();
}

class _StaffEditorScreenState extends State<StaffEditorScreen> {
  late final _name = TextEditingController(text: widget.member?.name ?? '');
  late final _phone = TextEditingController(text: widget.member?.phone ?? '');
  late String? _branch =
      widget.member?.branchId ??
      (widget.branches.isEmpty ? null : widget.branches.first.id);
  late int _start = widget.member?.shiftStart ?? 9 * 60;
  late int _end = widget.member?.shiftEnd ?? 18 * 60;
  late int _lateAfter = widget.member?.lateAfterMin ?? 10;
  late double _half = widget.member?.halfDayHours ?? 4;
  late int? _off = widget.member?.weeklyOff;
  late bool _active = widget.member?.active ?? true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _time(bool start) async {
    final now = start ? _start : _end;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: now ~/ 60, minute: now % 60),
    );
    if (t == null || !mounted) return;
    setState(() {
      if (start) {
        _start = t.hour * 60 + t.minute;
      } else {
        _end = t.hour * 60 + t.minute;
      }
    });
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final phone = phone10(_phone.text);
    if (_name.text.trim().isEmpty) {
      staffToast(context, app.t('stf.needName'));
      return;
    }
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone)) {
      staffToast(context, app.t('stf.err.bad_phone'));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.staff.saveStaff(
        app.profile!,
        StaffMember(
          id: widget.member?.id ?? '',
          name: _name.text.trim(),
          phone: phone,
          branchId: _branch,
          shiftStart: _start,
          shiftEnd: _end,
          lateAfterMin: _lateAfter,
          halfDayHours: _half,
          weeklyOff: _off,
          active: _active,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          app.t(widget.member == null ? 'stf.addStaff' : 'stf.editStaff'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('staff-name'),
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: app.t('stf.name'),
              border: const OutlineInputBorder(),
            ),
          ),
          TextField(
            key: const Key('staff-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 14,
            decoration: InputDecoration(
              labelText: app.t('stf.phone'),
              helperText: app.t('stf.phoneHelp'),
              border: const OutlineInputBorder(),
            ),
          ),
          gap,
          DropdownButtonFormField<String?>(
            key: const Key('staff-branch'),
            isExpanded: true,
            initialValue: _branch,
            decoration: InputDecoration(
              labelText: app.t('stf.branch'),
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(value: null, child: Text(app.t('stf.noBranch'))),
              for (final b in widget.branches)
                DropdownMenuItem(value: b.id, child: Text(b.name)),
            ],
            onChanged: (v) => setState(() => _branch = v),
          ),
          gap,
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('staff-start'),
                  onPressed: () => _time(true),
                  icon: const Icon(Icons.login),
                  label: Text('${app.t('stf.shiftStart')} ${hhmm(_start)}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('staff-end'),
                  onPressed: () => _time(false),
                  icon: const Icon(Icons.logout),
                  label: Text('${app.t('stf.shiftEnd')} ${hhmm(_end)}'),
                ),
              ),
            ],
          ),
          gap,
          Text(app.t('stf.lateAfter')),
          Wrap(
            spacing: 6,
            children: [
              for (final m in const [0, 10, 15, 30])
                ChoiceChip(
                  key: Key('staff-late-$m'),
                  label: Text('$m min'),
                  selected: _lateAfter == m,
                  onSelected: (_) => setState(() => _lateAfter = m),
                ),
            ],
          ),
          gap,
          Text(app.t('stf.halfDay')),
          Wrap(
            spacing: 6,
            children: [
              for (final h in const [3.0, 4.0, 5.0, 6.0])
                ChoiceChip(
                  key: Key('staff-half-${h.round()}'),
                  label: Text('${h.round()} h'),
                  selected: _half == h,
                  onSelected: (_) => setState(() => _half = h),
                ),
            ],
          ),
          gap,
          DropdownButtonFormField<int?>(
            key: const Key('staff-off'),
            isExpanded: true,
            initialValue: _off,
            decoration: InputDecoration(
              labelText: app.t('stf.weeklyOff'),
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(value: null, child: Text(app.t('stf.noOff'))),
              for (var w = 1; w <= 7; w++)
                DropdownMenuItem(value: w, child: Text(app.t('stf.wdFull.$w'))),
            ],
            onChanged: (v) => setState(() => _off = v),
          ),
          if (widget.member != null)
            SwitchListTile(
              key: const Key('staff-active'),
              contentPadding: EdgeInsets.zero,
              title: Text(app.t('stf.active')),
              subtitle: Text(app.t('stf.activeSub')),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('staff-save'),
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(app.t('todo.save')),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------- one person's month

class StaffMonthScreen extends StatefulWidget {
  const StaffMonthScreen({super.key, required this.member});
  final StaffMember member;

  @override
  State<StaffMonthScreen> createState() => _StaffMonthScreenState();
}

class _Month {
  _Month(this.punches, this.marks, this.leaves);
  final List<Punch> punches;
  final List<DayMark> marks;
  final List<LeaveRequest> leaves;
}

class _StaffMonthScreenState extends State<StaffMonthScreen> {
  late DateTime _month;
  Future<_Month>? _load;

  Future<_Month> _fetch() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final from = DateTime(_month.year, _month.month);
    final to = DateTime(_month.year, _month.month + 1, 0);
    final id = widget.member.id;
    final punches = await app.staff.punches(me, from, to);
    final marks = await app.staff.marks(me, from, to);
    final leaves = await app.staff.leaves(me);
    return _Month(
      [
        for (final p in punches)
          if (p.staffId == id) p,
      ],
      [
        for (final m in marks)
          if (m.staffId == id) m,
      ],
      [
        for (final l in leaves)
          if (l.staffId == id) l,
      ],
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

  DayInfo _info(_Month m, DateTime d, DateTime now) => dayInfo(
    shift: widget.member,
    day: d,
    punches: m.punches,
    now: now,
    mark: m.marks.where((x) => x.day == d).firstOrNull,
    onLeave: m.leaves.any((l) => l.status == 'approved' && l.covers(d)),
  );

  Future<void> _day(_Month m, DateTime d) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DaySheet(
        member: widget.member,
        day: d,
        punches: [
          for (final p in m.punches)
            if (p.day == d) p,
        ]..sort((a, b) => a.at.compareTo(b.at)),
        mark: m.marks.where((x) => x.day == d).firstOrNull,
      ),
    );
    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.clock();
    return Scaffold(
      appBar: AppBar(title: Text(widget.member.name)),
      body: FutureLoad<_Month>(
        future: _load!,
        onRetry: _reload,
        builder: (context, m) {
          final sum = monthSummary(
            shift: widget.member,
            month: _month,
            punches: m.punches,
            marks: m.marks,
            leaves: m.leaves,
            now: now,
          );
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              MonthBar(
                month: _month,
                onChange: (v) {
                  _month = v;
                  _reload();
                },
              ),
              SummaryLine(s: sum),
              const SizedBox(height: 8),
              StaffMonthGrid(
                month: _month,
                info: (d) => _info(m, d, now),
                onTap: (d) => _day(m, d),
              ),
              const SizedBox(height: 8),
              const StatusLegend(),
              const SizedBox(height: 8),
              Text(
                app.t('stf.tapDay'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              PayCard(member: widget.member, month: _month, summary: sum),
            ],
          );
        },
      ),
    );
  }
}

/// One day: punches with selfies, the owner's mark, add a missed punch.
class _DaySheet extends StatefulWidget {
  const _DaySheet({
    required this.member,
    required this.day,
    required this.punches,
    this.mark,
  });
  final StaffMember member;
  final DateTime day;
  final List<Punch> punches;
  final DayMark? mark;

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late String? _status = widget.mark?.status;
  late final _note = TextEditingController(text: widget.mark?.note ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _saveMark() async {
    final app = AppScope.of(context);
    setState(() => _busy = true);
    try {
      await app.staff.setMark(
        app.profile!,
        widget.member.id,
        widget.day,
        _status,
        note: _note.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addPunch(String kind) async {
    final app = AppScope.of(context);
    final def = kind == 'in'
        ? widget.member.shiftStart
        : widget.member.shiftEnd;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: def ~/ 60, minute: def % 60),
    );
    if (t == null || !mounted) return;
    final at = DateTime(
      widget.day.year,
      widget.day.month,
      widget.day.day,
      t.hour,
      t.minute,
    );
    try {
      await app.staff.addPunch(app.profile!, widget.member.id, kind, at);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = widget.day;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${d.day} ${app.t('month.${d.month}')} ${d.year}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (widget.punches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(app.t('stf.noPunch')),
              ),
            for (final p in widget.punches) PunchTile(p: p),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  key: const Key('day-add-in'),
                  onPressed: () => _addPunch('in'),
                  icon: const Icon(Icons.login),
                  label: Text(app.t('stf.addIn')),
                ),
                TextButton.icon(
                  key: const Key('day-add-out'),
                  onPressed: () => _addPunch('out'),
                  icon: const Icon(Icons.logout),
                  label: Text(app.t('stf.addOut')),
                ),
              ],
            ),
            const Divider(),
            Text(app.t('stf.markHelp')),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  key: const Key('mark-auto'),
                  label: Text(app.t('stf.markAuto')),
                  selected: _status == null,
                  onSelected: (_) => setState(() => _status = null),
                ),
                for (final s in markStatuses)
                  ChoiceChip(
                    key: Key('mark-$s'),
                    label: Text(app.t('stf.st.$s')),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('mark-note'),
              controller: _note,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: app.t('stf.note'),
                border: const OutlineInputBorder(),
              ),
            ),
            FilledButton(
              key: const Key('mark-save'),
              onPressed: _busy ? null : _saveMark,
              child: Text(app.t('todo.save')),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- leave

class LeavesAdminScreen extends StatefulWidget {
  const LeavesAdminScreen({super.key});

  @override
  State<LeavesAdminScreen> createState() => _LeavesAdminScreenState();
}

class _LeavesAdminScreenState extends State<LeavesAdminScreen> {
  Future<List<LeaveRequest>>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _load ??= app.staff.leaves(app.profile!);
  }

  void _reload() {
    final app = AppScope.of(context);
    final next = app.staff.leaves(app.profile!);
    setState(() {
      _load = next;
    });
  }

  Future<void> _decide(LeaveRequest l, bool ok) async {
    final app = AppScope.of(context);
    try {
      await app.staff.decideLeave(l, ok);
      if (mounted) _reload();
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    String day(DateTime d) => '${d.day}/${d.month}';
    return Scaffold(
      appBar: AppBar(title: Text(app.t('stf.leaves'))),
      body: FutureLoad<List<LeaveRequest>>(
        future: _load!,
        onRetry: _reload,
        builder: (context, list) {
          if (list.isEmpty) {
            return Center(child: Text(app.t('stf.noLeaves')));
          }
          final sorted = [...list]
            ..sort((a, b) {
              final pa = a.status == 'pending' ? 0 : 1;
              final pb = b.status == 'pending' ? 0 : 1;
              return pa != pb ? pa - pb : b.from.compareTo(a.from);
            });
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final l in sorted)
                Card(
                  key: Key('leave-${l.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.staffName ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${day(l.from)} – ${day(l.to)} (${l.days}) · '
                          '${app.t('stf.lk.${l.kind}')}',
                        ),
                        if ((l.reason ?? '').isNotEmpty) Text(l.reason!),
                        const SizedBox(height: 6),
                        if (l.status == 'pending')
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton(
                                key: Key('leave-ok-${l.id}'),
                                onPressed: () => _decide(l, true),
                                child: Text(app.t('stf.approve')),
                              ),
                              OutlinedButton(
                                key: Key('leave-no-${l.id}'),
                                onPressed: () => _decide(l, false),
                                child: Text(app.t('stf.reject')),
                              ),
                            ],
                          )
                        else
                          Text(
                            app.t('stf.ls.${l.status}'),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: l.status == 'approved'
                                  ? context.ink(Color(0xFF2E7D32))
                                  : context.ink(Color(0xFFC62828)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// -------------------------------------------------------------- notices

class StaffNoticesScreen extends StatefulWidget {
  const StaffNoticesScreen({super.key});

  @override
  State<StaffNoticesScreen> createState() => _StaffNoticesScreenState();
}

class _StaffNoticesScreenState extends State<StaffNoticesScreen> {
  final _text = TextEditingController();
  String? _branch;
  Future<(List<StaffNotice>, List<Branch>)>? _load;
  bool _busy = false;

  Future<(List<StaffNotice>, List<Branch>)> _fetch() async {
    final app = AppScope.of(context);
    return (
      await app.staff.notices(app.profile!),
      await app.staff.branches(app.profile!),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= _fetch();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _reload() {
    final next = _fetch();
    setState(() {
      _load = next;
    });
  }

  Future<void> _send() async {
    final app = AppScope.of(context);
    if (_text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await app.staff.addNotice(app.profile!, _text.text, branchId: _branch);
      _text.clear();
      if (mounted) {
        staffToast(context, app.t('stf.noticeSent'));
        _reload();
      }
    } catch (e) {
      if (mounted) staffToast(context, staffErrorText(app, mapStaffError(e)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('stf.notices'))),
      body: FutureLoad<(List<StaffNotice>, List<Branch>)>(
        future: _load!,
        onRetry: _reload,
        builder: (context, data) {
          final (list, branches) = data;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              TextField(
                key: const Key('notice-text'),
                controller: _text,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: app.t('stf.noticeText'),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (branches.length > 1)
                DropdownButtonFormField<String?>(
                  key: const Key('notice-branch'),
                  isExpanded: true,
                  initialValue: _branch,
                  decoration: InputDecoration(
                    labelText: app.t('stf.branch'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(app.t('stf.allBranches')),
                    ),
                    for (final b in branches)
                      DropdownMenuItem(value: b.id, child: Text(b.name)),
                  ],
                  onChanged: (v) => setState(() => _branch = v),
                ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('notice-send'),
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.send),
                label: Text(app.t('stf.noticeSend')),
              ),
              const SizedBox(height: 12),
              for (final n in list)
                Card(
                  child: ListTile(
                    key: Key('notice-${n.id}'),
                    title: Text(n.body),
                    subtitle: Text(
                      '${n.createdAt.day}/${n.createdAt.month} '
                      '${clockText(n.createdAt)}',
                    ),
                    trailing: IconButton(
                      key: Key('notice-del-${n.id}'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await app.staff.deleteNotice(n);
                        if (mounted) _reload();
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// --------------------------------------------------------------- report

/// The month's numbers for every person, as text and CSV.
String staffReportText(
  AppState app,
  DateTime month,
  List<(StaffMember, MonthSummary)> rows,
) {
  final b = StringBuffer()
    ..writeln(
      '*${app.t('stf.report')}: ${app.t('month.${month.month}')} ${month.year}*',
    );
  for (final (s, m) in rows) {
    b.writeln(
      '${s.name}: ${app.t('stf.st.present')} ${m.present}, '
      '${app.t('stf.st.half')} ${m.half}, ${app.t('stf.st.absent')} ${m.absent}, '
      '${app.t('stf.st.leave')} ${m.leave}, ${app.t('stf.late')} ${m.late}, '
      '${hoursText(m.minutes)}',
    );
  }
  return b.toString().trim();
}

String staffReportCsv(AppState app, List<(StaffMember, MonthSummary)> rows) {
  String q(String v) => '"${v.replaceAll('"', '""')}"';
  final b = StringBuffer()
    ..writeln(
      [
        app.t('stf.name'),
        app.t('stf.phone'),
        app.t('stf.st.present'),
        app.t('stf.st.half'),
        app.t('stf.worked'),
        app.t('stf.st.absent'),
        app.t('stf.st.leave'),
        app.t('stf.st.off'),
        app.t('stf.late'),
        app.t('stf.hours'),
      ].map(q).join(','),
    );
  for (final (s, m) in rows) {
    b.writeln(
      [
        q(s.name),
        q(s.phone),
        m.present,
        m.half,
        m.worked,
        m.absent,
        m.leave,
        m.off,
        m.late,
        (m.minutes / 60).toStringAsFixed(1),
      ].join(','),
    );
  }
  return b.toString();
}

class StaffReportScreen extends StatefulWidget {
  const StaffReportScreen({super.key});

  @override
  State<StaffReportScreen> createState() => _StaffReportScreenState();
}

class _StaffReportScreenState extends State<StaffReportScreen> {
  late DateTime _month;
  Future<List<(StaffMember, MonthSummary)>>? _load;

  Future<List<(StaffMember, MonthSummary)>> _fetch() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final from = DateTime(_month.year, _month.month);
    final to = DateTime(_month.year, _month.month + 1, 0);
    final staff = await app.staff.staff(me);
    final punches = await app.staff.punches(me, from, to);
    final marks = await app.staff.marks(me, from, to);
    final leaves = await app.staff.leaves(me);
    final now = app.clock();
    return [
      for (final s in staff)
        if (s.active || punches.any((p) => p.staffId == s.id))
          (
            s,
            monthSummary(
              shift: s,
              month: _month,
              punches: [
                for (final p in punches)
                  if (p.staffId == s.id) p,
              ],
              marks: [
                for (final m in marks)
                  if (m.staffId == s.id) m,
              ],
              leaves: [
                for (final l in leaves)
                  if (l.staffId == s.id) l,
              ],
              now: now,
            ),
          ),
    ];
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

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('stf.report'))),
      body: FutureLoad<List<(StaffMember, MonthSummary)>>(
        future: _load!,
        onRetry: _reload,
        builder: (context, rows) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            MonthBar(
              month: _month,
              onChange: (v) {
                _month = v;
                _reload();
              },
            ),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(app.t('stf.noStaff')),
              ),
            for (final (s, m) in rows)
              Card(
                key: Key('rep-${s.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      SummaryLine(s: m),
                      if (m.missingOut > 0)
                        Text(
                          app
                              .t('stf.missingOut')
                              .replaceAll('{n}', '${m.missingOut}'),
                          style: TextStyle(
                            color: context.ink(Color(0xFFEF6C00)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            if (rows.isNotEmpty)
              ShareRow(
                id: 'staff-report',
                text: staffReportText(app, _month, rows),
                csv: staffReportCsv(app, rows),
                csvName: 'attendance-${_month.year}-${_month.month}',
              ),
          ],
        ),
      ),
    );
  }
}
