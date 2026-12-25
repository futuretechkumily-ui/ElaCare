import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../state/app_state.dart';
import '../../workforce/phrasebook.dart';
import '../../workforce/workforce.dart';
import '../labour/leader_screen.dart';
import '../market/lot_widgets.dart';
import '../notify/notifications_screen.dart';
import '../../offline/offline.dart';
import '../account/account_screen.dart';
import '../staff/staff_self_screens.dart';
import '../common/app_theme.dart';

const _purple = Color(0xFF5A2F6E);
const _green = Color(0xFF1E5B3A);

/// Employee home: join a farm, check in, hear today's tasks, reply.
class WorkerHome extends StatefulWidget {
  const WorkerHome({super.key});

  @override
  State<WorkerHome> createState() => _WorkerHomeState();
}

class _WorkerHomeState extends State<WorkerHome> with LoadGuard<WorkerHome> {
  String? _farmId;
  bool _loading = true;
  bool _checkedIn = false;
  List<WorkerMessage> _messages = const [];
  final _code = TextEditingController();
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final me = app.profile!;
    final farm = await app.workforce.workerFarm(me.id);
    final msgs = farm == null
        ? <WorkerMessage>[]
        : await app.workforce.messages(farm);
    final inToday =
        farm != null && await app.workforce.checkedInToday(farm, me.id);
    if (!mounted) return;
    setState(() {
      _farmId = farm;
      _messages = msgs;
      _checkedIn = inToday;
      _loading = false;
    });
  });

  Future<void> _join(AppState app) async {
    final bool ok;
    try {
      ok = await app.workforce.join(_code.text, app.profile!);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = '$e'.contains('too many tries')
            ? app.t('wf.tooMany')
            : app.t('error.generic'),
      );
      return;
    }
    if (!mounted) return;
    if (!ok) {
      setState(() => _error = app.t('wf.wrongCode'));
      return;
    }
    _error = null;
    await _load();
  }

  Future<void> _reply(AppState app, Phrase p) async {
    await app.workforce.send(_farmId!, app.profile!, composeReply(p));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(app.t('wf.sent'))));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    // Oldest first, as in WhatsApp: the newest task is at the bottom.
    final tasks = _messages.where((m) => !m.fromWorker).toList();
    final open = tasks.where((m) => m.doneAt == null).toList();
    final done = tasks.where((m) => m.doneAt != null).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        title: Text(app.profile!.name),
        actions: [
          const NotificationBell(),
          const AccountButton(),
          const LogoutButton(),
        ],
      ),
      bottomNavigationBar: OfflineBanner(status: app.offline, lang: app.lang),
      body: _loading
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : _farmId == null
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const StaffJobsCard(),
                const LabourGroupCard(),
                const SizedBox(height: 20),
                Text(
                  app.t('wf.join'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('farm-code'),
                  controller: _code,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  style: const TextStyle(fontSize: 24, letterSpacing: 6),
                  decoration: InputDecoration(
                    labelText: app.t('wf.enterCode'),
                    errorText: _error,
                  ),
                ),
                if (app.isDemo)
                  Text(
                    'Demo: 123456',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('join-farm'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: _purple,
                  ),
                  onPressed: () => _join(app),
                  child: Text(app.t('wf.join')),
                ),
              ],
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const StaffJobsCard(),
                  FilledButton.icon(
                    key: const Key('check-in'),
                    style: FilledButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _checkedIn ? _green : _purple,
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: _checkedIn
                        ? null
                        : () async {
                            await app.workforce.checkIn(_farmId!, app.profile!);
                            await _load();
                          },
                    icon: Icon(
                      _checkedIn
                          ? Icons.check_circle
                          : Icons.how_to_reg_outlined,
                    ),
                    label: Text(
                      app.t(_checkedIn ? 'wf.checkedIn' : 'wf.checkIn'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    app.t('wf.todayTasks'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (open.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(app.t('wf.noTasks')),
                    ),
                  for (final m in open)
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: _purple, width: 1.5),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${app.t('wf.from')}: ${m.senderName} · ${formatDateTime(m.createdAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              m.textIn(app.lang),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: Key('listen-${m.id}'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    onPressed: () => app.speaker.speak(
                                      m.textIn(app.lang),
                                      app.lang,
                                    ),
                                    icon: const Icon(Icons.volume_up_outlined),
                                    label: Text(app.t('wf.listen')),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.icon(
                                    key: Key('done-${m.id}'),
                                    style: FilledButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      backgroundColor: _purple,
                                    ),
                                    onPressed: () async {
                                      await app.workforce.markDone(m.id);
                                      await _reply(app, replies.first);
                                    },
                                    icon: const Icon(Icons.check),
                                    label: Text(app.t('wf.markDone')),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    app.t('wf.reply'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final p in replies.skip(1))
                        ActionChip(
                          key: Key('reply-${p.id}'),
                          label: Text(p.render(app.lang)),
                          onPressed: () => _reply(app, p),
                        ),
                    ],
                  ),
                  if (done.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      app.t('wf.done'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    for (final m in done)
                      ListTile(
                        leading: Icon(
                          Icons.done_all,
                          color: context.ink(_green),
                        ),
                        title: Text(m.textIn(app.lang)),
                      ),
                  ],
                  const SizedBox(height: 20),
                  const LabourGroupCard(),
                ],
              ),
            ),
    );
  }
}

/// Entry to the labour marketplace for a group leader.
class LabourGroupCard extends StatelessWidget {
  const LabourGroupCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      key: const Key('labour-card'),
      color: context.tint(Color(0xFFF1E9F5)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Icon(
          Icons.groups_2_outlined,
          color: context.ink(_purple),
          size: 34,
        ),
        title: Text(
          app.t('lab.workerTile'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(app.t('lab.workerTileSub')),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const LeaderScreen())),
      ),
    );
  }
}
