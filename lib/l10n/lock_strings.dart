import 'strings.dart';

/// App lock (PIN / fingerprint / screen lock).
const Map<String, Map<AppLang, String>> lockStrings = {
  'lock.setting': {
    AppLang.ml: 'ആപ്പ് ലോക്ക്',
    AppLang.ta: 'ஆப் பூட்டு',
    AppLang.hi: 'ऐप लॉक',
    AppLang.en: 'App lock',
  },
  'lock.settingSub': {
    AppLang.ml: 'ആപ്പ് തുറക്കുമ്പോൾ PIN അല്ലെങ്കിൽ ഫിംഗർപ്രിന്റ് ചോദിക്കും',
    AppLang.ta: 'ஆப் திறக்கும்போது PIN அல்லது கைரேகை கேட்கும்',
    AppLang.hi: 'ऐप खोलने पर PIN या फ़िंगरप्रिंट माँगेगा',
    AppLang.en: 'Ask for a PIN or fingerprint when the app opens',
  },
  'lock.title': {
    AppLang.ml: 'ആപ്പ് ലോക്ക് ആണ്',
    AppLang.ta: 'ஆப் பூட்டப்பட்டுள்ளது',
    AppLang.hi: 'ऐप लॉक है',
    AppLang.en: 'App is locked',
  },
  'lock.enterPin': {
    AppLang.ml: '4 അക്ക PIN നൽകുക',
    AppLang.ta: '4 இலக்க PIN உள்ளிடவும்',
    AppLang.hi: '4 अंकों का PIN डालें',
    AppLang.en: 'Enter your 4-digit PIN',
  },
  'lock.newPin': {
    AppLang.ml: 'പുതിയ 4 അക്ക PIN',
    AppLang.ta: 'புதிய 4 இலக்க PIN',
    AppLang.hi: 'नया 4 अंकों का PIN',
    AppLang.en: 'New 4-digit PIN',
  },
  'lock.repeatPin': {
    AppLang.ml: 'PIN വീണ്ടും നൽകുക',
    AppLang.ta: 'PIN மீண்டும் உள்ளிடவும்',
    AppLang.hi: 'PIN फिर से डालें',
    AppLang.en: 'Enter the PIN again',
  },
  'lock.mismatch': {
    AppLang.ml: 'രണ്ട് PIN-ഉം ഒന്നല്ല',
    AppLang.ta: 'இரண்டு PIN-களும் ஒன்றல்ல',
    AppLang.hi: 'दोनों PIN एक जैसे नहीं हैं',
    AppLang.en: 'The PINs do not match',
  },
  'lock.wrongPin': {
    AppLang.ml: 'PIN തെറ്റാണ്',
    AppLang.ta: 'PIN தவறு',
    AppLang.hi: 'PIN गलत है',
    AppLang.en: 'Wrong PIN',
  },
  'lock.useDevice': {
    AppLang.ml: 'ഫിംഗർപ്രിന്റ് / ഫോൺ സ്ക്രീൻ ലോക്ക് ഉപയോഗിക്കുക',
    AppLang.ta: 'கைரேகை / போன் திரைப் பூட்டைப் பயன்படுத்து',
    AppLang.hi: 'फ़िंगरप्रिंट / फ़ोन स्क्रीन लॉक इस्तेमाल करें',
    AppLang.en: 'Use fingerprint / phone screen lock',
  },
  'lock.unlock': {
    AppLang.ml: 'തുറക്കാൻ ഫിംഗർപ്രിന്റ് / സ്ക്രീൻ ലോക്ക്',
    AppLang.ta: 'திறக்க கைரேகை / திரைப் பூட்டு',
    AppLang.hi: 'खोलने के लिए फ़िंगरप्रिंट / स्क्रीन लॉक',
    AppLang.en: 'Unlock with fingerprint / screen lock',
  },
  'lock.forgot': {
    AppLang.ml: 'PIN മറന്നോ? ലോഗൗട്ട് ചെയ്ത് OTP വഴി കയറുക',
    AppLang.ta: 'PIN மறந்துவிட்டதா? வெளியேறி OTP மூலம் நுழையவும்',
    AppLang.hi: 'PIN भूल गए? लॉग आउट करके OTP से आएँ',
    AppLang.en: 'Forgot PIN? Log out and sign in with OTP',
  },
  'lock.forgotAsk': {
    AppLang.ml: 'ലോഗൗട്ട് ചെയ്യട്ടേ? ആപ്പ് ലോക്ക് ഓഫ് ആകും.',
    AppLang.ta: 'வெளியேறவா? ஆப் பூட்டு அணையும்.',
    AppLang.hi: 'लॉग आउट करें? ऐप लॉक बंद हो जाएगा।',
    AppLang.en: 'Log out? The app lock will be turned off.',
  },
  'lock.save': {
    AppLang.ml: 'ലോക്ക് ഓണാക്കുക',
    AppLang.ta: 'பூட்டை இயக்கு',
    AppLang.hi: 'लॉक चालू करें',
    AppLang.en: 'Turn on lock',
  },
};
