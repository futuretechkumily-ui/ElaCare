import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../market/market_repository.dart';
import '../services/auth_service.dart';

/// App-wide state: chosen language and the signed-in profile.
class AppState extends ChangeNotifier {
  AppState({required this.auth, required this.market, required this.isDemo});

  final AuthService auth;
  final MarketRepository market;
  final bool isDemo;

  AppLang? _lang;
  AppLang get lang => _lang ?? AppLang.ml;
  bool get hasChosenLanguage => _lang != null;

  Profile? _profile;
  Profile? get profile => _profile;

  String t(String key) => tr(key, lang);

  void setLanguage(AppLang l) {
    _lang = l;
    notifyListeners();
  }

  void setProfile(Profile? p) {
    _profile = p;
    notifyListeners();
  }

  Future<void> signOut() async {
    await auth.signOut();
    _profile = null;
    notifyListeners();
  }
}

/// Makes [AppState] available to every screen.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
