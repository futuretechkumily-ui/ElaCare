import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../state/app_state.dart';
import '../../trust/trust.dart';
import '../../util/format.dart';
import '../common/future_load.dart';
import '../dryer/receipt_card.dart' show capturePng, shareImageFiles;
import '../market/lot_widgets.dart' show formatDate, formatKg;
import '../common/app_theme.dart';

const _amber = Color(0xFFB7791F);

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// "★ 4.5 (12)".
class StarsLine extends StatelessWidget {
  const StarsLine({super.key, required this.summary});
  final RatingSummary summary;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.star_rounded, size: 16, color: context.ink(_amber)),
      const SizedBox(width: 2),
      Text(
        '${summary.stars.toStringAsFixed(1)} (${summary.count})',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

/// Stars of one person (nothing while they have no ratings).
class RatingBadge extends StatefulWidget {
  const RatingBadge({super.key, required this.userId});
  final String userId;

  @override
  State<RatingBadge> createState() => _RatingBadgeState();
}

class _RatingBadgeState extends State<RatingBadge> {
  Future<Map<String, RatingSummary>>? _load;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= AppScope.of(context).trust
        .summaries([widget.userId])
        .catchError((_) => <String, RatingSummary>{});
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _load,
    builder: (context, snap) {
      final s = snap.data?[widget.userId];
      if (s == null || s.count == 0) return const SizedBox.shrink();
      return KeyedSubtree(
        key: Key('stars-${widget.userId}'),
        child: StarsLine(summary: s),
      );
    },
  );
}

/// Rate / complain (and, for B2B deals, the tax invoice) after real business.
class TrustActions extends StatelessWidget {
  const TrustActions({
    super.key,
    required this.context_,
    required this.ref,
    this.targetId,
    this.invoiceQuoteId,
  });

  /// What the business was (deal, booking, dryer).
  final TrustContext context_;

  /// Quote id, booking id or dryer id.
  final String ref;
  final String? targetId;

  /// Set for an accepted B2B deal: shows "Tax invoice".
  final String? invoiceQuoteId;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final id = '${context_.name}-$ref';
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        OutlinedButton.icon(
          key: Key('rate-$id'),
          icon: const Icon(Icons.star_outline, size: 18),
          label: Text(app.t('rate.button')),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => RateSheet(context_: context_, ref: ref),
          ),
        ),
        TextButton.icon(
          key: Key('report-$id'),
          icon: const Icon(Icons.flag_outlined, size: 18),
          label: Text(app.t('report.button')),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) =>
                ReportSheet(context_: context_, ref: ref, targetId: targetId),
          ),
        ),
        if (invoiceQuoteId != null)
          FilledButton.tonalIcon(
            key: Key('invoice-$invoiceQuoteId'),
            icon: const Icon(Icons.receipt_long_outlined, size: 18),
            label: Text(app.t('inv.button')),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => InvoiceScreen(quoteId: invoiceQuoteId!),
              ),
            ),
          ),
      ],
    );
  }
}

/// Five stars and an optional comment.
class RateSheet extends StatefulWidget {
  const RateSheet({super.key, required this.context_, required this.ref});
  final TrustContext context_;
  final String ref;

  @override
  State<RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<RateSheet> {
  int _stars = 0;
  final _comment = TextEditingController();
  bool _busy = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final app = AppScope.of(context);
    app.trust
        .myRating(app.profile!, widget.context_, widget.ref)
        .then((v) {
          if (mounted && v != null && _stars == 0) setState(() => _stars = v);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    if (_stars == 0) return;
    setState(() => _busy = true);
    try {
      await app.trust.rate(
        app.profile!,
        widget.context_,
        widget.ref,
        _stars,
        comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(app.t('rate.thanks'))));
    } on StateError catch (_) {
      if (mounted) _toast(context, app.t('rate.notAllowed'));
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            app.t('rate.title'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  key: Key('rate-star-$i'),
                  iconSize: 38,
                  icon: Icon(
                    i <= _stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: context.ink(_amber),
                  ),
                  onPressed: () => setState(() => _stars = i),
                ),
            ],
          ),
          TextField(
            key: const Key('rate-comment'),
            controller: _comment,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: app.t('rate.comment'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('rate-save'),
            onPressed: _busy || _stars == 0 ? null : _save,
            child: Text(app.t('rate.save')),
          ),
        ],
      ),
    );
  }
}

/// Complaint to the admin: a reason and a note.
class ReportSheet extends StatefulWidget {
  const ReportSheet({
    super.key,
    required this.context_,
    this.ref,
    this.targetId,
    this.reasons = reportReasons,
    this.labelPrefix = 'report.r.',
    this.titleKey = 'report.title',
    this.helpKey = 'report.help',
  });
  final TrustContext context_;
  final String? ref;
  final String? targetId;

  /// Reasons offered (a subset of [reportReasons]) and the string prefix
  /// for their labels; the AI answer flag uses its own wording.
  final List<String> reasons;
  final String labelPrefix;
  final String titleKey;
  final String helpKey;

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  String? _reason;
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final app = AppScope.of(context);
    if (_reason == null) return;
    setState(() => _busy = true);
    try {
      await app.trust.report(
        app.profile!,
        targetId: widget.targetId,
        context: widget.context_,
        ref: widget.ref,
        reason: _reason!,
        note: _note.text.trim(),
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(app.t('report.sent'))));
    } on StateError catch (e) {
      if (mounted) {
        _toast(
          context,
          app.t(e.message == 'report_limit' ? 'report.limit' : 'error.generic'),
        );
      }
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    // Scrolls when a large phone font or the keyboard leaves too little room.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            app.t(widget.titleKey),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(app.t(widget.helpKey)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final r in widget.reasons)
                ChoiceChip(
                  key: Key('report-$r'),
                  label: Text(app.t('${widget.labelPrefix}$r')),
                  selected: _reason == r,
                  onSelected: (_) => setState(() => _reason = r),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('report-note'),
            controller: _note,
            maxLines: 3,
            maxLength: 1000,
            decoration: InputDecoration(
              labelText: app.t('report.note'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('report-send'),
            onPressed: _busy || _reason == null ? null : _send,
            child: Text(app.t('report.send')),
          ),
        ],
      ),
    );
  }
}

/// GST tax invoice of a B2B deal as a picture card, ready to share.
class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key, required this.quoteId});
  final String quoteId;

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  Future<DealInvoice>? _load;
  final _card = GlobalKey();
  bool _sharing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    _load ??= app.trust.invoice(app.profile!, widget.quoteId);
  }

  Future<void> _share(DealInvoice inv) async {
    final app = AppScope.of(context);
    setState(() => _sharing = true);
    try {
      final png = await capturePng(_card);
      final dir = await getTemporaryDirectory();
      final safe = inv.number.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final f = File('${dir.path}/invoice_$safe.png');
      await f.writeAsBytes(png);
      await shareImageFiles([
        XFile(f.path, mimeType: 'image/png'),
      ], '${app.t('inv.title')} ${inv.number}');
    } catch (_) {
      if (mounted) _toast(context, app.t('error.generic'));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('inv.title'))),
      body: FutureLoad<DealInvoice>(
        future: _load!,
        onRetry: () {
          final next = app.trust.invoice(app.profile!, widget.quoteId);
          setState(() {
            _load = next;
          });
        },
        builder: (context, inv) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            RepaintBoundary(
              key: _card,
              child: LightPicture(child: InvoiceCard(invoice: inv)),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('invoice-share'),
              onPressed: _sharing ? null : () => _share(inv),
              icon: const Icon(Icons.share),
              label: Text(app.t('inv.share')),
            ),
            const SizedBox(height: 8),
            Text(
              app.t('inv.note'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// The invoice drawn as a white card (shared as a picture).
class InvoiceCard extends StatelessWidget {
  const InvoiceCard({super.key, required this.invoice});
  final DealInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final i = invoice;
    const bold = TextStyle(fontWeight: FontWeight.w700);
    Widget row(String a, String b, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(a, style: strong ? bold : null)),
          Text(b, style: strong ? bold : null),
        ],
      ),
    );
    Widget party(String title, String name, String gstin, [String? place]) =>
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.bodySmall),
              Text(name, style: bold),
              Text('GSTIN: $gstin'),
              if ((place ?? '').isNotEmpty) Text(place!),
            ],
          ),
        );
    return Container(
      key: const Key('invoice-card'),
      color: context.tint(Colors.white),
      padding: const EdgeInsets.all(16),
      child: DefaultTextStyle(
        style: TextStyle(color: context.ink(Colors.black87), fontSize: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              app.t('inv.heading'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            row('${app.t('inv.no')}: ${i.number}', formatDate(i.date)),
            const Divider(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                party(
                  app.t('inv.seller'),
                  i.sellerName,
                  i.sellerGstin,
                  i.sellerPlace,
                ),
                const SizedBox(width: 12),
                party(app.t('inv.buyer'), i.buyerName, i.buyerGstin),
              ],
            ),
            const Divider(),
            Text(
              '${app.t('inv.item')} (HSN ${i.hsn})'
              '${i.grade.isEmpty ? '' : ' · ${i.grade}'} · ${app.t('inv.lot')} ${i.lot}',
              style: bold,
            ),
            row(
              '${formatKg(i.kg)} × ${formatInr(i.rate)}',
              formatInr(i.taxable),
            ),
            row(app.t('inv.taxable'), formatInr(i.taxable)),
            if (i.interState)
              row('IGST 5%', formatInr(i.igst))
            else ...[
              row('CGST 2.5%', formatInr(i.cgst)),
              row('SGST 2.5%', formatInr(i.sgst)),
            ],
            const Divider(),
            row(app.t('inv.total'), formatInr(i.total), strong: true),
            const SizedBox(height: 10),
            Text(
              app.t('inv.footer'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: context.ink(Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
