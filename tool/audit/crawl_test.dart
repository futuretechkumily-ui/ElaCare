// Screen-by-screen audit of the whole app (demo mode, no backend).
//
// For every role it opens the home screen and taps every button, tile, chip
// and link it can see (scrolling down to find more), fills empty text fields
// with sample values, goes up to [maxDepth] screens/dialogs deep and comes
// back each time. Every Flutter error (overflow, build error, uncaught
// exception) is collected with the path of taps that led to it and printed at
// the end; the test fails if any were found.
//
// Run:   flutter test tool/audit/crawl_test.dart
// Narrow: --dart-define=CRAWL_ROLES=planter,buyer --dart-define=CRAWL_LANGS=ml
//         --dart-define=CRAWL_WIDTH=360 (logical px; default 360 x 780)
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/weather.dart';
import 'package:highrange_agri/app.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/screens/common/app_theme.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/workforce/speaker.dart';
import 'package:material_ui/material_ui.dart';

const _roles = String.fromEnvironment('CRAWL_ROLES');
const _langs = String.fromEnvironment('CRAWL_LANGS', defaultValue: 'ml,en');
const _width = int.fromEnvironment('CRAWL_WIDTH', defaultValue: 360);
const _height = int.fromEnvironment('CRAWL_HEIGHT', defaultValue: 780);
const _textScale = String.fromEnvironment(
  'CRAWL_TEXT_SCALE',
  defaultValue: '1.0',
);
const _simple = bool.fromEnvironment('CRAWL_SIMPLE');
const maxDepth = int.fromEnvironment('CRAWL_DEPTH', defaultValue: 4);
const _debug = String.fromEnvironment('CRAWL_DEBUG');
const maxTaps = int.fromEnvironment('CRAWL_MAX_TAPS', defaultValue: 2500);
// --dart-define=CRAWL_DARK=true runs the app in dark mode and checks that
// every text can be read on what is behind it (contrast ratio >= 3).
const _dark = bool.fromEnvironment('CRAWL_DARK');
const _contrast = bool.fromEnvironment('CRAWL_CONTRAST', defaultValue: _dark);

/// Keys or labels the crawler never taps: they end the session or switch
/// the whole app to another language or role.
const _skipKeys = [
  'logout',
  'delete-account',
  'delete-sure',
  'lang-',
  'account-language',
  'planter-view-switch',
  'account-tour', // replays the first-run tour over the home screen
];

class Routes extends NavigatorObserver {
  final stack = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      stack.add(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      stack.remove(route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      stack.remove(route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : stack.indexOf(oldRoute);
    if (newRoute == null) return;
    if (i >= 0) {
      stack[i] = newRoute;
    } else {
      stack.add(newRoute);
    }
  }
}

class _Weather implements WeatherSource {
  @override
  Future<Forecast> forecast(double lat, double lon) async {
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 7));
    return Forecast([
      for (var i = 0; i < 14 * 24; i++)
        WeatherHour(
          time: start.add(Duration(hours: i)),
          tempC: 18 + (i % 24) / 3,
          humidity: 70 + (i % 10).toDouble(),
          rainChance: (i * 7 % 100).toDouble(),
          rainMm: (i % 9 == 0) ? 4 : 0,
          windKmh: 6 + (i % 5).toDouble(),
        ),
    ]);
  }
}

class Problem {
  Problem(this.title, this.detail, this.path);
  final String title;
  final String detail;
  final String path;
}

bool _ignorable(Object e) {
  final s = e.toString();
  return e is MissingPluginException ||
      s.contains('NetworkImageLoadException') ||
      s.contains('HTTP request failed') ||
      s.contains('HttpException') ||
      s.contains('SocketException') ||
      s.contains('ClientException') ||
      s.contains('Connection') && s.contains('refused') ||
      s.contains('init() has not been implemented') ||
      s.contains('Failed host lookup');
}

void _mockPlatform() {
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  void on(String name, Object? Function(MethodCall c) f) =>
      m.setMockMethodCallHandler(MethodChannel(name), (c) async => f(c));
  on('plugins.flutter.io/url_launcher', (c) => true);
  on(
    'dev.fluttercommunity.plus/share',
    (c) => 'dev.fluttercommunity.plus/share/unavailable',
  );
  on('plugins.flutter.io/image_picker', (c) => null);
  on(
    'plugins.flutter.io/local_auth',
    (c) => c.method == 'getAvailableBiometrics' ? <String>[] : false,
  );
  on('plugins.flutter.io/path_provider', (c) => '/tmp');
  on('flutter_tts', (c) => 1);
  on('plugin.csdcorp.com/speech_to_text', (c) => false);
  on('flutter.baseflow.com/geolocator', (c) {
    switch (c.method) {
      case 'checkPermission':
      case 'requestPermission':
        return 3; // whileInUse
      case 'isLocationServiceEnabled':
        return true;
      case 'getCurrentPosition':
      case 'getLastKnownPosition':
        return {
          'latitude': 9.75,
          'longitude': 77.1,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'accuracy': 12.0,
          'altitude': 900.0,
          'altitude_accuracy': 5.0,
          'heading': 0.0,
          'heading_accuracy': 0.0,
          'speed': 0.0,
          'speed_accuracy': 0.0,
          'is_mocked': false,
        };
    }
    return null;
  });
}

class Crawler {
  Crawler(this.t, this.routes, this.where0, this.reset);
  final void Function() reset;
  final WidgetTester t;
  final Routes routes;
  final String where0;
  final problems = <Problem>[];
  final done = <String>{};
  final explored = <String, (String, int)>{}; // screen -> (owner path, depth)
  final screens = <String>{};
  int taps = 0;
  String _path = '';

  void report(Object e, StackTrace? s, [String? extra, String? full]) {
    if (_ignorable(e)) return;
    final where = <String>[
      ...(s?.toString() ?? '')
          .split('\n')
          .where((l) => l.contains('package:highrange_agri/')),
      ...(full ?? '')
          .split('\n')
          .where(
            (l) => l.contains('/elacare/lib/') || l.contains('highrange_agri/'),
          ),
    ].map((l) => l.trim()).toSet().take(4).join('\n');
    problems.add(
      Problem(
        e
            .toString()
            .split('\n')
            .take(2)
            .join(' | ')
            .replaceAll(RegExp(r'#[0-9a-f]{5}'), '#'),
        [?extra, where].join('\n'),
        '$where0: $_path',
      ),
    );
  }

  static final _keyLike = RegExp(r'^[a-z][a-zA-Z0-9]*(\.[a-zA-Z0-9_$]+)+$');
  final shownKeys = <String>{};

  /// A text that looks like a string key (e.g. "crop.cardamom") means a
  /// translation is missing.
  void scanTexts() {
    for (final e in find.byType(Text).evaluate()) {
      final d = (e.widget as Text).data;
      if (d == null || !_keyLike.hasMatch(d)) continue;
      if (RegExp(r'\.(in|com|org|html|jpg|png)$').hasMatch(d)) continue;
      if (shownKeys.add(d)) {
        problems.add(Problem('raw text key shown: $d', '', '$where0: $_path'));
      }
    }
  }

  final shownContrast = <String>{};

  static double _lum(Color c) {
    double ch(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  static double ratio(Color a, Color b) {
    final x = _lum(a), y = _lum(b);
    return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
  }

  /// What is painted behind [e], or null when it can't be told (a photo,
  /// a chip, a see-through layer over nothing).
  Color? backgroundOf(Element e) {
    final ups = <Widget>[];
    e.visitAncestorElements((a) {
      ups.add(a.widget);
      return true;
    });
    ThemeData themeAbove(int i) {
      for (var j = i; j < ups.length; j++) {
        final w = ups[j];
        if (w is Theme) return w.data;
      }
      return appTheme(_dark ? Brightness.dark : Brightness.light);
    }

    final layers = <Color>[];
    for (var i = 0; i < ups.length; i++) {
      final w = ups[i];
      Color? c;
      if (w is ColoredBox) {
        c = w.color;
      } else if (w is DecoratedBox) {
        final d = w.decoration;
        if (d is BoxDecoration) {
          if (d.image != null) return null;
          c = d.gradient?.colors.first ?? d.color;
        } else if (d is ShapeDecoration) {
          c = d.color;
        }
      } else if (w is Ink) {
        final d = w.decoration;
        if (d is BoxDecoration) c = d.color;
      } else if (w is Material) {
        if (w.type != MaterialType.transparency) {
          final th = themeAbove(i);
          c =
              w.color ??
              (w.type == MaterialType.card ? th.cardColor : th.canvasColor);
        }
      } else if (w is Scaffold) {
        c = w.backgroundColor ?? themeAbove(i).scaffoldBackgroundColor;
      } else if (w is RawChip || w is Image || w is Opacity) {
        return null;
      }
      if (c == null || c.a == 0) continue;
      layers.add(c);
      if (c.a >= 0.99) {
        var out = c;
        for (final l in layers.reversed.skip(1)) {
          out = Color.alphaBlend(l, out);
        }
        return out;
      }
    }
    return null;
  }

  /// The app's own widget that made [ro], as lib/file.dart:line.
  String whereMade(RenderObject ro) {
    try {
      final w = WidgetInspectorService.instance;
      w.selection.current = ro;
      final json = w.getSelectedSummaryWidget(null, 'contrast');
      // ignore: invalid_use_of_protected_member
      w.disposeGroup('contrast');
      final m = RegExp(r'"file":"[^"]*?/(lib/[^"]+)","line":(\d+)')
          .firstMatch(json);
      return m == null ? '' : '${m.group(1)}:${m.group(2)}';
    } catch (_) {
      return '';
    }
  }

  /// Texts that can't be read on their background.
  void scanContrast() {
    final top = routes.stack.isEmpty ? null : routes.stack.last;
    for (final e in find.byType(RichText).evaluate()) {
      final ro = e.renderObject;
      if (ro is! RenderParagraph || !ro.attached || !ro.hasSize) continue;
      if (top != null && routeOf(e) != top) continue;
      final colors = <Color>{};
      final words = StringBuffer();
      void walk(InlineSpan sp, Color? inherited) {
        final c = sp.style?.color ?? inherited;
        if (sp is TextSpan) {
          if ((sp.text ?? '').trim().isNotEmpty && c != null) {
            colors.add(c);
            words.write(sp.text);
          }
          for (final k in sp.children ?? const <InlineSpan>[]) {
            walk(k, c);
          }
        }
      }

      walk(ro.text, null);
      final text = words.toString().trim();
      if (text.isEmpty) continue;
      final bg = backgroundOf(e);
      if (bg == null) continue;
      for (final fg in colors) {
        if (fg.a < 0.5) continue; // hint / disabled
        final r = ratio(Color.alphaBlend(fg, bg), bg);
        if (r >= 3) continue;
        final short = text.length > 40 ? text.substring(0, 40) : text;
        final id = '$short|${fg.toARGB32()}|${bg.toARGB32()}';
        if (!shownContrast.add(id)) continue;
        problems.add(
          Problem(
            'low contrast ${r.toStringAsFixed(1)}: "$short" '
                '#${fg.toARGB32().toRadixString(16)} on '
                '#${bg.toARGB32().toRadixString(16)}',
            whereMade(ro),
            '$where0: $_path',
          ),
        );
      }
    }
  }

  Future<void> settle() async {
    for (var i = 0; i < 25; i++) {
      await t.pump(const Duration(milliseconds: 100));
      if (!t.binding.hasScheduledFrame) break;
    }
  }

  Route<dynamic>? routeOf(Element e) {
    try {
      return ModalRoute.of(e);
    } catch (_) {
      return null;
    }
  }

  static const _frameworkNames = {
    'DisplayFeatureSubScreen',
    'Dialog',
    'AlertDialog',
    'SimpleDialog',
    'BottomSheet',
    'PageView',
    'TabBarView',
    'ListView',
    'GridView',
    'CustomScrollView',
    'ScrollView',
    'DatePickerDialog',
    'TimePickerDialog',
  };

  String screenName(Route<dynamic> r) {
    String? type;
    String? title;
    final els = find
        .byWidgetPredicate((w) {
          final n = w.runtimeType.toString();
          return (n.endsWith('Screen') ||
                  n.endsWith('Home') ||
                  n.endsWith('Page') ||
                  n.endsWith('Dialog') ||
                  n.endsWith('Sheet') ||
                  n.endsWith('View') ||
                  n == 'Text') &&
              !_frameworkNames.contains(n);
        })
        .evaluate()
        .where((e) => routeOf(e) == r)
        .take(60);
    for (final e in els) {
      final w = e.widget;
      if (w is Text) {
        title ??= (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
      } else {
        type ??= w.runtimeType.toString();
      }
      if (type != null && title != null) break;
    }
    final kind = r is PageRoute
        ? 'page'
        : r.runtimeType.toString().split('<').first;
    if (r is PageRoute && type != null) return type;
    return '$kind ${type ?? ''} "${title ?? ''}"';
  }

  String? _keyOf(Element e) {
    String? k;
    var depth = 0;
    void visit(Element a) {
      if (k != null || depth > 14) return;
      final key = a.widget.key;
      if (key is ValueKey<String>) k = key.value;
    }

    visit(e);
    e.visitAncestorElements((a) {
      depth++;
      visit(a);
      return k == null && depth <= 14;
    });
    return k;
  }

  String _textOf(Element e) {
    final parts = <String>[];
    void walk(Element x) {
      if (parts.length >= 3) return;
      final w = x.widget;
      if (w is Text) {
        final d = w.data ?? w.textSpan?.toPlainText() ?? '';
        if (d.trim().isNotEmpty) parts.add(d.trim());
      } else if (w is Icon && w.icon != null) {
        parts.add('icon:${w.icon!.codePoint.toRadixString(16)}');
      } else if (w is Tooltip && (w.message ?? '').isNotEmpty) {
        parts.add('tip:${w.message}');
      }
      x.visitChildren(walk);
    }

    walk(e);
    final s = parts.join(' ').replaceAll('\n', ' ');
    return s.length > 48 ? s.substring(0, 48) : s;
  }

  bool _isBack(Element e) {
    var back = false;
    var depth = 0;
    e.visitAncestorElements((a) {
      depth++;
      final w = a.widget;
      if (w is BackButton || w is CloseButton || w is DrawerButton) {
        back = true;
      }
      return !back && depth < 6;
    });
    return back;
  }

  /// Tappable things in [r], in screen order, as (id, label, element).
  List<(String, String, Element)> candidates(Route<dynamic> r) {
    final out = <(String, String, Element)>[];
    final seen = <String, int>{};
    final els = find
        .byWidgetPredicate(
          (w) =>
              (w is InkResponse &&
                  (w.onTap != null || w.onLongPress != null)) ||
              (w is GestureDetector && w.onTap != null) ||
              (w is Checkbox && w.onChanged != null) ||
              (w is Switch && w.onChanged != null) ||
              false,
        )
        .evaluate()
        .toList();
    for (final e in els) {
      try {
        _consider(e, r, out, seen);
      } catch (_) {}
    }
    return out;
  }

  void _consider(
    Element e,
    Route<dynamic> r,
    List<(String, String, Element)> out,
    Map<String, int> seen,
  ) {
    {
      if (routeOf(e) != r) return;
      if (e.widget is GestureDetector) {
        // Skip the detector inside an InkWell / button.
        var inside = false;
        var d = 0;
        e.visitAncestorElements((a) {
          d++;
          if (a.widget is InkResponse) inside = true;
          return !inside && d < 10;
        });
        if (inside) return;
      }
      if (_isBack(e)) return;
      final ro = e.renderObject;
      if (ro is! RenderBox || !ro.attached || !ro.hasSize || ro.size.isEmpty) {
        return;
      }
      final key = _keyOf(e);
      final text = _textOf(e);
      final label =
          key ?? (text.isEmpty ? e.widget.runtimeType.toString() : text);
      if (_skipKeys.any((s) => label.contains(s))) return;
      final base = '${e.widget.runtimeType}|$label';
      final n = seen[base] = (seen[base] ?? 0) + 1;
      if (n > 2) return; // lists of alike items: two are enough
      out.add(('$base#$n', label, e));
    }
  }

  Future<void> fillFields(Route<dynamic> r) async {
    final fields = find
        .byType(EditableText)
        .evaluate()
        .where((e) => routeOf(e) == r)
        .toList();
    for (final e in fields.take(12)) {
      final w = e.widget as EditableText;
      if (w.controller.text.isNotEmpty || w.readOnly) continue;
      final type = w.keyboardType.index;
      final value = type == TextInputType.number.index
          ? '12'
          : type == TextInputType.phone.index
          ? '9876543210'
          : 'Test 12';
      try {
        final f = find.byElementPredicate((x) => identical(x, e));
        if (f.evaluate().isEmpty) continue;
        await t.ensureVisible(f);
        await t.enterText(f, value);
        await settle();
      } catch (err, s) {
        report(err, s, 'while typing in a field');
      }
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await settle();
  }

  Future<bool> tap(Element e) async {
    try {
      final f = find.byElementPredicate((x) => identical(x, e));
      if (f.evaluate().isEmpty) return false;
      await t.ensureVisible(f);
      await t.pump(const Duration(milliseconds: 50));
      if (f.evaluate().isEmpty) return false;
      await t.tap(f, warnIfMissed: false);
      taps++;
      await settle();
      scanTexts();
      if (_contrast) scanContrast();
      return true;
    } catch (err, s) {
      report(err, s, 'while tapping');
      return false;
    }
  }

  Future<void> popTo(Route<dynamic> r) async {
    var guard = 0;
    while (routes.stack.contains(r) && routes.stack.last != r && guard++ < 8) {
      final top = routes.stack.last;
      final nav = top.navigator;
      if (nav == null) break;
      nav.removeRoute(top);
      await settle();
    }
  }

  Future<bool> scrollDown(Route<dynamic> r) async {
    final scrollables = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .evaluate()
        .where((e) => routeOf(e) == r)
        .toList();
    for (final s in scrollables) {
      final st = (s as StatefulElement).state as ScrollableState;
      final pos = st.position;
      if (!pos.hasContentDimensions) continue;
      if (pos.pixels < pos.maxScrollExtent - 1) {
        pos.jumpTo(
          (pos.pixels + pos.viewportDimension * 0.8).clamp(
            0,
            pos.maxScrollExtent,
          ),
        );
        await settle();
        return true;
      }
    }
    return false;
  }

  /// Explores route [r]. Returns false if [r] was closed before every
  /// control in it was tried, so the caller can open it again.
  Future<bool> explore(Route<dynamic> r, String pathKey, int depth) async {
    final name = screenName(r);
    screens.add(name);
    final owner = explored[name];
    if (owner != null && owner.$1 != pathKey && owner.$2 <= depth) {
      return true; // explored elsewhere, at least as deep
    }
    explored[name] = (pathKey, depth);
    final fillKey = '$pathKey#filled';
    if (!done.contains(fillKey)) {
      done.add(fillKey);
      await fillFields(r);
      if (!routes.stack.contains(r)) return false;
    }
    var scrolls = 0;
    while (taps < maxTaps) {
      if (!routes.stack.contains(r)) return false;
      if (routes.stack.last != r) await popTo(r);
      final cands = candidates(r);
      final next = cands.where((c) => !done.contains('$pathKey>${c.$1}'));
      if (_debug.isNotEmpty && name.contains(_debug)) {
        // ignore: avoid_print
        print(
          'DEBUG $name d=$depth path=$pathKey\n  '
          '${cands.map((c) => '${done.contains('$pathKey>${c.$1}') ? 'x' : 'o'} ${c.$1}').join('\n  ')}',
        );
      }
      if (next.isEmpty) {
        if (scrolls < 12 && await scrollDown(r)) {
          scrolls++;
          continue;
        }
        return true;
      }
      final c = next.first;
      final id = '$pathKey>${c.$1}';
      done.add(id);
      final before = _path;
      _path = '$before > ${c.$2}';
      try {
        await _step(r, c, id, depth);
      } catch (e, s) {
        report(e, s, 'crawler step failed');
      }
      reset();
      _path = before;
      if (!routes.stack.contains(r)) return false;
      await popTo(r);
    }
    return true;
  }

  Future<void> _step(
    Route<dynamic> r,
    (String, String, Element) c,
    String id,
    int depth,
  ) async {
    {
      await tap(c.$3);
      if (!routes.stack.contains(r)) return;
      if (routes.stack.last != r && depth < maxDepth) {
        var complete = await explore(routes.stack.last, id, depth + 1);
        var reopen = 0;
        while (!complete && reopen < 8 && routes.stack.contains(r)) {
          reopen++;
          await popTo(r);
          final again = candidates(r).where((x) => x.$1 == c.$1).toList();
          if (again.isEmpty || !await tap(again.first.$3)) break;
          if (!routes.stack.contains(r)) return;
          if (routes.stack.last == r) break;
          complete = await explore(routes.stack.last, id, depth + 1);
        }
      }
    }
  }
}

void main() {
  final roles = _roles.isEmpty
      ? UserRole.values
      : [for (final n in _roles.split(',')) UserRole.values.byName(n.trim())];
  final langs = [
    for (final n in _langs.split(','))
      AppLang.values.firstWhere((l) => l.code == n.trim()),
  ];

  for (final lang in langs) {
    for (final role in roles) {
      testWidgets('crawl ${lang.code} ${role.name}', (t) async {
        _mockPlatform();
        t.view.physicalSize = Size(_width * 3.0, _height * 3.0);
        t.view.devicePixelRatio = 3;
        t.platformDispatcher.textScaleFactorTestValue = double.parse(
          _textScale,
        );
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        final routes = Routes();
        final me = Profile(
          id: 'me',
          name: 'Test',
          phone: '+919000000009',
          role: role,
          lang: lang.code,
        );
        final s =
            AppState(
                auth: DemoAuthService(),
                market: DemoMarketRepository(),
                isDemo: true,
                weather: _Weather(),
                speaker: SilentSpeaker(),
                simpleHome: _simple,
              )
              ..setLanguage(lang)
              ..setProfile(me);
        if (_dark) s.setThemeMode(ThemeMode.dark);
        final crawler = Crawler(t, routes, '${lang.code}/${role.name}', () {
          if (s.lang != lang) s.setLanguage(lang);
          if (s.profile?.role != role) s.setProfile(me);
        });
        final old = FlutterError.onError;
        FlutterError.onError = (d) => crawler.report(
          d.exception,
          d.stack,
          d.context?.toString(),
          d.toDiagnosticsNode(style: DiagnosticsTreeStyle.error).toStringDeep(),
        );
        // ignore: invalid_use_of_protected_member
        WidgetInspectorService.instance.addPubRootDirectories([
          '${Directory.current.path}/lib',
        ]);
        final finished = Completer<void>();
        runZonedGuarded(() async {
          try {
            await t.pumpWidget(HighRangeApp(state: s, observers: [routes]));
            await crawler.settle();
            await crawler.explore(routes.stack.first, role.name, 1);
            await t.pumpWidget(const SizedBox());
            await crawler.settle();
            finished.complete();
          } catch (e, st) {
            crawler.report(e, st, 'crawler stopped');
            finished.complete();
          }
        }, (e, st) => crawler.report(e, st, 'uncaught'));
        await finished.future;
        FlutterError.onError = old;
        final groups = <String, List<Problem>>{};
        for (final p in crawler.problems) {
          final loc = p.detail.split('\n').where((l) => l.contains('lib/'));
          groups
              .putIfAbsent(
                '${p.title}|${loc.isEmpty ? '' : loc.first}',
                () => [],
              )
              .add(p);
        }
        // ignore: avoid_print
        print(
          '${crawler.where0}: ${crawler.taps} taps, '
          '${crawler.screens.length} screens, '
          '${groups.length} distinct problems',
        );
        for (final g in groups.values) {
          final p = g.first;
          // ignore: avoid_print
          print(
            'PROBLEM x${g.length} ${p.path}\n  ${p.title}\n  '
            '${p.detail.replaceAll('\n', '\n  ')}',
          );
        }
        // ignore: avoid_print
        print(
          'SCREENS ${crawler.where0}: '
          '${(crawler.screens.toList()..sort()).join('; ')}',
        );
        expect(groups, isEmpty, reason: 'see PROBLEM lines above');
      }, timeout: const Timeout(Duration(minutes: 30)));
    }
  }
}
