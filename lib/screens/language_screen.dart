import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../state/app_state.dart';
import 'common/brand.dart';

/// Screen 1: pick one of the four languages. The app name is shown in all
/// four scripts; after a choice the next screen shows it in that language.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const CardamomHero(height: 190),
          Transform.translate(
            offset: const Offset(0, -46),
            child: Column(
              children: [
                const ElaLogo(size: 76),
                const SizedBox(height: 8),
                Text(
                  'ElaCare',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: brandGreen,
                  ),
                ),
                Text(
                  tr('app.farmManager', AppLang.en),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: brandGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${tr('chooseLanguage', AppLang.ml)} / ${tr('chooseLanguage', AppLang.en)}',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                for (final l in AppLang.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OutlinedButton(
                      key: Key('lang-${l.code}'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(64),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => app.setLanguage(l),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l.nativeName,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                appName(l),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: brandGreen,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(l.englishName, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
