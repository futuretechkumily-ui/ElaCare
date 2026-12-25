import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// The app's light or dark theme.
ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = dark
      ? ColorScheme.fromSeed(seedColor: brandGreen, brightness: b)
      : ColorScheme.fromSeed(seedColor: brandGreen, primary: brandGreen);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? scheme.surface : const Color(0xFFF6F7F3),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: const OutlineInputBorder(),
      filled: true,
      fillColor: dark ? scheme.surfaceContainerHigh : Colors.white,
    ),
  );
}

/// Keeps a picture meant for sharing (receipt, report, pay slip) light in
/// dark mode: it is sent to people as an image.
class LightPicture extends StatelessWidget {
  const LightPicture({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: appTheme(Brightness.light),
    child: DefaultTextStyle(
      style: Theme.of(context).textTheme.bodyMedium!
          .copyWith(color: const Color(0xFF1B1B1B)),
      child: child,
    ),
  );
}

extension Tones on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// A pale background tint (cream, light green ...) that stays readable in
  /// dark mode: the same hue, dark.
  Color tint(Color light) {
    if (!isDark) return light;
    final h = HSLColor.fromColor(light);
    return h
        .withLightness(0.2)
        .withSaturation(h.saturation.clamp(0, 0.35).toDouble())
        .toColor();
  }

  /// A coloured text or icon colour (dark green, brown ...) made light in
  /// dark mode, same hue.
  Color ink(Color light) {
    if (!isDark) return light;
    final h = HSLColor.fromColor(light);
    return h.withLightness(h.lightness < 0.72 ? 0.72 : h.lightness).toColor();
  }
}
