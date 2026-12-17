import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

const brandGreen = Color(0xFF1E5B3A);
const podGreen = Color(0xFF6DAA2C);
const podLight = Color(0xFFA8D45A);

/// App name in each language's own script.
String appName(AppLang l) => tr('app.name', l);

/// ElaCare logo: a green cardamom pod on a deep green rounded tile.
class ElaLogo extends StatelessWidget {
  const ElaLogo({super.key, this.size = 84, this.tile = true});
  final double size;

  /// Draw the rounded green tile behind the pod.
  final bool tile;

  /// The logo: one green cardamom pod (photo), on the green tile.
  static const asset = 'assets/images/logo_pod.png';

  @override
  Widget build(BuildContext context) {
    final pod = Image.asset(
      asset,
      height: size * (tile ? 0.8 : 0.96),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) =>
          CustomPaint(size: Size.square(size), painter: _LogoPainter(false)),
    );
    return SizedBox(
      width: size,
      height: size,
      child: tile
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.28),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2E7A4C), brandGreen],
                ),
              ),
              child: Center(child: pod),
            )
          : Center(child: pod),
    );
  }
}

/// Code-drawn pod, kept as a fallback if the logo image cannot load.
class _LogoPainter extends CustomPainter {
  _LogoPainter(this.tile);
  final bool tile;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    canvas.save();
    canvas.translate(w * 0.5, w * 0.53);
    canvas.rotate(-math.pi / 7);
    paintPod(canvas, w * (tile ? 0.34 : 0.46), w * (tile ? 0.21 : 0.29));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.tile != tile;
}

/// Draws one cardamom pod centred at the origin, long axis vertical.
/// [h] is the half length, [r] the half width.
void paintPod(Canvas canvas, double h, double r) {
  // Pod body: a plump oval with a slightly pointed tip.
  final body = Path()
    ..moveTo(0, -h)
    ..cubicTo(r * 1.15, -h * 0.85, r * 1.05, h * 0.75, 0, h)
    ..cubicTo(-r * 1.05, h * 0.75, -r * 1.15, -h * 0.85, 0, -h)
    ..close();
  final rect = Rect.fromCenter(
    center: Offset.zero,
    width: r * 2,
    height: h * 2,
  );
  canvas.drawPath(
    body,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.3),
        radius: 0.9,
        colors: [podLight, podGreen, Color(0xFF3F7A1C)],
        stops: [0, 0.55, 1],
      ).createShader(rect),
  );
  // Three long ridges.
  final ridge = Paint()
    ..color = const Color(0xFF3F7A1C).withValues(alpha: 0.55)
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * 0.09
    ..strokeCap = StrokeCap.round;
  for (final k in [-0.45, 0.0, 0.45]) {
    canvas.drawPath(
      Path()
        ..moveTo(r * k * 0.4, -h * 0.82)
        ..quadraticBezierTo(r * k * 1.5, 0, r * k * 0.4, h * 0.82),
      ridge,
    );
  }
  // Shine.
  canvas.drawPath(
    Path()
      ..moveTo(-r * 0.45, -h * 0.55)
      ..quadraticBezierTo(-r * 0.7, -h * 0.1, -r * 0.5, h * 0.25),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round,
  );
  // Stalk at the top and dried flower tip at the bottom.
  canvas.drawPath(
    Path()
      ..moveTo(0, -h * 0.97)
      ..quadraticBezierTo(r * 0.15, -h * 1.25, r * 0.45, -h * 1.38),
    Paint()
      ..color = const Color(0xFF7A8F3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawCircle(
    Offset(0, h * 1.02),
    r * 0.1,
    Paint()..color = const Color(0xFF8A6A3A),
  );
}

/// Illustrated header: misty High Range hills, shade trees, cardamom
/// clumps and a panicle of green capsules in front. Drawn in code so it
/// needs no image file; can be swapped for a real photo later.
class CardamomHero extends StatelessWidget {
  const CardamomHero({super.key, this.height = 230, this.child});
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(painter: _HeroPainter(), child: child),
  );
}

class _HeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Sky.
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDDEFD9), Color(0xFFF4F8EC)],
        ).createShader(Offset.zero & s),
    );
    // Sun glow.
    canvas.drawCircle(
      Offset(w * 0.8, h * 0.2),
      h * 0.12,
      Paint()..color = const Color(0xFFFFF3C4),
    );
    // Three hill layers, far to near.
    void hill(double base, double amp, double phase, Color c) {
      final p = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += w / 40) {
        final y =
            h * base -
            amp * h * (0.6 + 0.4 * math.sin(x / w * math.pi * 2.2 + phase)) -
            amp * h * 0.3 * math.sin(x / w * math.pi * 5 + phase * 2);
        p.lineTo(x, y);
      }
      p
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(p, Paint()..color = c);
    }

    hill(0.62, 0.22, 0.3, const Color(0xFFB9D7B0));
    hill(0.72, 0.18, 1.7, const Color(0xFF8DBE85));
    // Shade trees on the middle hill.
    final trunk = Paint()
      ..color = const Color(0xFF5B4A33)
      ..strokeWidth = w * 0.008;
    for (final t in [0.12, 0.34, 0.58, 0.9]) {
      final x = w * t, y = h * (0.5 + 0.05 * math.sin(t * 9));
      canvas.drawLine(Offset(x, y), Offset(x, y + h * 0.16), trunk);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: w * 0.13,
          height: h * 0.12,
        ),
        Paint()..color = const Color(0xFF4E8A4A),
      );
    }
    // Mist band.
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.55, w, h * 0.1),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.55, w, h * 0.1)),
    );
    hill(0.86, 0.1, 2.9, const Color(0xFF5E9E52));
    // Cardamom clumps: fans of long leaves.
    final rnd = math.Random(7);
    for (var i = 0; i < 9; i++) {
      final cx = w * (i + 0.5) / 9 + (rnd.nextDouble() - 0.5) * w * 0.04;
      final base = Offset(cx, h * (0.9 + rnd.nextDouble() * 0.04));
      for (var j = 0; j < 7; j++) {
        final a =
            -math.pi / 2 + (j - 3) * 0.24 + (rnd.nextDouble() - 0.5) * 0.1;
        final len = h * (0.2 + rnd.nextDouble() * 0.1);
        final tip = base + Offset(math.cos(a) * len, math.sin(a) * len);
        final mid =
            base + Offset(math.cos(a) * len * 0.5, math.sin(a) * len * 0.5);
        final n = Offset(-math.sin(a), math.cos(a)) * (w * 0.012);
        canvas.drawPath(
          Path()
            ..moveTo(base.dx, base.dy)
            ..quadraticBezierTo(mid.dx + n.dx, mid.dy + n.dy, tip.dx, tip.dy)
            ..quadraticBezierTo(mid.dx - n.dx, mid.dy - n.dy, base.dx, base.dy),
          Paint()
            ..color = j.isEven
                ? const Color(0xFF2F7A3A)
                : const Color(0xFF3E8F45),
        );
      }
    }
    // Foreground panicle with green capsules, bottom-left.
    final stem = Path()
      ..moveTo(-w * 0.02, h * 1.02)
      ..quadraticBezierTo(w * 0.12, h * 0.82, w * 0.3, h * 0.8);
    canvas.drawPath(
      stem,
      Paint()
        ..color = const Color(0xFF6E8F2E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.012
        ..strokeCap = StrokeCap.round,
    );
    final metric = stem.computeMetrics().first;
    for (var i = 1; i <= 6; i++) {
      final t = metric.getTangentForOffset(metric.length * i / 7)!;
      for (final side in [-1, 1]) {
        canvas.save();
        final off = Offset(-t.vector.dy, t.vector.dx) * (w * 0.03 * side);
        canvas.translate(t.position.dx + off.dx, t.position.dy + off.dy);
        canvas.rotate(math.atan2(off.dy, off.dx) + math.pi / 2 * -1 + math.pi);
        paintPod(canvas, w * 0.026, w * 0.017);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_HeroPainter old) => false;
}

/// Home photo (asset). Jinu's misty cardamom plantation at sunrise.
const homePhoto = 'assets/images/home_hero.jpg';

/// Logo, app name in [lang], "Farm Manager" and who the app is for.
/// [onPhoto] uses white text with a soft shadow, for use over the photo.
class BrandBlock extends StatelessWidget {
  const BrandBlock({
    super.key,
    required this.lang,
    this.showAudience = true,
    this.onPhoto = false,
  });
  final AppLang lang;
  final bool showAudience;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = onPhoto ? Colors.white : brandGreen;
    final shadow = onPhoto
        ? const [Shadow(color: Color(0xAA000000), blurRadius: 8)]
        : null;
    return Column(
      children: [
        const ElaLogo(size: 76),
        const SizedBox(height: 10),
        Text(
          appName(lang),
          key: const Key('brand-name'),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: fg,
            shadows: shadow,
          ),
        ),
        if (lang != AppLang.en)
          Text(
            appName(AppLang.en),
            style: theme.textTheme.titleSmall?.copyWith(
              color: fg.withValues(alpha: 0.85),
              letterSpacing: 1.2,
              shadows: shadow,
            ),
          ),
        const SizedBox(height: 6),
        Container(
          key: const Key('brand-tagline'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: onPhoto
                ? brandGreen.withValues(alpha: 0.85)
                : podGreen.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            tr('app.farmManager', lang),
            style: theme.textTheme.titleSmall?.copyWith(
              color: onPhoto ? Colors.white : brandGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (showAudience) ...[
          const SizedBox(height: 8),
          Text(
            tr('app.for', lang),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: onPhoto ? Colors.white : null,
              fontWeight: onPhoto ? FontWeight.w600 : null,
              shadows: shadow,
            ),
          ),
        ],
      ],
    );
  }
}

/// Full-screen plantation photo with the brand on top and a white sheet
/// below holding [sheet] (language buttons or the login form).
class PhotoWelcome extends StatelessWidget {
  const PhotoWelcome({super.key, required this.brand, required this.sheet});
  final Widget brand;
  final List<Widget> sheet;

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          homePhoto,
          key: const Key('home-photo'),
          fit: BoxFit.cover,
          alignment: const Alignment(0, 0.2),
          errorBuilder: (_, _, _) => const CardamomHero(),
        ),
        // Darken top and bottom a little so white text stays readable.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x66000000),
                Color(0x22000000),
                Color(0x00000000),
                Color(0x55000000),
              ],
              stops: [0, 0.3, 0.5, 1],
            ),
          ),
        ),
        ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top + 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: brand,
            ),
            SizedBox(height: h * 0.08),
            Container(
              constraints: BoxConstraints(minHeight: h * 0.45),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface
                    .withValues(alpha: 0.96),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: sheet,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Company behind the app, shown small on home screens.
const companyName = 'FPGCI Pvt Ltd';

/// Support and contact address (Jinu, 2026-12-16).
const supportEmail = 'fpgcipvtltd@gmail.com';

/// Public pages (GitHub Pages from the repo's docs/ folder).
const privacyUrl = 'https://futuretechkumily-ui.github.io/ElaCare/privacy.html';
const termsUrl = 'https://futuretechkumily-ui.github.io/ElaCare/terms.html';
const deleteAccountUrl =
    'https://futuretechkumily-ui.github.io/ElaCare/delete-account.html';

/// "Powered by FPGCI Pvt Ltd" and the support email. Tap copies the email.
class PoweredBy extends StatelessWidget {
  const PoweredBy({super.key, this.onPhoto = false});
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final color = onPhoto ? Colors.white70 : const Color(0xFF7A867C);
    final style = TextStyle(fontSize: 11, color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: InkWell(
        key: const Key('powered-by'),
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          await Clipboard.setData(const ClipboardData(text: supportEmail));
          if (!context.mounted) return;
          ScaffoldMessenger.maybeOf(context)
              ?.showSnackBar(const SnackBar(content: Text('$supportEmail ✓')));
        },
        child: Column(
          children: [
            Text('Powered by $companyName', style: style),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.mail_outline, size: 12, color: color),
                const SizedBox(width: 4),
                Text(supportEmail, style: style),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
