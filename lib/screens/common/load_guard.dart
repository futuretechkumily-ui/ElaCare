import 'package:material_ui/material_ui.dart';

import '../../diagnostics/crash_report.dart';

/// Keeps the last loading error of a screen so it can show [LoadError]
/// with a retry button instead of spinning for ever.
mixin LoadGuard<T extends StatefulWidget> on State<T> {
  Object? loadError;

  /// Runs [load]; on failure remembers the error and rebuilds.
  Future<void> guard(Future<void> Function() load) async {
    try {
      await load();
      if (mounted && loadError != null) setState(() => loadError = null);
    } catch (e, st) {
      debugPrint('load failed: $e');
      CrashReport.record(e, st, 'load ${widget.runtimeType}');
      if (mounted) setState(() => loadError = e);
    }
  }
}
