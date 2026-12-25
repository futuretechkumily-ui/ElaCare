import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../common/load_guard.dart';
import '../../labour/labour.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import 'labour_widgets.dart';
import '../common/app_theme.dart';

const _admin = Color(0xFF37474F);

/// Admin: verify worker groups, read complaints, set minimum wages.
class LabourAdminScreen extends StatefulWidget {
  const LabourAdminScreen({super.key});

  @override
  State<LabourAdminScreen> createState() => _LabourAdminScreenState();
}

class _LabourAdminScreenState extends State<LabourAdminScreen>
    with LoadGuard<LabourAdminScreen> {
  bool _loaded = false;
  List<LabourGroup> _groups = const [];
  List<LabourReport> _reports = const [];
  List<WorkType> _types = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) _load();
  }

  Future<void> _load() => guard(() async {
    final app = AppScope.of(context);
    final g = await app.labour.allGroups();
    final r = await app.labour.reports();
    final t = await app.labour.workTypes();
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _groups = [...g]
        ..sort((a, b) => a.verified == b.verified ? 0 : (a.verified ? 1 : -1));
      _reports = r;
      _types = t;
    });
  });

  Future<void> _wage(WorkType t) async {
    final app = AppScope.of(context);
    final c = TextEditingController(text: '${t.minWage}');
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.name(app.lang)),
        content: TextField(
          key: const Key('min-wage'),
          controller: c,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: app.t('lab.minWage'),
            prefixText: '₹ ',
          ),
        ),
        actions: [
          FilledButton(
            key: const Key('min-wage-save'),
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text.trim())),
            child: Text(app.t('lab.save')),
          ),
        ],
      ),
    );
    if (n == null || n < 0) return;
    await app.labour.setMinWage(t.code, n);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _admin,
        foregroundColor: Colors.white,
        title: Text(app.t('lab.adminTitle')),
      ),
      body: !_loaded
          ? (loadError != null
                ? LoadError(error: loadError!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                SectionTitle('${app.t('lab.reports')} (${_reports.length})'),
                if (_reports.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(app.t('lab.noReports')),
                  ),
                for (final r in _reports)
                  Card(
                    key: Key('report-${r.id}'),
                    color: context.tint(Color(0xFFFBEAEA)),
                    child: ListTile(
                      title: Text(r.reason),
                      subtitle: Text(
                        '${r.reporterName} · ${labourDate(r.createdAt)}',
                      ),
                      trailing: TextButton(
                        key: Key('close-report-${r.id}'),
                        onPressed: () async {
                          await app.labour.closeReport(r.id);
                          await _load();
                        },
                        child: Text(app.t('lab.close')),
                      ),
                    ),
                  ),
                SectionTitle(app.t('lab.groupsToCheck')),
                Text(
                  app.t('lab.verifyHint'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                for (final g in _groups)
                  GroupCard(
                    group: g,
                    types: _types,
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        Text(
                          '${app.t('lab.leader')}: ${g.leaderName} · ${app.t('lab.team')} ${g.members.length}',
                        ),
                        if (!g.verified)
                          FilledButton(
                            key: Key('verify-${g.id}'),
                            onPressed: () async {
                              await app.labour.verifyGroup(
                                g.id,
                                verified: true,
                              );
                              await _load();
                            },
                            child: Text(app.t('lab.verify')),
                          )
                        else
                          OutlinedButton(
                            key: Key('unverify-${g.id}'),
                            onPressed: () async {
                              await app.labour.verifyGroup(
                                g.id,
                                verified: false,
                              );
                              await _load();
                            },
                            child: Text(app.t('lab.unverify')),
                          ),
                        OutlinedButton(
                          key: Key('hide-${g.id}'),
                          onPressed: () async {
                            await app.labour.verifyGroup(
                              g.id,
                              verified: g.verified,
                              hidden: !g.hidden,
                            );
                            await _load();
                          },
                          child: Text(
                            app.t(g.hidden ? 'lab.show' : 'lab.hide'),
                          ),
                        ),
                      ],
                    ),
                  ),
                SectionTitle(app.t('lab.minWages')),
                Text(
                  app.t('lab.minWagesHint'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                for (final t in _types)
                  Card(
                    child: ListTile(
                      key: Key('wt-${t.code}'),
                      title: Text(t.name(app.lang)),
                      trailing: Text(
                        formatInr(t.minWage),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onTap: () => _wage(t),
                    ),
                  ),
              ],
            ),
    );
  }
}
