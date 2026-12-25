import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../util/wa_format.dart';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../contact/contact.dart';
import '../../dryer/book.dart';
import '../../dryer/models.dart';
import '../../dryer/repository.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/call_buttons.dart';
import '../common/photo_viewer.dart';
import '../market/lot_widgets.dart';
import '../common/app_theme.dart';

const dryerColor = Color(0xFF8A4B12);

/// "12.5" or "12" (no trailing zeros).
String kgText(num v) {
  final s = v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
  return s.contains('.') ? s.replaceFirst(RegExp(r'0+$'), '') : s;
}

String dayText(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

/// WhatsApp link with a prefilled message, to one number or "pick a chat".
Uri waText(String? phone, String text) {
  final n = phone == null ? null : waNumber(phone);
  return Uri.parse(
    'https://wa.me/${n ?? ''}?text=${Uri.encodeComponent(text)}',
  );
}

/// Shares a CSV file (opens in Excel / Sheets). Tests replace it.
Future<void> Function(String name, String csv) shareCsvFile =
    (name, csv) async {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/$name.csv');
      await f.writeAsString('\uFEFF$csv'); // BOM so Excel reads Malayalam
      await SharePlus.instance.share(
        ShareParams(files: [XFile(f.path)], subject: name),
      );
    };

/// Shows a rule error from the repository in the user's language.
void showDryerError(BuildContext context, Object e) {
  final app = AppScope.of(context);
  final code = e is DryerRuleException ? e.code : null;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          code == null ? app.t('error.generic') : app.t('dry.err.$code'),
        ),
      ),
    );
}

void showSaved(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(AppScope.read(context).t('dry.saved'))),
    );
}

/// Runs [job]; shows a rule error if it fails. Returns true on success.
Future<bool> dryerTry(BuildContext context, Future<void> Function() job) async {
  try {
    await job();
    return true;
  } catch (e) {
    if (context.mounted) showDryerError(context, e);
    return false;
  }
}

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {super.key, this.icon, this.color});
  final String label;
  final String value;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? dryerColor;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: context.ink(c)),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.ink(c),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two metrics per row.
class MetricGrid extends StatelessWidget {
  const MetricGrid(this.items, {super.key});
  final List<Metric> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: items[i]),
                const SizedBox(width: 8),
                Expanded(
                  child: i + 1 < items.length ? items[i + 1] : const SizedBox(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final BatchStatus status;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = switch (status) {
      BatchStatus.waiting => Colors.grey.shade700,
      BatchStatus.drying || BatchStatus.partial => const Color(0xFFB26A00),
      BatchStatus.completed || BatchStatus.ready => const Color(0xFF1B7F4B),
      BatchStatus.delivered => const Color(0xFF2F5D8A),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        app.t('dry.status.${status.name}'),
        style: TextStyle(
          color: context.ink(c),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Picks a date (defaults to [initial]).
Future<DateTime?> pickDay(BuildContext context, DateTime initial) =>
    showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(initial.year + 1, 12, 31),
    );

/// Date row with a change button.
class DayField extends StatelessWidget {
  const DayField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.fieldKey,
  });
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) => ListTile(
    key: fieldKey,
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.event_outlined),
    title: Text(label),
    subtitle: Text(dayText(value)),
    onTap: () async {
      final d = await pickDay(context, value);
      if (d != null) onChanged(d);
    },
  );
}

/// Shows a report table: horizontal scroll, header + rows + totals.
class ReportView extends StatelessWidget {
  const ReportView(this.table, {super.key});
  final ReportTable table;

  @override
  Widget build(BuildContext context) {
    final bold = const TextStyle(fontWeight: FontWeight.w700);
    DataRow row(List<String> cells, {bool total = false}) => DataRow(
      cells: [
        for (var i = 0; i < table.columns.length; i++)
          DataCell(
            Text(i < cells.length ? cells[i] : '', style: total ? bold : null),
          ),
      ],
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 40,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 48,
        columnSpacing: 18,
        columns: [
          for (final c in table.columns)
            DataColumn(label: Text(c, style: bold)),
        ],
        rows: [
          for (final r in table.rows) row(r),
          if (table.totals != null) row(table.totals!, total: true),
        ],
      ),
    );
  }
}

/// Share buttons under a report or statement: WhatsApp text + CSV file.
class ShareRow extends StatelessWidget {
  const ShareRow({
    super.key,
    required this.id,
    required this.text,
    this.csv,
    this.csvName,
    this.phone,
  });
  final String id;
  final String text;
  final String? csv;
  final String? csvName;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        OutlinedButton.icon(
          key: Key('share-wa-$id'),
          style: OutlinedButton.styleFrom(
            foregroundColor: context.ink(Color(0xFF1B7F4B)),
          ),
          onPressed: () => openLink(waText(phone, text)),
          icon: const Icon(Icons.chat_outlined, size: 18),
          label: Text(app.t('dry.shareWa')),
        ),
        if (csv != null)
          OutlinedButton.icon(
            key: Key('share-csv-$id'),
            onPressed: () => shareCsvFile(csvName ?? id, csv!),
            icon: const Icon(Icons.table_chart_outlined, size: 18),
            label: Text(app.t('dry.shareCsv')),
          ),
      ],
    );
  }
}

/// Plain-text table for WhatsApp (one line per row).
String tableText(String title, ReportTable t) {
  final b = StringBuffer('*$title*\n');
  for (final r in t.rows) {
    b.writeln(r.join(' | '));
  }
  if (t.totals != null) b.writeln('= ${t.totals!.join(' | ')}');
  return b.toString();
}

String inr(num v) => formatInr(v);

/// Receipt message for the planter.
String receiptText(DryerBook book, DryerReceipt r, String Function(String) t) {
  final p = book.planter(r.planterRef);
  return waCard(
    title: book.dryer.name,
    subtitle: '${t('dry.receipt')} #${r.no} · ${dayText(r.receivedAt)}',
    rows: [
      '${t('dry.planter')}: ${p?.name ?? ''} (${p?.code ?? ''})',
      '${t('dry.greenKg')}: ${kgText(r.greenKg)}',
      '${t('dry.bags')}: ${r.bags}',
      if (r.quality != null && r.quality!.isNotEmpty)
        '${t('dry.quality')}: ${r.quality}',
      if (r.moisture != null) '${t('dry.moisture')}: ${kgText(r.moisture!)}',
      if (r.photos.isNotEmpty)
        '${t('dry.weighPhotos')}: ${r.photos.length} (${t('dry.seeInApp')})',
    ],
    total:
        '${t('dry.labour')}: ${kgText(r.greenKg)} × ₹${kgText(r.labourRate)} = ${inr(r.labour)}',
  );
}

/// Weighing-scale photos of a receipt; tap one to zoom.
class ReceiptPhotos extends StatelessWidget {
  const ReceiptPhotos({super.key, required this.receipt, this.size = 72});
  final DryerReceipt receipt;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photos = receipt.photos;
    if (photos.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: size,
      child: ListView.separated(
        key: Key('receipt-photos-${receipt.no}'),
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) => GestureDetector(
          key: Key('receipt-photo-${receipt.no}-$i'),
          onTap: () => PhotoViewerScreen.openImages(
            context,
            [for (final p in photos) ?lotImage(p)],
            index: i,
            title: '#${receipt.no}',
          ),
          child: LotPhotoView(photo: photos[i], size: size),
        ),
      ),
    );
  }
}
