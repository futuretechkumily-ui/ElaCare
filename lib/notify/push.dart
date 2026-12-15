// The token API is deprecated in favour of installation-ID registration,
// but the token is what the FCM HTTP v1 send API documents and it still
// works; move when send-by-installation-ID is documented for servers.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';

/// Phone push notifications. The text of each push is written by the
/// `send-push` Edge Function from the same in-app notification row, so
/// the app only has to register the phone's token.
abstract class PushService {
  /// Called after login. [onMessage] runs when a push arrives while the
  /// app is open (the in-app bell should refresh).
  Future<void> start(Profile me, {void Function()? onMessage});

  /// Called before logout: this phone stops getting the user's pushes.
  Future<void> stop();
}

/// Demo builds and builds without Firebase settings.
class NoPushService implements PushService {
  int starts = 0;
  int stops = 0;
  @override
  Future<void> start(Profile me, {void Function()? onMessage}) async =>
      starts++;
  @override
  Future<void> stop() async => stops++;
}

/// Where phone tokens are kept (table `push_tokens`, migration 0018).
abstract class PushTokenStore {
  Future<void> save(String userId, String token, String platform);
  Future<void> remove(String token);
}

class SupabasePushTokenStore implements PushTokenStore {
  SupabasePushTokenStore(this._db);
  final SupabaseClient _db;

  @override
  Future<void> save(String userId, String token, String platform) => _db.rpc(
    'save_push_token',
    params: {'p_token': token, 'p_platform': platform},
  );

  @override
  Future<void> remove(String token) =>
      _db.from('push_tokens').delete().eq('token', token);
}

/// Firebase settings passed at build time, so no google-services.json
/// is needed:
///   --dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=...
///   --dart-define=FIREBASE_SENDER_ID=... --dart-define=FIREBASE_PROJECT_ID=...
class FirebaseSettings {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool get present =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      senderId.isNotEmpty &&
      projectId.isNotEmpty;

  static FirebaseOptions get options => const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
  );
}

class FirebasePushService implements PushService {
  FirebasePushService(this.tokens);
  final PushTokenStore tokens;
  String? _token;
  final _subs = <StreamSubscription<Object?>>[];

  @override
  Future<void> start(Profile me, {void Function()? onMessage}) async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: FirebaseSettings.options);
      }
      final fcm = FirebaseMessaging.instance;
      // Android 13+ shows the "Allow notifications?" prompt here.
      final perm = await fcm.requestPermission();
      if (perm.authorizationStatus == AuthorizationStatus.denied) return;
      _token = await fcm.getToken();
      if (_token != null) await tokens.save(me.id, _token!, 'android');
      await stop(keepToken: true);
      _subs
        ..add(
          fcm.onTokenRefresh.listen((t) async {
            _token = t;
            await tokens.save(me.id, t, 'android');
          }),
        )
        ..add(FirebaseMessaging.onMessage.listen((_) => onMessage?.call()));
    } catch (_) {
      // Push is optional: the in-app bell still works.
    }
  }

  @override
  Future<void> stop({bool keepToken = false}) async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    if (keepToken) return;
    final t = _token;
    _token = null;
    if (t != null) {
      try {
        await tokens.remove(t);
      } catch (_) {}
    }
  }
}
