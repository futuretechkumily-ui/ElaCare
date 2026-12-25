import '../l10n/strings.dart';

/// Text as it should be read aloud: short month names ("Dec", "ഡിസം.") and
/// dates like 25/12/2026 become full month names in [lang], so the phone
/// says "ഡിസംബർ" and not "ഡി ഇ സി" (Jinu, 2026-12-25).
String forSpeech(String text, AppLang lang) {
  String month(int m) => tr('month.$m', lang);
  var s = text;

  // 25/12/2026, 25-12-2026, 25.12.2026
  s = s.replaceAllMapped(RegExp(r'\b(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4})\b'), (
    m,
  ) {
    final mo = int.parse(m[2]!);
    final d = int.parse(m[1]!);
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return m[0]!;
    return '$d ${month(mo)} ${m[3]}';
  });

  // English short names, any case: Dec, DEC, Dec.
  const en = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'jun': 6, 'jul': 7, //
    'aug': 8, 'sep': 9, 'sept': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };
  s = s.replaceAllMapped(
    RegExp(
      r'\b(jan|feb|mar|apr|jun|jul|aug|sept|sep|oct|nov|dec)\b\.?',
      caseSensitive: false,
    ),
    (m) => month(en[m[1]!.toLowerCase()]!),
  );

  // Malayalam short names, when not part of a longer word.
  const ml = {
    'ജനു': 1, 'ഫെബ്ര': 2, 'ഫെബ്': 2, 'മാർ': 3, 'ഏപ്രി': 4, 'ഓഗ': 8, //
    'ആഗ': 8, 'സെപ്റ്റ': 9, 'സെപ്': 9, 'ഒക്ടോ': 10, 'നവം': 11, 'ഡിസം': 12,
  };
  final keys = ml.keys.toList()..sort((a, b) => b.length - a.length);
  s = s.replaceAllMapped(
    RegExp(
      '(?<![\\u0D00-\\u0D7F])(${keys.join('|')})(?![\\u0D00-\\u0D7F\\u200C\\u200D])\\.?',
    ),
    (m) => month(ml[m[1]!]!),
  );
  return s;
}
