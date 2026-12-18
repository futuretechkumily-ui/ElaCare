import 'strings.dart';

/// Texts added in batch 5 (19-12-2026): errors, retry, jobs, instructions,
/// lot auto close, daily sheet advances, dryer receipt card, simple home,
/// voice and family helper.
const Map<String, Map<AppLang, String>> batch5Strings = {
  'err.load': {
    AppLang.ml: 'ഇത് ലോഡ് ചെയ്യാൻ കഴിഞ്ഞില്ല',
    AppLang.ta: 'இதை ஏற்ற முடியவில்லை',
    AppLang.hi: 'यह लोड नहीं हो सका',
    AppLang.en: 'Could not load this',
  },
  'err.loadHint': {
    AppLang.ml: 'കുറച്ച് കഴിഞ്ഞ് വീണ്ടും ശ്രമിക്കുക. പ്രശ്നം തുടർന്നാൽ ഈ സ്ക്രീനിന്റെ ഫോട്ടോ സപ്പോർട്ടിന് അയയ്ക്കുക.',
    AppLang.ta: 'சிறிது நேரம் கழித்து மீண்டும் முயலவும். தொடர்ந்தால் இந்த திரையின் படத்தை உதவிக்கு அனுப்பவும்.',
    AppLang.hi: 'थोड़ी देर बाद फिर कोशिश करें। समस्या बनी रहे तो इस स्क्रीन की फ़ोटो सपोर्ट को भेजें।',
    AppLang.en: 'Try again in a moment. If it keeps happening, send a screenshot of this screen to support.',
  },
  'err.offline': {
    AppLang.ml: 'ഇന്റർനെറ്റ് ഇല്ല',
    AppLang.ta: 'இணையம் இல்லை',
    AppLang.hi: 'इंटरनेट नहीं है',
    AppLang.en: 'No internet',
  },
  'err.offlineHint': {
    AppLang.ml:
        'മൊബൈൽ ഡാറ്റയോ Wi-Fi-യോ ഓൺ ആണോ എന്ന് നോക്കി വീണ്ടും ശ്രമിക്കുക.',
    AppLang.ta: 'மொபைல் டேட்டா அல்லது Wi-Fi இயக்கத்தில் உள்ளதா என பார்த்து மீண்டும் முயலவும்.',
    AppLang.hi: 'मोबाइल डेटा या Wi-Fi चालू है या नहीं देखें और फिर कोशिश करें।',
    AppLang.en: 'Check that mobile data or Wi-Fi is on, then try again.',
  },
  'err.retry': {
    AppLang.ml: 'വീണ്ടും ശ്രമിക്കുക',
    AppLang.ta: 'மீண்டும் முயலவும்',
    AppLang.hi: 'फिर कोशिश करें',
    AppLang.en: 'Try again',
  },
};
