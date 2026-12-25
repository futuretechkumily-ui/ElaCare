import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../common/app_theme.dart';

import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../dryer/book.dart';
import '../../dryer/models.dart';
import '../../market/models.dart';
import '../../state/app_state.dart';
import '../../util/format.dart';
import '../common/call_buttons.dart';
import '../common/photo_viewer.dart';
import '../market/lot_widgets.dart';
import 'dryer_widgets.dart';

const _brown = Color(0xFF8B4C11);
const _cream = Color(0xFFF3EBDD);

String _time(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// The receipt as the planter sees it: drawn like a paper receipt, with
/// "Photo 1, 2, 3" tiles that open the weighing photos.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.book, required this.receipt});
  final DryerBook book;
  final DryerReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final r = receipt;
    final d = book.dryer;
    final p = book.planter(r.planterRef);
    Widget row(String label, String value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF555555)),
            ),
          ),
          const SizedBox(width: 8),
          // Large phone font sizes: the value wraps instead of overflowing.
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
    final photos = r.photos;
    return Container(
      key: Key('receipt-card-${r.no}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: _brown,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${d.name} · ${app.t('dry.cardTitle')}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (d.place.isNotEmpty) d.place,
                    if (d.phone != null && d.phone!.isNotEmpty)
                      '${app.t('dry.phone')} ${d.phone}',
                  ].join(' · '),
                  style: const TextStyle(
                    color: Color(0xFFF1E3D3),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${app.t('dry.receiptNo')} ${r.no}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${dayText(r.receivedAt)} · ${_time(r.receivedAt)}',
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
          const _Dashes(),
          const SizedBox(height: 4),
          row(app.t('dry.planterMl'), '${p?.name ?? ''} (${p?.code ?? ''})'),
          row(app.t('dry.greenWeight'), '${kgText(r.greenKg)} kg', bold: true),
          row(app.t('dry.bags'), '${r.bags}'),
          row(
            app.t('dry.moisture'),
            r.moisture == null ? '—' : kgText(r.moisture!),
          ),
          row(
            app.t('dry.dryingLabour'),
            '${kgText(r.greenKg)} kg × ₹${kgText(r.labourRate)}',
          ),
          const SizedBox(height: 4),
          Container(
            color: _cream,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    app.t('dry.labourTotal'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatInr(r.labour),
                  key: const Key('receipt-total'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          if (photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${app.t('dry.weighPhotos')} (${photos.length})'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < photos.length; i++)
                        GestureDetector(
                          key: Key('receipt-photo-${r.no}-$i'),
                          onTap: () => PhotoViewerScreen.openImages(
                            context,
                            [for (final x in photos) ?lotImage(x)],
                            index: i,
                            title: '${app.t('dry.photoN')} ${i + 1}',
                          ),
                          child: _PhotoTile(
                            photo: photos[i],
                            label: '${app.t('dry.photoN')} ${i + 1}',
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const _Dashes(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              '${app.t('dry.cardFooter')}\nPowered by FPGCI · Ela-Care',
              style: const TextStyle(fontSize: 12, color: Color(0xFF777777)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo, required this.label});
  final LotPhoto photo;
  final String label;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      width: 92,
      height: 70,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LotPhotoView(photo: photo, size: 92),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: const Color(0xCC1E5B3A),
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final n = (c.maxWidth / 8).floor();
      return Row(
        children: [
          for (var i = 0; i < n; i++)
            Container(
              width: 4,
              height: 1,
              margin: const EdgeInsets.only(right: 4),
              color: const Color(0xFFBBBBBB),
            ),
        ],
      );
    },
  );
}

/// Shares image files (receipt + photos). Tests replace it.
Future<void> Function(List<XFile> files, String text) shareImageFiles =
    (files, text) async {
      await SharePlus.instance.share(ShareParams(files: files, text: text));
    };

/// Turns the widget under [boundary] into PNG bytes.
Future<Uint8List> capturePng(GlobalKey boundary, {double ratio = 2}) async {
  final ro =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await ro.toImage(pixelRatio: ratio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

/// Draws "[label]" on a band at the top of a photo, so the planter knows
/// which is photo 1, 2, 3 in the chat. Returns PNG bytes.
Future<Uint8List> labelPhoto(Uint8List bytes, String label) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1280);
  final frame = await codec.getNextFrame();
  final img = frame.image;
  final w = img.width.toDouble();
  final band = (w / 9).clamp(48, 140).toDouble();
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  canvas.drawImage(img, Offset.zero, Paint());
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, band),
    Paint()..color = const Color(0xCC1E5B3A),
  );
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(textAlign: TextAlign.center, maxLines: 1),
        )
        ..pushStyle(
          ui.TextStyle(
            color: Colors.white,
            fontSize: band * 0.5,
            fontWeight: FontWeight.w700,
          ),
        )
        ..addText(label);
  final para = pb.build()..layout(ui.ParagraphConstraints(width: w));
  canvas.drawParagraph(para, Offset(0, (band - para.height) / 2));
  final out = await rec.endRecording().toImage(img.width, img.height);
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<Uint8List?> _photoBytes(LotPhoto p) async {
  if (p.bytes != null) return p.bytes;
  if (p.url == null) return null;
  final res = await http.get(Uri.parse(p.url!));
  return res.statusCode == 200 ? res.bodyBytes : null;
}

/// Shares the receipt picture and the labelled weighing photos.
Future<void> shareReceipt({
  required GlobalKey boundary,
  required DryerReceipt receipt,
  required String Function(String) t,
  required String caption,
}) async {
  final files = <XFile>[];
  final png = await capturePng(boundary);
  final dir = await getTemporaryDirectory();
  Future<XFile> save(String name, Uint8List b) async {
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(b);
    return XFile(f.path, mimeType: 'image/png');
  }

  files.add(await save('receipt_${receipt.no}.png', png));
  final n = receipt.photos.length;
  for (var i = 0; i < n; i++) {
    final b = await _photoBytes(receipt.photos[i]);
    if (b == null) continue;
    final labelled = await labelPhoto(b, '${t('dry.photoN')} ${i + 1} / $n');
    files.add(await save('receipt_${receipt.no}_photo_${i + 1}.png', labelled));
  }
  await shareImageFiles(files, caption);
}

/// Receipt card plus "send as receipt" and "send as text" buttons.
class ReceiptShare extends StatefulWidget {
  const ReceiptShare({super.key, required this.book, required this.receipt});
  final DryerBook book;
  final DryerReceipt receipt;

  @override
  State<ReceiptShare> createState() => _ReceiptShareState();
}

class _ReceiptShareState extends State<ReceiptShare> {
  final _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _send() async {
    final app = AppScope.of(context);
    setState(() => _busy = true);
    try {
      final p = widget.book.planter(widget.receipt.planterRef);
      await shareReceipt(
        boundary: _boundary,
        receipt: widget.receipt,
        t: app.t,
        caption:
            '${widget.book.dryer.name} · ${app.t('dry.receiptNo')} ${widget.receipt.no}'
            '${p == null ? '' : ' · ${p.name}'}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(app.t('error.generic'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final phone = widget.book.planter(widget.receipt.planterRef)?.phone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _boundary,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: LightPicture(
              child: ReceiptCard(book: widget.book, receipt: widget.receipt),
            ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          key: const Key('receipt-send'),
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xFF1F8F4E),
          ),
          onPressed: _busy ? null : _send,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.receipt_long_outlined),
          label: Text(app.t('dry.sendReceipt')),
        ),
        Text(
          app.t('dry.sendReceiptHint'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          key: const Key('share-wa-receipt'),
          onPressed: () => openLink(
            waText(phone, receiptText(widget.book, widget.receipt, app.t)),
          ),
          icon: const Icon(Icons.chat_outlined, size: 18),
          label: Text(app.t('dry.sendText')),
        ),
      ],
    );
  }
}
