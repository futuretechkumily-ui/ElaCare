import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:smart_auth/smart_auth.dart';

/// Reads the login code from the OTP SMS (Jinu, 2026-12-25).
///
/// Android's SMS User Consent API: when the SMS arrives the phone asks
/// "Allow ElaCare to read this message?" once, and the code is filled in.
/// No SMS permission is needed, and the DLT template stays as approved (the
/// SMS Retriever API would need the app's hash inside every SMS).
abstract class SmsCodeReader {
  /// The 6-digit code of the next SMS, or null (not Android, cancelled,
  /// timed out after 5 minutes, or no code in it).
  Future<String?> waitForCode();

  Future<void> cancel();
}

class NoSmsCodeReader implements SmsCodeReader {
  const NoSmsCodeReader();
  @override
  Future<String?> waitForCode() async => null;
  @override
  Future<void> cancel() async {}
}

class AndroidSmsCodeReader implements SmsCodeReader {
  @override
  Future<String?> waitForCode() async {
    try {
      final r = await SmartAuth.instance.getSmsWithUserConsentApi(
        matcher: r'\b\d{6}\b',
      );
      return r.hasData ? r.data?.code : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await SmartAuth.instance.removeUserConsentApiListener();
    } catch (_) {}
  }
}

/// The reader for this phone; tests put a fake here.
SmsCodeReader smsCodeReader = !kIsWeb && Platform.isAndroid
    ? AndroidSmsCodeReader()
    : const NoSmsCodeReader();
