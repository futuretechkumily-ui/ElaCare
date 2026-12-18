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
  'admin.importNow': {
    AppLang.ml: 'ലേല വില ഇപ്പോൾ എടുക്കുക',
    AppLang.ta: 'ஏல விலையை இப்போது எடு',
    AppLang.hi: 'नीलामी भाव अभी लाएँ',
    AppLang.en: 'Fetch auction prices now',
  },
  'admin.importNowSub': {
    AppLang.ml: 'Spices Board സൈറ്റിൽ നിന്ന് ഇന്നത്തെ വില ഉടനെ എടുക്കും. സാധാരണ ദിവസം 3 തവണ തനിയെ എടുക്കും (വൈകുന്നേരം 7, രാത്രി 10, രാവിലെ 9).',
    AppLang.ta: 'Spices Board தளத்திலிருந்து இன்றைய விலையை இப்போதே எடுக்கும். வழக்கமாக நாளுக்கு 3 முறை தானாக எடுக்கும் (மாலை 7, இரவு 10, காலை 9).',
    AppLang.hi: 'Spices Board साइट से आज का भाव तुरंत लाएगा। आम तौर पर दिन में 3 बार अपने-आप आता है (शाम 7, रात 10, सुबह 9)।',
    AppLang.en: 'Gets today\'s prices from the Spices Board site right away. It also runs by itself 3 times a day (7 PM, 10 PM, 9 AM).',
  },
  'admin.importStarted': {
    AppLang.ml:
        'വില എടുക്കാൻ തുടങ്ങി. ഒരു മിനിറ്റ് കഴിഞ്ഞ് ലേല വില സ്ക്രീൻ നോക്കുക.',
    AppLang.ta: 'விலை எடுக்கத் தொடங்கியது. ஒரு நிமிடம் கழித்து ஏல விலை திரையைப் பார்க்கவும்.',
    AppLang.hi: 'भाव लाना शुरू हुआ। एक मिनट बाद नीलामी भाव स्क्रीन देखें।',
    AppLang.en: 'Import started. Check the auction screen in a minute.',
  },
  'admin.importOff': {
    AppLang.ml: 'തനിയെ വില എടുക്കുന്ന സംവിധാനം (cron) സെറ്റ് ചെയ്തിട്ടില്ല. വില താഴെ കൈകൊണ്ട് ചേർക്കാം.',
    AppLang.ta: 'தானியங்கி விலை இறக்குமதி அமைக்கப்படவில்லை. கீழே கைமுறையாக சேர்க்கலாம்.',
    AppLang.hi: 'अपने-आप भाव लाने की व्यवस्था (cron) सेट नहीं है। नीचे हाथ से भाव डालें।',
    AppLang.en:
        'Automatic import (cron) is not set up. Enter the price by hand below.',
  },
};
