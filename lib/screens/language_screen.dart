import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../state/app_state.dart';
import 'common/brand.dart';
import 'common/app_theme.dart';

/// Screen 1: pick one of the four languages, over the plantation photo.
/// Each button also shows the app name in that language.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: PhotoWelcome(
        brand: const BrandBlock(
          lang: AppLang.en,
          showAudience: false,
          onPhoto: true,
        ),
        sheet: [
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
                            color: context.ink(brandGreen),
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
          const PoweredBy(),
        ],
      ),
    );
  }
}
