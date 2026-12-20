import 'package:material_ui/material_ui.dart';

import '../../diagnostics/crash_report.dart';
import 'load_error.dart';

/// Waits for [future]: a spinner while loading, [LoadError] with a retry
/// button when it fails, else [builder] with the value.
class FutureLoad<T> extends StatelessWidget {
  const FutureLoad({
    super.key,
    required this.future,
    required this.onRetry,
    required this.builder,
  });
  final Future<T> future;
  final VoidCallback onRetry;
  final Widget Function(BuildContext context, T value) builder;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snap) {
      if (snap.hasError) {
        CrashReport.record(snap.error!, snap.stackTrace, 'load $T');
        return LoadError(error: snap.error!, onRetry: onRetry);
      }
      if (snap.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      return builder(context, snap.data as T);
    },
  );
}
