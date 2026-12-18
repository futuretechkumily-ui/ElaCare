import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../notify/push.dart';

/// Sends app crashes and screen loading errors to Firebase Crashlytics.
///
/// Only active in builds that carry the Firebase settings (the release
/// workflow passes them). Demo builds and tests do nothing.
class CrashReport {
  CrashReport._();

  static bool _on = false;

  /// True once Crashlytics is ready.
  static bool get enabled => _on;

  /// Call once from main, after WidgetsFlutterBinding.ensureInitialized().
  static Future<void> init() async {
    if (!FirebaseSettings.present) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: FirebaseSettings.options);
      }
      final c = FirebaseCrashlytics.instance;
      await c.setCrashlyticsCollectionEnabled(!kDebugMode);
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        c.recordFlutterFatalError(details);
        previous?.call(details);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        c.recordError(error, stack, fatal: true);
        return true;
      };
      _on = true;
    } catch (e) {
      debugPrint('crash report off: $e');
    }
  }

  /// Records a non-fatal error, such as a screen that failed to load.
  static void record(Object error, [StackTrace? stack, String? where]) {
    if (!_on) return;
    unawaited(
      FirebaseCrashlytics.instance
          .recordError(error, stack, reason: where, fatal: false)
          .catchError((_) {}),
    );
  }

  /// Tags reports with the signed-in user id and role (no phone number).
  static void setUser(String? id, String? role) {
    if (!_on) return;
    final c = FirebaseCrashlytics.instance;
    unawaited(c.setUserIdentifier(id ?? '').catchError((_) {}));
    unawaited(c.setCustomKey('role', role ?? '').catchError((_) {}));
  }
}
