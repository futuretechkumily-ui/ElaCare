// Renders the Ela-Care launcher and store icons from the code-drawn logo.
// Run: flutter test tool/icon/render_icon_test.dart
// Writes PNGs to build/icon/; tool/icon/make_icons.py resizes them into
// android/app/src/main/res and store/.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/screens/common/brand.dart';
import 'package:material_ui/material_ui.dart';

/// Full-bleed square (Play Store icon; Play rounds the corners itself) or a
/// transparent adaptive-icon foreground.
class _IconPainter extends CustomPainter {
  _IconPainter({required this.background, required this.podScale});
  final bool background;
  final double podScale;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    if (background) {
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E7A4C), brandGreen],
          ).createShader(Offset.zero & s),
      );
    }
    canvas.save();
    canvas.translate(w * 0.5, w * 0.53);
    canvas.rotate(-math.pi / 7);
    paintPod(canvas, w * 0.34 * podScale, w * 0.21 * podScale);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter old) => false;
}

Future<void> _save(CustomPainter p, String name) async {
  const size = 1024.0;
  final rec = ui.PictureRecorder();
  p.paint(Canvas(rec), const Size(size, size));
  final img = await rec.endRecording().toImage(1024, 1024);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  final f = File('build/icon/$name.png')..createSync(recursive: true);
  f.writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('render icons', (t) async {
    await t.runAsync(() async {
      await _save(_IconPainter(background: true, podScale: 0.95), 'full');
      // Adaptive foreground: keep the pod inside the 66/108 safe circle.
      await _save(_IconPainter(background: false, podScale: 0.6), 'foreground');
    });
  });
}
