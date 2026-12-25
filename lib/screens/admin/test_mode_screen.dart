import 'package:material_ui/material_ui.dart';

import '../../admin/test_mode.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/future_load.dart';
import '../common/app_theme.dart';

const _orange = Color(0xFFB5501A);

/// Admin → Test mode: open the app as a test account of any role, set its
/// plan, and tick off what works (migration 0052).
class TestModeScreen extends StatefulWidget {
  const TestModeScreen({super.key});

  @override
  State<TestModeScreen> createState() => _TestModeScreenState();
}

class _TestModeScreenState extends State<TestModeScreen> {
  late Future<List<TestAccount>> _load;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load = AppScope.read(context).testAccounts.accounts();
  }

  void _reload() => setState(() {
    _load = AppScope.read(context).testAccounts.accounts();
  });

  Future<void> _run(Future<void> Function() job, {String? done}) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await job();
      if (done != null) {
        messenger.showSnackBar(SnackBar(content: Text(app.t(done))));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('tm.failed'))));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _reload();
      }
    }
  }

  Future<void> _open(TestAccount a) async {
    final app = AppScope.read(context);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await app.openTestAccount(a);
      nav.popUntil((r) => r.isFirst);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('tm.failed'))));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('tm.title'))),
      body: FutureLoad<List<TestAccount>>(
        future: _load,
        onRetry: _reload,
        builder: (context, list) {
          final missing = testItems.keys.length - list.length;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Text(app.t('tm.help')),
              const SizedBox(height: 8),
              Text(
                app.t('tm.approveHint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (missing > 0)
                FilledButton.icon(
                  key: const Key('tm-create'),
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => app.testAccounts.create(),
                          done: 'tm.created',
                        ),
                  icon: const Icon(Icons.person_add_alt),
                  label: Text(
                    app.t(list.isEmpty ? 'tm.create' : 'tm.createMissing'),
                  ),
                ),
              if (_busy) const LinearProgressIndicator(),
              for (final a in list) _AccountCard(account: a, state: this),
            ],
          );
        },
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account, required this.state});
  final TestAccount account;
  final _TestModeScreenState state;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final a = account;
    final key = a.role.dbValue;
    return Card(
      key: Key('tm-acc-$key'),
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: a.role.color.withValues(alpha: 0.12),
                  child: Icon(a.role.icon, color: context.ink(a.role.color)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.t(a.role.labelKey),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(a.name),
                      if (a.hasPlan)
                        Text(
                          '${app.t('tm.plan')}: ${app.t('tm.plan.${a.plan.name}')}',
                          key: Key('tm-plan-$key'),
                          style: TextStyle(color: context.ink(_orange)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  key: Key('tm-open-$key'),
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(72, 44),
                    backgroundColor: _orange,
                  ),
                  onPressed: state._busy ? null : () => state._open(a),
                  icon: const Icon(Icons.login),
                  label: Text(app.t('tm.open')),
                ),
                if (a.hasPlan)
                  PopupMenuButton<TestPlan>(
                    key: Key('tm-setplan-$key'),
                    enabled: !state._busy,
                    onSelected: (p) => state._run(
                      () => app.testAccounts.setPlan(a.id, p),
                      done: 'tm.planSet',
                    ),
                    itemBuilder: (_) => [
                      for (final p in const [
                        TestPlan.trial,
                        TestPlan.paid,
                        TestPlan.expired,
                      ])
                        PopupMenuItem(
                          key: Key('tm-plan-$key-${p.name}'),
                          value: p,
                          child: Text(app.t('tm.plan.${p.name}')),
                        ),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.workspace_premium, size: 18),
                      label: Text(app.t('tm.changePlan')),
                    ),
                  ),
                OutlinedButton.icon(
                  key: Key('tm-checks-$key'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(72, 44),
                  ),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => TestChecklistScreen(role: a.role),
                    ),
                  ),
                  icon: const Icon(Icons.checklist),
                  label: Text(app.t('tm.checklist')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the role should be able to do: works / broken / not tried, with a
/// note.
class TestChecklistScreen extends StatefulWidget {
  const TestChecklistScreen({super.key, required this.role});
  final UserRole role;

  @override
  State<TestChecklistScreen> createState() => _TestChecklistScreenState();
}

class _TestChecklistScreenState extends State<TestChecklistScreen> {
  late Future<Map<String, TestCheck>> _load;
  Map<String, TestCheck> _checks = {};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
    _load = AppScope.read(context).testAccounts.checks(widget.role).then((c) {
      _checks = Map.of(c);
      return c;
    });
  });

  Future<void> _save(String item, TestCheck c) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final before = _checks[item];
    setState(() => _checks[item] = c);
    try {
      await app.testAccounts.saveCheck(widget.role, item, c);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (before == null) {
          _checks.remove(item);
        } else {
          _checks[item] = before;
        }
      });
      messenger.showSnackBar(SnackBar(content: Text(app.t('tm.failed'))));
    }
  }

  Future<void> _note(String item) async {
    final app = AppScope.read(context);
    final now = _checks[item] ?? const TestCheck();
    final ctrl = TextEditingController(text: now.note);
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.t('tm.item.$item')),
        content: TextField(
          key: const Key('tm-note-field'),
          controller: ctrl,
          maxLines: 4,
          maxLength: 500,
          decoration: InputDecoration(hintText: app.t('tm.noteHint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(app.t('tm.cancel')),
          ),
          TextButton(
            key: const Key('tm-note-save'),
            onPressed: () => Navigator.pop(c, ctrl.text),
            child: Text(app.t('tm.save')),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null) return;
    await _save(item, TestCheck(ok: now.ok, note: text));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = testItems[widget.role] ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(app.t(widget.role.labelKey))),
      body: FutureLoad<Map<String, TestCheck>>(
        future: _load,
        onRetry: _reload,
        builder: (context, _) {
          final done = items.where((i) => _checks[i]?.ok == true).length;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Text(
                app
                    .t('tm.progress')
                    .replaceAll('{n}', '$done')
                    .replaceAll('{max}', '${items.length}'),
                key: const Key('tm-progress'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final item in items)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.t('tm.item.$item')),
                        if ((_checks[item]?.note ?? '').isNotEmpty)
                          Text(
                            _checks[item]!.note,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        Wrap(
                          spacing: 4,
                          children: [
                            for (final (v, icon, color, label) in [
                              (true, Icons.check_circle, Colors.green, 'tm.ok'),
                              (false, Icons.cancel, Colors.red, 'tm.bad'),
                            ])
                              ChoiceChip(
                                key: Key('tm-$item-${v ? 'ok' : 'bad'}'),
                                avatar: Icon(
                                  icon,
                                  color: context.ink(color),
                                  size: 18,
                                ),
                                label: Text(app.t(label)),
                                selected: _checks[item]?.ok == v,
                                onSelected: (on) => _save(
                                  item,
                                  TestCheck(
                                    ok: on ? v : null,
                                    note: _checks[item]?.note ?? '',
                                  ),
                                ),
                              ),
                            TextButton.icon(
                              key: Key('tm-$item-note'),
                              onPressed: () => _note(item),
                              icon: const Icon(Icons.edit_note, size: 18),
                              label: Text(app.t('tm.note')),
                            ),
                          ],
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
