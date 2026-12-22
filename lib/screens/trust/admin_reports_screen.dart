import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../../trust/trust.dart';
import '../common/call_buttons.dart';
import '../common/future_load.dart';

/// Admin: complaints users sent, open and closed.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  bool _open = true;
  Future<List<UserReport>>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= AppScope.of(context).trust.adminReports(open: _open);
  }

  void _reload() {
    final next = AppScope.of(context).trust.adminReports(open: _open);
    setState(() {
      _load = next;
    });
  }

  Future<void> _close(UserReport r) async {
    final app = AppScope.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _CloseDialog(),
    );
    if (text == null || !mounted) return;
    try {
      await app.trust.closeReport(r.id, text);
      if (mounted) _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    String two(int n) => n.toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: Text(app.t('report.adminTitle'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: true,
                  label: Text(app.t('report.open'), key: const Key('rep-open')),
                ),
                ButtonSegment(
                  value: false,
                  label: Text(
                    app.t('report.closed'),
                    key: const Key('rep-closed'),
                  ),
                ),
              ],
              selected: {_open},
              onSelectionChanged: (v) {
                _open = v.first;
                _reload();
              },
            ),
          ),
          Expanded(
            child: FutureLoad<List<UserReport>>(
              future: _load!,
              onRetry: _reload,
              builder: (context, list) {
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      app.t('report.none'),
                      key: const Key('rep-none'),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final r in list)
                      Card(
                        key: Key('rep-${r.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.t('report.r.${r.reason}'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${two(r.createdAt.day)}/${two(r.createdAt.month)}'
                                ' ${two(r.createdAt.hour)}:'
                                '${two(r.createdAt.minute)} · ${r.context}'
                                '${(r.ref ?? '').isEmpty ? '' : ' · ${r.ref}'}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if ((r.note ?? '').isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(r.note!),
                              ],
                              const Divider(),
                              Text(
                                '${app.t('report.from')}: '
                                '${r.reporterName ?? '-'}',
                              ),
                              if ((r.reporterPhone ?? '').isNotEmpty)
                                CallButtons(
                                  id: 'rep-from-${r.id}',
                                  phone: r.reporterPhone!,
                                ),
                              Text(
                                '${app.t('report.about')}: '
                                '${r.targetName ?? '-'}',
                              ),
                              if ((r.targetPhone ?? '').isNotEmpty)
                                CallButtons(
                                  id: 'rep-to-${r.id}',
                                  phone: r.targetPhone!,
                                ),
                              if (!r.open && (r.adminNote ?? '').isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    '${app.t('report.adminNote')}: '
                                    '${r.adminNote}',
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              if (r.open)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.tonal(
                                    key: Key('rep-close-${r.id}'),
                                    onPressed: () => _close(r),
                                    child: Text(app.t('report.close')),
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
          ),
        ],
      ),
    );
  }
}

/// Asks for the admin's reply; returns it, or null when cancelled.
class _CloseDialog extends StatefulWidget {
  const _CloseDialog();

  @override
  State<_CloseDialog> createState() => _CloseDialogState();
}

class _CloseDialogState extends State<_CloseDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AlertDialog(
      title: Text(app.t('report.close')),
      content: TextField(
        key: const Key('report-admin-note'),
        controller: _note,
        maxLines: 3,
        maxLength: 500,
        decoration: InputDecoration(
          labelText: app.t('report.adminNote'),
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(app.t('cancel.short')),
        ),
        FilledButton(
          key: const Key('report-close-yes'),
          onPressed: () => Navigator.pop(context, _note.text.trim()),
          child: Text(app.t('report.close')),
        ),
      ],
    );
  }
}
