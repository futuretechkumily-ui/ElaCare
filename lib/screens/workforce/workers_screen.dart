import '../common/voice_widgets.dart';

import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../workforce/phrasebook.dart';
import '../../workforce/workforce.dart';
import '../market/lot_widgets.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);
const _purple = Color(0xFF5A2F6E);

/// Planter instructs workers. Messages are sent in all four languages;
/// workers see and hear them in theirs.
class WorkersScreen extends StatefulWidget {
  const WorkersScreen({super.key});

  @override
  State<WorkersScreen> createState() => _WorkersScreenState();
}

class _WorkersScreenState extends State<WorkersScreen>
    with LoadGuard<WorkersScreen> {
  String? _farmId;
  String? _code;
  bool _loading = true;
  List<FarmWorker> _team = const [];
  List<WorkerMessage> _messages = const [];
  Phrase _instruction = instructions.first;
  Phrase? _deadline = deadlines.firstWhere((d) => d.id == 'noon');
  final Set<Phrase> _extras = {};
  TimeOfDay? _time;
  DateTime? _date;
  final _block = TextEditingController(text: 'Block A');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  @override
  void dispose() {
    _block.dispose();
    super.dispose();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final farm = await app.workforce.farmOf(app.profile!.id);
    final code = farm == null ? null : await app.workforce.joinCode(farm);
    final team = farm == null
        ? <FarmWorker>[]
        : await app.workforce.workers(farm);
    final msgs = farm == null
        ? <WorkerMessage>[]
        : await app.workforce.messages(farm);
    if (!mounted) return;
    setState(() {
      _farmId = farm;
      _code = code;
      _team = team;
      _messages = msgs;
      _loading = false;
    });
  });

  Map<AppLang, String> get _draft => composeInstruction(
    _instruction,
    block: _block.text.trim(),
    deadline: _deadline,
    extras: [
      for (final e in extras)
        if (_extras.contains(e)) e,
    ],
    time: _time == null ? '' : _timeText(_time!),
    date: _date == null ? '' : _dateText(_date!),
  );

  static String _dateText(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  static String _timeText(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  Future<void> _pickTimed(AppState app, Phrase d) async {
    if (d.id == 'by_time') {
      final t = await showTimePicker(
        context: context,
        initialTime: _time ?? const TimeOfDay(hour: 15, minute: 0),
      );
      if (t == null || !mounted) return;
      setState(() {
        _time = t;
        _deadline = d;
      });
    } else {
      final now = app.clock();
      final day = await showDatePicker(
        context: context,
        initialDate: _date ?? now.add(const Duration(days: 1)),
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: now.add(const Duration(days: 60)),
      );
      if (day == null || !mounted) return;
      setState(() {
        _date = day;
        _deadline = d;
      });
    }
  }

  Future<void> _play(AppState app, String text, AppLang lang) async {
    if (!await app.speaker.canSpeak(lang)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(app.t('wf.noVoice'))));
      return;
    }
    await app.speaker.speak(text, lang);
  }

  Future<void> _send(AppState app) async {
    await app.workforce.send(_farmId!, app.profile!, _draft);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(app.t('wf.sent'))));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final draft = _draft;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('workers.title'))),
      body: _loading
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : _farmId == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(app.t('wf.noFarm')),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: context.tint(Color(0xFFF1E8F5)),
                    child: ListTile(
                      title: Text(app.t('wf.joinCode')),
                      subtitle: Text(app.t('wf.joinHint')),
                      trailing: Text(
                        _code ?? '—',
                        key: const Key('join-code'),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                          color: context.ink(_purple),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${app.t('wf.team')} (${_team.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final w in _team)
                        Chip(
                          avatar: Icon(
                            w.checkedInToday
                                ? Icons.check_circle
                                : Icons.schedule,
                            size: 18,
                            color: w.checkedInToday
                                ? context.ink(_green)
                                : Colors.grey,
                          ),
                          label: Text(
                            '${w.name} · ${app.t(w.checkedInToday ? 'wf.present' : 'wf.absent')}',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final m in _messages) _Bubble(message: m),
                  const Divider(height: 32),
                  Text(
                    app.t('wf.newInstruction'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final p in instructions)
                        ChoiceChip(
                          key: Key('instr-${p.id}'),
                          label: Text(app.t('phrase.${p.id}')),
                          selected: _instruction == p,
                          onSelected: (_) => setState(() => _instruction = p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('block'),
                    controller: _block,
                    decoration: InputDecoration(
                      labelText: app.t('wf.block'),
                      suffixIcon: MicButton(
                        controller: _block,
                        onDone: () => setState(() {}),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    app.t('wf.when'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final d in deadlines)
                        ChoiceChip(
                          key: Key('when-${d.id}'),
                          label: Text(app.t('phrase.${d.id}')),
                          selected: _deadline == d,
                          onSelected: (on) =>
                              setState(() => _deadline = on ? d : null),
                        ),
                      for (final d in timedDeadlines)
                        ChoiceChip(
                          key: Key('when-${d.id}'),
                          avatar: Icon(
                            d.id == 'by_time' ? Icons.schedule : Icons.event,
                            size: 18,
                          ),
                          label: Text(
                            _deadline == d
                                ? (d.id == 'by_time'
                                      ? _timeText(_time!)
                                      : _dateText(_date!))
                                : app.t('phrase.${d.id}'),
                          ),
                          selected: _deadline == d,
                          onSelected: (on) => on
                              ? _pickTimed(app, d)
                              : setState(() => _deadline = null),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    app.t('wf.extras'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final e in extras)
                        FilterChip(
                          key: Key('extra-${e.id}'),
                          label: Text(app.t('phrase.${e.id}')),
                          selected: _extras.contains(e),
                          onSelected: (on) => setState(
                            () => on ? _extras.add(e) : _extras.remove(e),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.tint(Color(0xFFF1E8F5)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft[app.lang]!,
                          style: const TextStyle(fontSize: 15),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${app.t('wf.workersSee')} (हिन्दी):',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          draft[AppLang.hi]!,
                          key: const Key('preview-hi'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: context.ink(_purple),
                          ),
                        ),
                        const Divider(height: 20),
                        Row(
                          children: [
                            const Icon(Icons.volume_up_outlined, size: 18),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                app.t('wf.playAloud'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          app.t('wf.listenHint'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final l in _playOrder)
                              ActionChip(
                                key: Key('play-${l.code}'),
                                avatar: const Icon(Icons.play_arrow, size: 18),
                                label: Text(l.nativeName),
                                onPressed: () => _play(app, draft[l]!, l),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('send-instruction'),
                    onPressed: () => _send(app),
                    icon: const Icon(Icons.send),
                    label: Text(app.t('wf.send')),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Workers' languages first: they are the ones who listen.
const _playOrder = [
  AppLang.hi,
  AppLang.ta,
  AppLang.or,
  AppLang.bn,
  AppLang.ml,
  AppLang.en,
];

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final WorkerMessage message;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final m = message;
    final mine = !m.fromWorker;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: mine ? _green : context.tint(Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: mine ? null : Border.all(color: const Color(0xFFE3E7E1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Text(
                m.senderName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.ink(_purple),
                ),
              ),
            Text(
              m.textIn(app.lang),
              style: TextStyle(color: mine ? Colors.white : null, fontSize: 15),
            ),
            if (mine && app.lang != AppLang.hi)
              Text(
                m.textIn(AppLang.hi),
                style: const TextStyle(color: Color(0xFFCFE3D3), fontSize: 13),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    formatDateTime(m.createdAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: mine ? const Color(0xFFCFE3D3) : Colors.grey,
                    ),
                  ),
                ),
                if (m.doneAt != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.done_all,
                    size: 14,
                    color: mine ? Colors.white : context.ink(_green),
                  ),
                ],
                const SizedBox(width: 4),
                PopupMenuButton<AppLang>(
                  key: Key('bubble-play-${m.id}'),
                  tooltip: app.t('wf.playAloud'),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.volume_up_outlined,
                    size: 18,
                    color: mine ? Colors.white : context.ink(_purple),
                  ),
                  onSelected: (l) => app.speaker.speak(m.textIn(l), l),
                  itemBuilder: (_) => [
                    for (final l in _playOrder)
                      PopupMenuItem(value: l, child: Text(l.nativeName)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
