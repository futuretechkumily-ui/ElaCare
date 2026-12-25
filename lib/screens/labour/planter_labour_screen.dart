import '../common/voice_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../../advisory/places.dart';
import '../../billing/billing.dart';
import '../../labour/labour.dart';
import '../../state/app_state.dart';
import 'booking_screen.dart';
import 'labour_widgets.dart';
import '../common/app_theme.dart';

/// Planter: post jobs, see matching groups and offers, open bookings.
class PlanterLabourScreen extends StatefulWidget {
  const PlanterLabourScreen({super.key, this.place});

  /// The farm's place, used as the default job place.
  final Place? place;

  @override
  State<PlanterLabourScreen> createState() => _PlanterLabourScreenState();
}

class _PlanterLabourScreenState extends State<PlanterLabourScreen> {
  List<LabourJob>? _jobs;
  List<LabourBooking> _bookings = const [];
  List<WorkType> _types = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_jobs == null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final types = await app.labour.workTypes();
    final jobs = await app.labour.myJobs(me.id);
    final bookings = await app.labour.bookingsForPlanter(me.id);
    if (!mounted) return;
    setState(() {
      _types = types;
      _jobs = jobs;
      _bookings = bookings;
    });
  }

  Future<void> _post() async {
    final posted = await Navigator.of(context).push<LabourJob>(
      MaterialPageRoute(
        builder: (_) => JobFormScreen(types: _types, place: widget.place),
      ),
    );
    if (posted == null || !mounted) return;
    await _load();
    if (!mounted) return;
    await _open(posted);
  }

  Future<void> _open(LabourJob j) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => JobDetailScreen(jobId: j.id)));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final jobs = _jobs;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: labourGreen,
        foregroundColor: Colors.white,
        title: Text(app.t('lab.planterTitle')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('post-job'),
        backgroundColor: labourGreen,
        foregroundColor: Colors.white,
        onPressed: jobs == null ? null : _post,
        icon: const Icon(Icons.add),
        label: Text(app.t('lab.postJob')),
      ),
      body: jobs == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                children: [
                  Card(
                    color: context.tint(Color(0xFFE6F0E8)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(app.t('lab.planterIntro')),
                    ),
                  ),
                  if (_bookings.isNotEmpty) ...[
                    SectionTitle(app.t('lab.bookings')),
                    for (final b in _bookings)
                      BookingTile(
                        booking: b,
                        types: _types,
                        planterSide: true,
                        onChanged: _load,
                      ),
                  ],
                  SectionTitle(app.t('lab.myJobs')),
                  if (jobs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(app.t('lab.noJobs')),
                    ),
                  for (final j in jobs)
                    JobCard(
                      job: j,
                      types: _types,
                      showPlanter: false,
                      onTap: () => _open(j),
                    ),
                ],
              ),
            ),
    );
  }
}

/// New job form.
class JobFormScreen extends StatefulWidget {
  const JobFormScreen({super.key, required this.types, this.place});
  final List<WorkType> types;
  final Place? place;

  @override
  State<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends State<JobFormScreen> {
  late String _type = widget.types.first.code;
  final _workers = TextEditingController(text: '20');
  final _days = TextEditingController(text: '5');
  late final _wage = TextEditingController(
    text: '${widget.types.first.minWage + 60}',
  );
  final _note = TextEditingController();
  final _custom = TextEditingController();
  late String _place = (widget.place ?? idukkiPlaces.first).name;
  DateTime? _start;
  bool _food = false, _stay = false, _transport = false;
  bool _saving = false;

  @override
  void dispose() {
    _workers.dispose();
    _days.dispose();
    _wage.dispose();
    _note.dispose();
    _custom.dispose();
    super.dispose();
  }

  WorkType get _wt => widget.types.firstWhere((t) => t.code == _type);

  Future<void> _save() async {
    final app = AppScope.of(context);
    final workers = int.tryParse(_workers.text.trim());
    final days = int.tryParse(_days.text.trim());
    final wage = int.tryParse(_wage.text.trim());
    final start =
        _start ??
        DateTime(app.clock().year, app.clock().month, app.clock().day + 1);
    if (workers == null || days == null || wage == null) {
      showLabourError(context, const LabourRuleError('lab.err.numbers'));
      return;
    }
    final place = placeByName(_place);
    setState(() => _saving = true);
    try {
      final job = await app.labour.postJob(
        app.profile!,
        JobDraft(
          workType: _type,
          workersNeeded: workers,
          startDate: start,
          days: days,
          wage: wage,
          food: _food,
          stay: _stay,
          transport: _transport,
          place: place.name,
          lat: place.lat,
          lon: place.lon,
          note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          customWork: _type == otherWork ? _custom.text.trim() : null,
        ),
        limit: jobLimit(paid: app.access == Access.paid),
      );
      if (!mounted) return;
      Navigator.of(context).pop(job);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showLabourError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final today = app.clock();
    final start = _start ?? DateTime(today.year, today.month, today.day + 1);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: labourGreen,
        foregroundColor: Colors.white,
        title: Text(app.t('lab.postJob')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: const Key('job-type'),
            initialValue: _type,
            decoration: InputDecoration(labelText: app.t('lab.workType')),
            items: [
              for (final t in widget.types)
                DropdownMenuItem(value: t.code, child: Text(t.name(app.lang))),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          if (_type == otherWork) ...[
            const SizedBox(height: 10),
            TextField(
              key: const Key('job-custom'),
              controller: _custom,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: app.t('lab.customWork'),
                hintText: app.t('lab.customWorkHint'),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            key: const Key('job-workers'),
            controller: _workers,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: app.t('lab.workersNeeded')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('job-start'),
            icon: const Icon(Icons.event),
            label: Text('${app.t('lab.startDate')}: ${labourDate(start)}'),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: start,
                firstDate: DateTime(today.year, today.month, today.day),
                lastDate: today.add(const Duration(days: 180)),
              );
              if (d != null) setState(() => _start = d);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('job-days'),
            controller: _days,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: app.t('lab.howManyDays')),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('job-wage'),
            controller: _wage,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: app.t('lab.wagePerDay'),
              prefixText: '₹ ',
              helperText: app
                  .t('lab.minWageHint')
                  .replaceAll('{n}', '₹${_wt.minWage}'),
            ),
          ),
          const SizedBox(height: 10),
          PlacePicker(
            value: _place,
            places: [for (final p in placesSorted(app.lang.name)) p.name],
            label: app.t('lab.place'),
            onChanged: (v) => setState(() => _place = v),
          ),
          SwitchListTile(
            key: const Key('job-food'),
            contentPadding: EdgeInsets.zero,
            title: Text(app.t('lab.food')),
            value: _food,
            onChanged: (v) => setState(() => _food = v),
          ),
          SwitchListTile(
            key: const Key('job-stay'),
            contentPadding: EdgeInsets.zero,
            title: Text(app.t('lab.stay')),
            value: _stay,
            onChanged: (v) => setState(() => _stay = v),
          ),
          SwitchListTile(
            key: const Key('job-transport'),
            contentPadding: EdgeInsets.zero,
            title: Text(app.t('lab.transport')),
            value: _transport,
            onChanged: (v) => setState(() => _transport = v),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('job-note'),
            controller: _note,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: app.t('lab.note'),
              suffixIcon: MicButton(controller: _note),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            app
                .t('lab.limitHint')
                .replaceAll(
                  '{n}',
                  '${jobLimit(paid: app.access == Access.paid)}',
                ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('job-save'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: labourGreen,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving ? null : _save,
            child: Text(app.t('lab.postJob')),
          ),
        ],
      ),
    );
  }
}

/// One job: offers, matching groups, close.
class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({super.key, required this.jobId});
  final String jobId;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  LabourJob? _job;
  List<WorkType> _types = const [];
  List<LabourOffer> _offers = const [];
  List<GroupMatch> _matches = const [];
  Map<String, LabourGroup> _groups = const {};
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final types = await app.labour.workTypes();
    final job = await app.labour.job(widget.jobId);
    final offers = await app.labour.offersForJob(widget.jobId);
    final groups = await app.labour.groups();
    final byId = {for (final g in groups) g.id: g};
    for (final o in offers) {
      if (!byId.containsKey(o.groupId)) {
        final g = await app.labour.group(o.groupId);
        if (g != null) byId[g.id] = g;
      }
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _types = types;
      _job = job;
      _offers = offers;
      _groups = byId;
      final offered = {for (final o in offers) o.groupId};
      _matches = job == null
          ? const []
          : [
              for (final m in matchGroups(job, groups))
                if (!offered.contains(m.group.id)) m,
            ];
    });
  }

  Future<void> _offer(LabourGroup g) async {
    final app = AppScope.of(context);
    final j = _job!;
    final r = await askOffer(
      context,
      title: '${app.t('lab.sendOffer')}: ${g.name}',
      wage: j.wage,
      workers: g.size < j.workersNeeded ? g.size : j.workersNeeded,
    );
    if (r == null || !mounted) return;
    try {
      await app.labour.makeOffer(app.profile!, j.id, g.id, r.$1, r.$2);
      if (!mounted) return;
      showLabourDone(context, 'lab.offerSent');
    } catch (e) {
      if (mounted) showLabourError(context, e);
    }
    await _load();
  }

  Future<void> _act(LabourOffer o, String action) async {
    final app = AppScope.of(context);
    int? wage;
    if (action == 'counter') {
      final r = await askOffer(
        context,
        title: app.t('lab.counter'),
        wage: o.wage,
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
      if (!mounted) return;
      if (booking != null) {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => BookingScreen(bookingId: booking)),
        );
      }
    } catch (e) {
      if (mounted) showLabourError(context, e);
    }
    if (mounted) await _load();
  }

  Future<void> _close() async {
    final app = AppScope.of(context);
    await app.labour.closeJob(widget.jobId);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final j = _job;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: labourGreen,
        foregroundColor: Colors.white,
        title: Text(j == null ? '' : jobName(app, _types, j)),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : j == null
          ? Center(child: Text(app.t('lab.err.generic')))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  JobCard(job: j, types: _types, showPlanter: false),
                  if (_offers.isNotEmpty) ...[
                    SectionTitle(app.t('lab.offers')),
                    for (final o in _offers)
                      OfferTile(
                        offer: o,
                        title: _groups[o.groupId]?.name ?? '',
                        planterSide: true,
                        onAction: (a) => _act(o, a),
                      ),
                  ],
                  if (j.status == JobStatus.open) ...[
                    SectionTitle(app.t('lab.matchingGroups')),
                    if (_matches.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(app.t('lab.noGroups')),
                      ),
                    for (final m in _matches)
                      GroupCard(
                        group: m.group,
                        types: _types,
                        fit: m.fit,
                        km: m.km,
                        trailing: FilledButton.tonal(
                          key: Key('offer-to-${m.group.id}'),
                          onPressed: () => _offer(m.group),
                          child: Text(app.t('lab.sendOffer')),
                        ),
                      ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      key: const Key('close-job'),
                      onPressed: _close,
                      child: Text(app.t('lab.closeJob')),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
