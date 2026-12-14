import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../state/app_state.dart';

/// Screen 1: pick one of the four languages.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  size: 44,
                  color: Color(0xFFE7F2C9),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ElaCare',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'ഏലകെയർ',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr('tagline', AppLang.ml),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 32),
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
                    minimumSize: const Size.fromHeight(60),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => app.setLanguage(l),
                  child: Row(
                    children: [
                      Text(
                        l.nativeName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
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
    );
  }
}
