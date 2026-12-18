import 'package:material_ui/material_ui.dart';

import '../../dryer/book.dart' show ReportTable;
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../../worksheet/worksheet.dart';
import '../dryer/dryer_widgets.dart' show ReportView, ShareRow, tableText;

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

String _kg(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// Week / month / year wage report from the daily sheet: days and wages per
/// worker, wages per kind of work, picking kg. Share on WhatsApp or as CSV.
class SheetReportScreen extends StatefulWidget {
  const SheetReportScreen({
    super.key,
    required this.all,
    required this.today,
    this.period = SheetPeriod.month,
  });

  final List<WorkDay> all;
  final DateTime today;
  final SheetPeriod period;

  @override
  State<SheetReportScreen> createState() => _SheetReportScreenState();
}

class _SheetReportScreenState extends State<SheetReportScreen> {
  late SheetPeriod _period = widget.period;
  late DateTime _start = periodStart(_period, widget.today);

  String _label(AppState app) => switch (_period) {
    SheetPeriod.week =>
      '${_date(_start)} – ${_date(_start.add(const Duration(days: 6)))}',
    SheetPeriod.month => '${app.t('month.${_start.month}')} ${_start.year}',
    SheetPeriod.year => '${_start.year}',
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final end = periodShift(_period, _start, 1);
    final r = SheetReport(widget.all, _start, end);
    final label = _label(app);
    final workers = ReportTable(
      'sheet-workers',
      [app.t('sheet.worker'), app.t('sheet.daysCol'), app.t('sheet.wagesCol')],
      [
        for (final w in r.workers) [w.name, '${w.days}', formatInr(w.wages)],
      ],
      totals: [
        app.t('sheet.total'),
        '${r.workerDays}',
        formatInr(r.totalWages),
      ],
    );
    final byWork = ReportTable(
      'sheet-bywork',
      [app.t('sheet.work'), app.t('sheet.workerDays'), app.t('sheet.wagesCol')],
      [
        for (final t in WorkType.values)
          if (r.workerDaysByType[t] != null)
            [
              app.t('work.${t.name}'),
              '${r.workerDaysByType[t]}',
              formatInr(r.wagesByType[t] ?? 0),
            ],
      ],
    );
    final title = '${app.t('sheet.report')} · $label';
    final share = StringBuffer()
      ..write(tableText(title, workers))
      ..writeln()
      ..write(tableText(app.t('sheet.byWork'), byWork));
    if (r.greenKg > 0) {
      share.writeln(
        '\n${app.t('sheet.picked')}: ${_kg(r.greenKg)} kg'
        '${r.dryKg > 0 ? ' → ${_kg(r.dryKg)} kg' : ''}',
      );
    }
    final csv = [workers.toCsv(), '', byWork.toCsv()].join('\n');

    return Scaffold(
      appBar: AppBar(title: Text(app.t('sheet.report'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<SheetPeriod>(
            key: const Key('report-period'),
            segments: [
              for (final p in SheetPeriod.values)
                ButtonSegment(
                  value: p,
                  label: Text(
                    app.t('period.${p.name}'),
                    key: Key('period-${p.name}'),
                  ),
                ),
            ],
            selected: {_period},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() {
              _period = s.first;
              _start = periodStart(_period, widget.today);
            }),
          ),
          Row(
            children: [
              IconButton(
                key: const Key('report-prev'),
                onPressed: () =>
                    setState(() => _start = periodShift(_period, _start, -1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  label,
                  key: const Key('report-label'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: const Key('report-next'),
                onPressed: () =>
                    setState(() => _start = periodShift(_period, _start, 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 20,
                runSpacing: 8,
                children: [
                  _stat(
                    app.t('sheet.wagesCol'),
                    formatInr(r.totalWages),
                    'report-wages',
                  ),
                  _stat(
                    app.t('sheet.workerDays'),
                    '${r.workerDays}',
                    'report-days',
                  ),
                  _stat(
                    app.t('sheet.workerCount'),
                    '${r.workers.length}',
                    'report-workers',
                  ),
                  if (r.greenKg > 0)
                    _stat(
                      app.t('sheet.picked'),
                      '${_kg(r.greenKg)} kg',
                      'report-kg',
                    ),
                  if (r.kgPerWorkerDay != null)
                    _stat(
                      app.t('sheet.avg'),
                      '${_kg(r.kgPerWorkerDay!)} kg',
                      'report-avg',
                    ),
                ],
              ),
            ),
          ),
          if (r.entries == 0)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(app.t('sheet.noPeriod'))),
            )
          else ...[
            const SizedBox(height: 12),
            Text(
              app.t('sheet.perWorker'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            ReportView(workers),
            const SizedBox(height: 12),
            Text(
              app.t('sheet.byWork'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            ReportView(byWork),
            const SizedBox(height: 12),
            ShareRow(
              id: 'sheet',
              text: share.toString(),
              csv: csv,
              csvName: 'wages-${_period.name}-${_start.year}-${_start.month}',
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(String label, String value, String key) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: const TextStyle(fontSize: 12)),
      Text(
        value,
        key: Key(key),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ],
  );
}
