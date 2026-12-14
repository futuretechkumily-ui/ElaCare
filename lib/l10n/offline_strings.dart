import 'strings.dart';

/// Strings for offline mode.
const Map<String, Map<AppLang, String>> offlineStrings = {
  'off.banner': {
    AppLang.ml: 'ഇന്റർനെറ്റ് ഇല്ല. {time}-ന് സേവ് ചെയ്ത വിവരങ്ങൾ കാണിക്കുന്നു',
    AppLang.ta: 'இணையம் இல்லை. {time}-க்கு சேமித்த தகவல்',
    AppLang.hi: 'इंटरनेट नहीं है। {time} पर सहेजी जानकारी दिख रही है',
    AppLang.en: 'No internet. Showing data saved at {time}',
  },
  'off.pending': {
    AppLang.ml: '{n} എണ്ണം നെറ്റ് വരുമ്പോൾ അയയ്ക്കും',
    AppLang.ta: 'இணையம் வந்ததும் {n} அனுப்பப்படும்',
    AppLang.hi: 'नेट आने पर {n} भेजे जाएँगे',
    AppLang.en: '{n} waiting to send when online',
  },
};
