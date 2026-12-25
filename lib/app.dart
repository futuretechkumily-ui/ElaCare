import 'l10n/strings.dart';

import 'package:material_ui/material_ui.dart';

import 'screens/common/app_theme.dart';
import 'screens/common/lock_screen.dart';
import 'screens/home/role_home.dart';
import 'screens/language_screen.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';

class HighRangeApp extends StatelessWidget {
  const HighRangeApp({
    super.key,
    required this.state,
    this.observers = const [],
  });
  final AppState state;

  /// Extra navigator observers (used by the screen-by-screen audit test).
  final List<NavigatorObserver> observers;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'Ela-Care',
          navigatorKey: state.navigatorKey,
          navigatorObservers: observers,
          scaffoldMessengerKey: state.messengerKey,
          debugShowCheckedModeBanner: false,
          locale: Locale(state.lang.code),
          supportedLocales: const [
            Locale('ml'),
            Locale('ta'),
            Locale('hi'),
            Locale('en'),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: appTheme(Brightness.light),
          darkTheme: appTheme(Brightness.dark),
          themeMode: state.themeMode,
          // Android 15+ draws apps under the system navigation bar. Keep
          // every screen above it, so the last button of a long form is
          // never hidden behind the back/home buttons.
          builder: (context, child) => ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              child: ListenableBuilder(
                listenable: state.lock,
                builder: (context, _) {
                  final locked = state.lock.locked && state.profile != null;
                  return Stack(
                    children: [
                      Offstage(offstage: locked, child: child),
                      if (locked)
                        Positioned.fill(
                          child: HeroControllerScope.none(
                            child: Navigator(
                              onGenerateRoute: (_) => MaterialPageRoute(
                                builder: (_) => const LockScreen(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          home: !state.hasChosenLanguage
              ? const LanguageScreen()
              : state.profile == null
              ? const LoginScreen()
              : const RoleHome(),
        ),
      ),
    );
  }
}
