import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../planter/map_pick_screen.dart';
import '../../l10n/strings.dart';
import '../../labour/labour.dart';
import '../../state/app_state.dart';
import 'booking_screen.dart';
import 'labour_widgets.dart';
import '../common/app_theme.dart';

/// Group leader: group profile, matching jobs, offers and bookings.
class LeaderScreen extends StatefulWidget {
  const LeaderScreen({super.key});

  @override
  State<LeaderScreen> createState() => _LeaderScreenState();
}

class _LeaderScreenState extends State<LeaderScreen> {
  bool _loaded = false;
  LabourGroup? _group;
  List<WorkType> _types = const [];
  List<JobMatch> _matches = const [];
  List<LabourOffer> _offers = const [];
  Map<String, LabourJob> _jobs = const {};
  List<LabourBooking> _bookings = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final types = await app.labour.workTypes();
    final g = await app.labour.myGroup(me.id);
    var matches = <JobMatch>[];
    var offers = <LabourOffer>[];
    var bookings = <LabourBooking>[];
    final jobs = <String, LabourJob>{};
    if (g != null) {
      final open = await app.labour.openJobs();
      for (final j in open) {
        jobs[j.id] = j;
      }
      offers = await app.labour.offersForGroup(g.id);
      for (final o in offers) {
        if (!jobs.containsKey(o.jobId)) {
          final j = await app.labour.job(o.jobId);
          if (j != null) jobs[j.id] = j;
        }
      }
      final offered = {for (final o in offers) o.jobId};
      matches = [
        for (final m in matchJobs(g, open))
          if (!offered.contains(m.job.id) && m.job.planterId != me.id) m,
      ];
      bookings = await app.labour.bookingsForGroup(g.id);
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _types = types;
      _group = g;
      _matches = matches;
      _offers = offers;
      _jobs = jobs;
      _bookings = bookings;
    });
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GroupFormScreen(group: _group, types: _types),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _apply(LabourJob j) async {
    final app = AppScope.of(context);
    final g = _group!;
    final r = await askOffer(
      context,
      title: app.t('lab.apply'),
      wage: j.wage < g.expectedWage ? g.expectedWage : j.wage,
      workers: g.size < j.workersNeeded ? g.size : j.workersNeeded,
    );
    if (r == null || !mounted) return;
    try {
      await app.labour.makeOffer(app.profile!, j.id, g.id, r.$1, r.$2);
      if (mounted) showLabourDone(context, 'lab.offerSent');
    } catch (e) {
      if (mounted) showLabourError(context, e);
    }
    if (mounted) await _load();
  }

  Future<void> _act(LabourOffer o, String action) async {
    final app = AppScope.of(context);
    int? wage;
    if (action == 'counter') {
      final r = await askOffer(
        context,
        title: app.t('lab.counter'),
        wage: _group!.expectedWage,
        workers: o.workers,
        askWorkers: false,
      );
      if (r == null) return;
      wage = r.$1;
    }
    if (!mounted) return;
    try {
      final booking = await app.labour.respond(
        app.profile!,
        o.id,
        action,
        wage: wage,
      );
      if (booking != null && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => BookingScreen(bookingId: booking)),
        );
      }
    } catch (e) {
      if (mounted) showLabourError(context, e);
    }
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final g = _group;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: labourPurple,
        foregroundColor: Colors.white,
        title: Text(app.t('lab.leaderTitle')),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : g == null
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Icon(
                  Icons.groups_2_outlined,
                  size: 64,
                  color: context.ink(labourPurple),
                ),
                const SizedBox(height: 12),
                Text(
                  app.t('lab.leaderIntro'),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('make-group'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: labourPurple,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _edit,
                  child: Text(app.t('lab.makeGroup')),
                ),
              ],
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  GroupCard(
                    group: g,
                    types: _types,
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('edit-group'),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(app.t('lab.editGroup')),
                          onPressed: _edit,
                        ),
                        OutlinedButton.icon(
                          key: const Key('members'),
                          icon: const Icon(Icons.badge_outlined, size: 18),
                          label: Text(
                            '${app.t('lab.team')} (${g.members.length})',
                          ),
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MembersScreen(groupId: g.id),
                              ),
                            );
                            await _load();
                          },
                        ),
                      ],
                    ),
                  ),
                  if (!g.verified)
                    Card(
                      color: context.tint(Color(0xFFFFF6E0)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(app.t('lab.notVerified')),
                      ),
                    ),
                  if (_bookings.isNotEmpty) ...[
                    SectionTitle(app.t('lab.bookings')),
                    for (final b in _bookings)
                      BookingTile(
                        booking: b,
                        types: _types,
                        planterSide: false,
                        onChanged: _load,
                      ),
                  ],
                  if (_offers.isNotEmpty) ...[
                    SectionTitle(app.t('lab.offers')),
                    for (final o in _offers)
                      if (_jobs[o.jobId] != null)
                        OfferTile(
                          offer: o,
                          title:
                              '${jobName(app, _types, _jobs[o.jobId]!)} · ${_jobs[o.jobId]!.planterName} · ${_jobs[o.jobId]!.place}',
                          planterSide: false,
                          onAction: (a) => _act(o, a),
                        ),
                  ],
                  SectionTitle(app.t('lab.jobsForYou')),
                  if (_matches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(app.t('lab.noMatches')),
                    ),
                  for (final m in _matches)
                    JobCard(
                      job: m.job,
                      types: _types,
                      fit: m.fit,
                      km: m.km,
                      trailing: FilledButton.tonal(
                        key: Key('apply-${m.job.id}'),
                        onPressed: () => _apply(m.job),
                        child: Text(app.t('lab.apply')),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Group profile form (new or edit).
class GroupFormScreen extends StatefulWidget {
  const GroupFormScreen({super.key, this.group, required this.types});
  final LabourGroup? group;
  final List<WorkType> types;

  @override
  State<GroupFormScreen> createState() => _GroupFormScreenState();
}

class _GroupFormScreenState extends State<GroupFormScreen> {
  late final _name = TextEditingController(text: widget.group?.name ?? '');
  late final _size = TextEditingController(
    text: widget.group == null ? '' : '${widget.group!.size}',
  );
  late final _wage = TextEditingController(
    text: widget.group == null ? '' : '${widget.group!.expectedWage}',
  );
  late final _km = TextEditingController(
    text: '${widget.group?.travelKm ?? 30}',
  );
  late String _state = widget.group?.homeState ?? 'odisha';
  late String _place = widget.group?.basePlace ?? idukkiPlaces.first.name;

  /// Exact staying point picked on the map (null: centre of the town).
  late Place? _point = widget.group?.lat != null && widget.group?.lon != null
      ? Place(widget.group!.basePlace, widget.group!.lat!, widget.group!.lon!)
      : null;
  late final Set<String> _skills = {...?widget.group?.skills};
  late bool _food = widget.group?.needsFood ?? false;
  late bool _stay = widget.group?.needsStay ?? false;
  late DateTime? _from = widget.group?.availableFrom;
  late DateTime? _to = widget.group?.availableTo;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _size.dispose();
    _wage.dispose();
    _km.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final size = int.tryParse(_size.text.trim());
    final wage = int.tryParse(_wage.text.trim());
    final km = int.tryParse(_km.text.trim()) ?? 30;
    if (_name.text.trim().length < 2 ||
        size == null ||
        size < 1 ||
        wage == null ||
        wage < 100 ||
        _skills.isEmpty) {
      setState(() => _error = app.t('lab.fillAll'));
      return;
    }
    final place = placeByName(_place);
    setState(() => _saving = true);
    try {
      await app.labour.saveGroup(
        app.profile!,
        GroupDraft(
          name: _name.text.trim(),
          homeState: _state,
          size: size,
          skills: [
            for (final t in widget.types)
              if (_skills.contains(t.code)) t.code,
          ],
          expectedWage: wage,
          needsFood: _food,
          needsStay: _stay,
          basePlace: place.name,
          lat: _point?.lat ?? place.lat,
          lon: _point?.lon ?? place.lon,
          travelKm: km,
          availableFrom: _from,
          availableTo: _to,
          languages: [app.lang.code],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showLabourError(context, e);
    }
  }

  Future<DateTime?> _pick(DateTime? initial) {
    final now = AppScope.of(context).clock();
    final today = DateTime(now.year, now.month, now.day);
    return showDatePicker(
      context: context,
      initialDate: initial ?? today,
      firstDate: today.subtract(const Duration(days: 30)),
      lastDate: today.add(const Duration(days: 365)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: labourPurple,
        foregroundColor: Colors.white,
        title: Text(
          app.t(widget.group == null ? 'lab.makeGroup' : 'lab.editGroup'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('grp-name'),
            controller: _name,
            decoration: InputDecoration(labelText: app.t('lab.groupName')),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: const Key('grp-state'),
            initialValue: _state,
            decoration: InputDecoration(labelText: app.t('lab.homeState')),
            items: [
              for (final s in homeStates)
                DropdownMenuItem(value: s, child: Text(app.t('lab.state.$s'))),
            ],
            onChanged: (v) => setState(() => _state = v ?? _state),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('grp-size'),
            controller: _size,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: app.t('lab.groupSize')),
          ),
          const SizedBox(height: 12),
          Text(
            app.t('lab.skills'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final t in widget.types)
                FilterChip(
                  key: Key('skill-${t.code}'),
                  label: Text(t.name(app.lang)),
                  selected: _skills.contains(t.code),
                  onSelected: (on) => setState(
                    () => on ? _skills.add(t.code) : _skills.remove(t.code),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('grp-wage'),
            controller: _wage,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: app.t('lab.expectedWage'),
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 10),
          PlacePicker(
            value: _place,
            places: [for (final p in placesSorted(app.lang.name)) p.name],
            label: app.t('lab.stayingAt'),
            onChanged: (v) => setState(() {
              _place = v;
              _point = null;
            }),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: const Key('grp-map'),
            icon: const Icon(Icons.map_outlined),
            label: Text(
              _point == null ? app.t('loc.markMap') : app.t('loc.marked'),
            ),
            onPressed: () async {
              final picked = await Navigator.of(context).push<Place>(
                MaterialPageRoute(
                  builder: (_) => MapPickScreen(
                    start: _point ?? placeByName(_place),
                    titleKey: 'loc.markMap',
                  ),
                ),
              );
              if (picked != null) setState(() => _point = picked);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('grp-km'),
            controller: _km,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: app.t('lab.travelKm')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('grp-from'),
                  onPressed: () async {
                    final d = await _pick(_from);
                    if (d != null) setState(() => _from = d);
                  },
                  child: Text(
                    '${app.t('lab.freeFrom')}: ${_from == null ? '—' : labourDate(_from!)}',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('grp-to'),
                  onPressed: () async {
                    final d = await _pick(_to ?? _from);
                    if (d != null) setState(() => _to = d);
                  },
                  child: Text(
                    '${app.t('lab.freeTo')}: ${_to == null ? '—' : labourDate(_to!)}',
                  ),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(app.t('lab.needsStay')),
            value: _stay,
            onChanged: (v) => setState(() => _stay = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(app.t('lab.needsFood')),
            value: _food,
            onChanged: (v) => setState(() => _food = v),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                style: TextStyle(color: context.ink(Color(0xFF9B2C2C))),
              ),
            ),
          FilledButton(
            key: const Key('grp-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: labourPurple,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving ? null : _save,
            child: Text(app.t('lab.save')),
          ),
        ],
      ),
    );
  }
}

/// Team list: adults only, Aadhaar last 4 digits at most.
class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key, required this.groupId});
  final String groupId;

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  LabourGroup? _group;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_group == null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final g = await app.labour.group(widget.groupId);
    if (mounted) setState(() => _group = g);
  }

  Future<void> _add() async {
    final app = AppScope.of(context);
    final name = TextEditingController();
    final aadhaar = TextEditingController();
    final athidhi = TextEditingController();
    var adult = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(app.t('lab.addMember')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('m-name'),
                  controller: name,
                  decoration: InputDecoration(
                    labelText: app.t('lab.memberName'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('m-aadhaar'),
                  controller: aadhaar,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: app.t('lab.aadhaarLast4'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('m-athidhi'),
                  controller: athidhi,
                  decoration: InputDecoration(
                    labelText: app.t('lab.athidhiId'),
                  ),
                ),
                CheckboxListTile(
                  key: const Key('m-adult'),
                  contentPadding: EdgeInsets.zero,
                  value: adult,
                  title: Text(app.t('lab.adult')),
                  onChanged: (v) => set(() => adult = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(app.t('lab.cancel')),
            ),
            FilledButton(
              key: const Key('m-save'),
              onPressed: () {
                final a = aadhaar.text.trim();
                if (!adult ||
                    name.text.trim().length < 2 ||
                    (a.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(a))) {
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: Text(app.t('lab.save')),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await app.labour.addMember(
      widget.groupId,
      GroupMember(
        name: name.text.trim(),
        homeState: _group?.homeState,
        aadhaarLast4: aadhaar.text.trim().isEmpty ? null : aadhaar.text.trim(),
        athidhiId: athidhi.text.trim().isEmpty ? null : athidhi.text.trim(),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final g = _group;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: labourPurple,
        foregroundColor: Colors.white,
        title: Text(app.t('lab.team')),
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add-member'),
        backgroundColor: labourPurple,
        foregroundColor: Colors.white,
        onPressed: g == null ? null : _add,
        child: const Icon(Icons.person_add_alt),
      ),
      body: g == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
              children: [
                Text(app.t('lab.teamHint')),
                const SizedBox(height: 8),
                for (final m in g.members)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(m.name),
                      subtitle: Text(
                        [
                          if (m.aadhaarLast4 != null) 'XXXX-${m.aadhaarLast4}',
                          if (m.athidhiId != null) 'Athidhi ${m.athidhiId}',
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await app.labour.removeMember(g.id, m.id!);
                          await _load();
                        },
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
