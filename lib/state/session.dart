import 'dart:convert';

import '../l10n/strings.dart';
import '../offline/offline.dart';
import '../services/auth_service.dart';
import 'app_state.dart';

/// Opens the app straight into the signed-in home when a login from an
/// earlier start is still on the phone: no OTP until the user logs out.
/// Without network the last known profile is used.
Future<void> restoreSession(AppState state, KeyValueStore store) async {
  final savedLang = await store.read('lang');
  final lang = AppLang.values.where((l) => l.code == savedLang).firstOrNull;
  if (lang != null) state.setLanguage(lang);

  if (state.auth.hasSession) {
    Profile? p;
    try {
      p = await state.auth.loadProfile().timeout(const Duration(seconds: 8));
    } on AccountBlockedException {
      p = null;
    } catch (_) {
      final saved = await store.read('profile');
      if (saved != null && saved.isNotEmpty) {
        try {
          p = Profile.fromJson(jsonDecode(saved) as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    if (p != null) {
      if (lang == null) {
        state.setLanguage(
          AppLang.values.where((l) => l.code == p!.lang).firstOrNull ??
              AppLang.ml,
        );
      }
      state.setProfile(p);
    }
  }

  // Keep the language and profile for the next start.
  String? lastLang, lastProfile;
  state.addListener(() {
    if (state.hasChosenLanguage && state.lang.code != lastLang) {
      lastLang = state.lang.code;
      store.write('lang', lastLang!);
    }
    final pj = state.profile == null ? '' : jsonEncode(state.profile!.toJson());
    if (pj != lastProfile) {
      lastProfile = pj;
      store.write('profile', pj);
    }
  });
}
