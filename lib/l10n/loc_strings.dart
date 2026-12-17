import 'strings.dart';

/// Strings for map points: directions, sharing, "my location".

const Map<String, Map<AppLang, String>> locStrings = {
  'loc.directions': {
    AppLang.ml: 'വഴി',
    AppLang.ta: 'வழி',
    AppLang.hi: 'रास्ता',
    AppLang.en: 'Directions',
  },
  'loc.share': {
    AppLang.ml: 'സ്ഥലം അയയ്ക്കുക',
    AppLang.ta: 'இடத்தை பகிர்',
    AppLang.hi: 'लोकेशन भेजें',
    AppLang.en: 'Share location',
  },
  'loc.gps': {
    AppLang.ml: 'ഇപ്പോഴത്തെ സ്ഥലം (GPS)',
    AppLang.ta: 'தற்போதைய இடம் (GPS)',
    AppLang.hi: 'मेरी अभी की जगह (GPS)',
    AppLang.en: 'My current location (GPS)',
  },
  'loc.gpsFailed': {
    AppLang.ml: 'GPS സ്ഥലം കിട്ടിയില്ല. Location ഓൺ ആക്കി വീണ്ടും നോക്കുക, അല്ലെങ്കിൽ map-ൽ തൊടുക.',
    AppLang.ta: 'GPS இடம் கிடைக்கவில்லை. Location-ஐ இயக்கி மீண்டும் முயலவும் அல்லது வரைபடத்தில் தொடவும்.',
    AppLang.hi: 'GPS से जगह नहीं मिली। Location चालू करके फिर कोशिश करें या मैप पर टैप करें।',
    AppLang.en: 'Could not get a GPS fix. Turn location on and try again, or tap the map.',
  },
  'loc.my': {
    AppLang.ml: 'എന്റെ സ്ഥലം (map)',
    AppLang.ta: 'என் இடம் (வரைபடம்)',
    AppLang.hi: 'मेरी जगह (मैप)',
    AppLang.en: 'My location (map)',
  },
  'loc.mySub': {
    AppLang.ml: 'ഡീൽ / ബുക്കിംഗ് ഉള്ളവർക്ക് മാത്രം കാണിക്കും',
    AppLang.ta: 'ஒப்பந்தம் / முன்பதிவு உள்ளவர்களுக்கு மட்டும்',
    AppLang.hi: 'सिर्फ़ डील / बुकिंग वालों को दिखेगा',
    AppLang.en: 'Shown only to people you have a deal or booking with',
  },
  'loc.notSet': {
    AppLang.ml: 'ഇതുവരെ ഇട്ടിട്ടില്ല',
    AppLang.ta: 'இன்னும் குறிக்கவில்லை',
    AppLang.hi: 'अभी तय नहीं',
    AppLang.en: 'Not marked yet',
  },
  'loc.saved': {
    AppLang.ml: 'സ്ഥലം സേവ് ചെയ്തു',
    AppLang.ta: 'இடம் சேமிக்கப்பட்டது',
    AppLang.hi: 'जगह सेव हो गई',
    AppLang.en: 'Location saved',
  },
  'loc.markMap': {
    AppLang.ml: 'map-ൽ അടയാളപ്പെടുത്തുക',
    AppLang.ta: 'வரைபடத்தில் குறிக்கவும்',
    AppLang.hi: 'मैप पर चिह्नित करें',
    AppLang.en: 'Mark on map',
  },
  'loc.marked': {
    AppLang.ml: 'map-ൽ അടയാളപ്പെടുത്തി',
    AppLang.ta: 'வரைபடத்தில் குறிக்கப்பட்டது',
    AppLang.hi: 'मैप पर चिह्नित',
    AppLang.en: 'Marked on map',
  },
  'loc.km': {
    AppLang.ml: '{km} km അകലെ',
    AppLang.ta: '{km} கி.மீ தூரம்',
    AppLang.hi: '{km} km दूर',
    AppLang.en: '{km} km away',
  },
};
