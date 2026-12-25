import 'package:material_ui/material_ui.dart';

import '../../family/family.dart';
import '../../state/app_state.dart';
import '../../state/user_role.dart';
import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

/// Family helper: the owner adds a son or supervisor by phone; a helper
/// opens the accounts that added them.
class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen>
    with LoadGuard<FamilyScreen> {
  List<Helper>? _helpers;
  List<HelpedAccount>? _helped;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_helpers == null && loadError == null) _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final me = app.ownProfile ?? app.profile!;
    final repo = app.family;
    if (repo is DemoFamilyRepository) repo.rememberOwner(app.profile!);
    final helpers = app.acting
        ? <Helper>[]
        : await repo.helpers(app.profile!.id);
    final helped = await repo.helpedAccounts(me);
    if (!mounted) return;
    setState(() {
      _helpers = helpers;
      _helped = helped;
    });
  });

  Future<void> _add() async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final phone = phoneDigits10(_phone.text);
    final name = _name.text.trim();
    if (name.isEmpty || phone == null) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('fam.errInput'))));
      return;
    }
    if (phoneDigits10(app.profile!.phone) == phone) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('fam.errSelf'))));
      return;
    }
    setState(() => _busy = true);
    try {
      await app.family.addHelper(app.profile!.id, name, phone);
      _name.clear();
      _phone.clear();
      messenger.showSnackBar(
        SnackBar(content: Text(app.t('fam.added').replaceAll('{name}', name))),
      );
      await _load();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('fam.errSave'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Helper h) async {
    final app = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.t('fam.removeQ').replaceAll('{name}', h.name)),
        content: Text(app.t('fam.removeNote')),
        actions: [
          TextButton(
            key: const Key('fam-remove-no'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(app.t('sheet.keep')),
          ),
          FilledButton(
            key: const Key('fam-remove-yes'),
            style: FilledButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xFFB3261E),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(app.t('fam.remove')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.family.removeHelper(h.id);
    await _load();
  }

  Future<void> _open(HelpedAccount a) async {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await app.actFor(a.ownerId);
      nav.popUntil((r) => r.isFirst);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('fam.errOpen'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final helpers = _helpers;
    final helped = _helped;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('fam.title'))),
      body: loadError != null
          ? LoadError(error: loadError!, onRetry: _load)
          : helpers == null || helped == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (app.acting) ...[
                  Card(
                    color: context.tint(Color(0xFFFFF4E0)),
                    child: ListTile(
                      leading: const Icon(Icons.supervisor_account),
                      title: Text(
                        app
                            .t('fam.actingNow')
                            .replaceAll('{name}', app.profile!.name),
                      ),
                      subtitle: Text(app.t('fam.actingNote')),
                    ),
                  ),
                  FilledButton.icon(
                    key: const Key('fam-back'),
                    icon: const Icon(Icons.undo),
                    label: Text(app.t('fam.back')),
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      await app.stopActing();
                      nav.popUntil((r) => r.isFirst);
                    },
                  ),
                ] else ...[
                  Text(
                    app.t('fam.myHelpers'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(app.t('fam.intro')),
                  const SizedBox(height: 8),
                  for (final h in helpers)
                    Card(
                      child: ListTile(
                        key: Key('helper-${h.phone}'),
                        leading: Icon(Icons.person, color: context.ink(_green)),
                        title: Text(h.name),
                        subtitle: Text(h.phone),
                        trailing: IconButton(
                          key: Key('helper-remove-${h.phone}'),
                          tooltip: app.t('fam.remove'),
                          icon: const Icon(Icons.person_remove_outlined),
                          onPressed: () => _remove(h),
                        ),
                      ),
                    ),
                  if (helpers.length < maxHelpers) ...[
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('fam-name'),
                      controller: _name,
                      decoration: InputDecoration(
                        labelText: app.t('fam.name'),
                        hintText: app.t('fam.nameHint'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('fam-phone'),
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: app.t('fam.phone'),
                        prefixText: '+91 ',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const Key('fam-add'),
                      style: FilledButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: _green,
                      ),
                      icon: const Icon(Icons.person_add_alt),
                      label: Text(app.t('fam.add')),
                      onPressed: _busy ? null : _add,
                    ),
                  ] else
                    Text(app.t('fam.limit')),
                  const SizedBox(height: 8),
                  Text(
                    app.t('fam.howTo'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const Divider(height: 32),
                Text(
                  app.t('fam.iHelp'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                if (helped.isEmpty)
                  Text(app.t('fam.noneHelped'))
                else
                  for (final a in helped)
                    Card(
                      key: Key('helped-${a.ownerId}'),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ListTile(
                              leading: Icon(
                                a.role.icon,
                                color: context.ink(a.role.color),
                              ),
                              title: Text(a.name),
                              subtitle: Text(app.t(a.role.labelKey)),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: FilledButton.icon(
                                key: Key('helped-open-${a.ownerId}'),
                                icon: const Icon(Icons.login),
                                label: Text(app.t('fam.open')),
                                onPressed: _busy || app.profile?.id == a.ownerId
                                    ? null
                                    : () => _open(a),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

/// Orange bar on top of every home while a helper manages an account.
class ActingFrame extends StatelessWidget {
  const ActingFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (!app.acting) return child;
    return Column(
      children: [
        Material(
          color: app.testMode
              ? const Color(0xFFFF8A50)
              : const Color(0xFFE8A33D),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              child: Row(
                children: [
                  Icon(
                    app.testMode ? Icons.science : Icons.supervisor_account,
                    color: context.ink(Colors.black87),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      app.testMode
                          ? app
                                .t('tm.banner')
                                .replaceAll(
                                  '{role}',
                                  app.t(app.profile?.role.labelKey ?? ''),
                                )
                          : app
                                .t('fam.banner')
                                .replaceAll('{name}', app.profile?.name ?? ''),
                      key: const Key('acting-banner'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    key: const Key('acting-back'),
                    onPressed: app.stopActing,
                    child: Text(app.t(app.testMode ? 'tm.exit' : 'fam.back')),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
