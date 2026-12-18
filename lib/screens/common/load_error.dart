import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';

/// True when [e] looks like "no internet" rather than a server problem.
bool isNetworkError(Object e) {
  if (e is TimeoutException) {
    return true;
  }
  final s = e.toString().toLowerCase();
  return s.contains('socketexception') ||
      s.contains('failed host lookup') ||
      s.contains('network is unreachable') ||
      s.contains('connection refused') ||
      s.contains('connection closed') ||
      s.contains('clientexception') ||
      s.contains('timed out');
}

/// Shown in place of a list or page when loading failed: a plain message,
/// a "no internet" hint when that is the cause, and a retry button.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final offline = isNetworkError(error);
    return Center(
      child: Padding(
        key: const Key('load-error'),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              offline ? Icons.wifi_off : Icons.error_outline,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              app.t(offline ? 'err.offline' : 'err.load'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              app.t(offline ? 'err.offlineHint' : 'err.loadHint'),
              textAlign: TextAlign.center,
            ),
            if (!offline) ...[
              const SizedBox(height: 8),
              Text(
                _short(error),
                key: const Key('load-error-detail'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('load-retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(app.t('err.retry')),
            ),
          ],
        ),
      ),
    );
  }

  static String _short(Object e) {
    final s = e.toString().replaceAll('\n', ' ');
    return s.length > 160 ? '${s.substring(0, 160)}…' : s;
  }
}
