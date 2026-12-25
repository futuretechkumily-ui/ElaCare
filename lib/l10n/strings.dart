import 'batch5_strings.dart';
import 'batch6_strings.dart';
import 'batch7_strings.dart';
import 'batch8_strings.dart';
import 'batch9_strings.dart';
import 'ai_compare_strings.dart';
import 'test_mode_strings.dart';
import 'pay_strings.dart';
import 'report_strings.dart';
import 'labour_strings.dart';
import 'lock_strings.dart';
import 'loc_strings.dart';
import 'help_strings.dart';
import 'history_strings.dart';
import 'dryer_strings.dart';
import 'media_strings.dart';
import 'photo_view_strings.dart';
import 'admin_strings.dart';
import 'ppc_strings.dart';
import 'call_strings.dart';
import 'account_strings.dart';
import 'plan_strings.dart';
import 'guide_edit_strings.dart';
import 'advisory_strings.dart';
import 'ai_strings.dart';
import 'diary_strings.dart';
import 'notify_strings.dart';
import 'offline_strings.dart';
import 'soil_strings.dart';
import 'group_strings.dart';
import 'guide_strings.dart';
import 'expert_strings.dart';
import 'auction_strings.dart';
import 'doctor_strings.dart';
import 'inputs_strings.dart';
import 'workforce_strings.dart';
import 'worksheet_strings.dart';
import 'market_strings.dart';

/// Simple string table for the four app languages.
/// Keys are English identifiers; values per language code.
/// Odia (or) and Bengali (bn) are for migrant workers: screens without
/// their own text fall back to Hindi, then English.
enum AppLang { ml, ta, hi, en, or, bn }

extension AppLangX on AppLang {
  String get code => name;

  /// Name of the language written in its own script.
  String get nativeName => switch (this) {
    AppLang.ml => 'മലയാളം',
    AppLang.ta => 'தமிழ்',
    AppLang.hi => 'हिन्दी',
    AppLang.en => 'English',
    AppLang.or => 'ଓଡ଼ିଆ',
    AppLang.bn => 'বাংলা',
  };

  String get englishName => switch (this) {
    AppLang.ml => 'Malayalam',
    AppLang.ta => 'Tamil',
    AppLang.hi => 'Hindi',
    AppLang.en => 'English',
    AppLang.or => 'Odia',
    AppLang.bn => 'Bengali',
  };

  /// Language to show when a text has no version in this one.
  AppLang get fallback => switch (this) {
    AppLang.or || AppLang.bn => AppLang.hi,
    _ => AppLang.en,
  };
}

/// Languages every text must have. Odia and Bengali are optional.
const coreLangs = {AppLang.ml, AppLang.ta, AppLang.hi, AppLang.en};

/// Picks [lang] from a per-language map, then its fallback, then English.
String pickLang(Map<AppLang, String> m, AppLang lang) =>
    m[lang] ??
    m[lang.fallback] ??
    m[AppLang.en] ??
    (m.isEmpty ? '' : m.values.first);

const Map<String, Map<AppLang, String>> _strings = {
  ...marketStrings,
  ...advisoryStrings,
  ...inputsStrings,
  ...doctorStrings,
  ...workforceStrings,
  ...auctionStrings,
  ...aiStrings,
  ...photoViewStrings,
  ...notifyStrings,
  ...offlineStrings,
  ...diaryStrings,
  ...soilStrings,
  ...groupStrings,
  ...guideStrings,
  ...expertStrings,
  ...worksheetStrings,
  ...historyStrings,
  ...adminStrings,
  ...ppcStrings,
  ...callStrings,
  ...accountStrings,
  ...planStrings,
  ...guideEditStrings,
  ...labourStrings,
  ...lockStrings,
  ...locStrings,
  ...helpStrings,
  ...dryerStrings,
  ...mediaStrings,
  ...batch5Strings,
  ...batch6Strings,
  ...batch7Strings,
  ...batch8Strings,
  ...batch9Strings,
  ...aiCompareStrings,
  ...testModeStrings,
  ...reportStrings,
  ...payStrings,
  'app.name': {
    AppLang.ml: 'ഏല-കെയർ',
    AppLang.ta: 'ஏல-கேர்',
    AppLang.hi: 'एला-केयर',
    AppLang.en: 'Ela-Care',
    AppLang.or: 'ଏଲା-କେୟାର',
    AppLang.bn: 'এলা-কেয়ার',
  },
  'app.farmManager': {
    AppLang.ml: 'ഫാം മാനേജർ',
    AppLang.ta: 'பண்ணை மேலாளர்',
    AppLang.hi: 'फ़ार्म मैनेजर',
    AppLang.en: 'Farm Manager',
    AppLang.or: 'ଫାର୍ମ ମ୍ୟାନେଜର',
    AppLang.bn: 'ফার্ম ম্যানেজার',
  },
  'app.for': {
    AppLang.ml: 'ഏലം കർഷകർക്കും ഏലക്ക വ്യാപാരികൾക്കും വളം-കീടനാശിനി കടകൾക്കും',
    AppLang.ta:
        'ஏலக்காய் விவசாயிகள், ஏல வியாபாரிகள், உரம்-பூச்சிமருந்து கடைகளுக்கு',
    AppLang.hi: 'इलायची किसानों, इलायची व्यापारियों और खाद-दवा दुकानों के लिए',
    AppLang.en: 'For cardamom growers, cardamom dealers and agri-input stores',
    AppLang.or: 'ଅଳେଇଚ ଚାଷୀ, ବ୍ୟବସାୟୀ ଓ କୃଷି ଦୋକାନ ପାଇଁ',
    AppLang.bn: 'এলাচ চাষি, ব্যবসায়ী ও কৃষি দোকানের জন্য',
  },
  'tagline': {
    AppLang.ml: 'ഏലം, കുരുമുളക് കർഷകർക്കായി',
    AppLang.ta: 'ஏலக்காய், மிளகு விவசாயிகளுக்காக',
    AppLang.hi: 'इलायची और काली मिर्च किसानों के लिए',
    AppLang.en: 'For cardamom and pepper growers',
    AppLang.or: 'ଅଳେଇଚ ଓ ଗୋଲମରିଚ ଚାଷୀଙ୍କ ପାଇଁ',
    AppLang.bn: 'এলাচ ও গোলমরিচ চাষিদের জন্য',
  },
  'chooseLanguage': {
    AppLang.ml: 'ഭാഷ തിരഞ്ഞെടുക്കുക',
    AppLang.ta: 'மொழியைத் தேர்ந்தெடுக்கவும்',
    AppLang.hi: 'भाषा चुनें',
    AppLang.en: 'Choose your language',
    AppLang.or: 'ଆପଣଙ୍କ ଭାଷା ବାଛନ୍ତୁ',
    AppLang.bn: 'আপনার ভাষা বেছে নিন',
  },
  'login': {
    AppLang.ml: 'ലോഗിൻ ചെയ്യുക',
    AppLang.ta: 'உள்நுழைக',
    AppLang.hi: 'लॉग इन करें',
    AppLang.en: 'Log in',
    AppLang.or: 'ଲଗଇନ୍',
    AppLang.bn: 'লগ ইন',
  },
  'mobileNumber': {
    AppLang.ml: 'മൊബൈൽ നമ്പർ',
    AppLang.ta: 'மொபைல் எண்',
    AppLang.hi: 'मोबाइल नंबर',
    AppLang.en: 'Mobile number',
    AppLang.or: 'ମୋବାଇଲ ନମ୍ବର',
    AppLang.bn: 'মোবাইল নম্বর',
  },
  'getOtp': {
    AppLang.ml: 'OTP നേടുക',
    AppLang.ta: 'OTP பெறுக',
    AppLang.hi: 'OTP भेजें',
    AppLang.en: 'Get OTP',
    AppLang.or: 'OTP ପାଆନ୍ତୁ',
    AppLang.bn: 'OTP নিন',
  },
  'enterOtp': {
    AppLang.ml: 'OTP നൽകുക',
    AppLang.ta: 'OTP ஐ உள்ளிடவும்',
    AppLang.hi: 'OTP डालें',
    AppLang.en: 'Enter OTP',
    AppLang.or: 'OTP ଲେଖନ୍ତୁ',
    AppLang.bn: 'OTP লিখুন',
  },
  'verify': {
    AppLang.ml: 'സ്ഥിരീകരിക്കുക',
    AppLang.ta: 'சரிபார்க்கவும்',
    AppLang.hi: 'पुष्टि करें',
    AppLang.en: 'Verify',
    AppLang.or: 'ଯାଞ୍ଚ କରନ୍ତୁ',
    AppLang.bn: 'যাচাই করুন',
  },
  'yourName': {
    AppLang.ml: 'നിങ്ങളുടെ പേര്',
    AppLang.ta: 'உங்கள் பெயர்',
    AppLang.hi: 'आपका नाम',
    AppLang.en: 'Your name',
    AppLang.or: 'ଆପଣଙ୍କ ନାମ',
    AppLang.bn: 'আপনার নাম',
  },
  'whoAreYou': {
    AppLang.ml: 'നിങ്ങൾ ആരാണ്?',
    AppLang.ta: 'நீங்கள் யார்?',
    AppLang.hi: 'आप कौन हैं?',
    AppLang.en: 'Who are you?',
    AppLang.or: 'ଆପଣ କିଏ?',
    AppLang.bn: 'আপনি কে?',
  },
  'continue': {
    AppLang.ml: 'തുടരുക',
    AppLang.ta: 'தொடரவும்',
    AppLang.hi: 'आगे बढ़ें',
    AppLang.en: 'Continue',
    AppLang.or: 'ଆଗକୁ',
    AppLang.bn: 'এগিয়ে যান',
  },
  'role.planter': {
    AppLang.ml: 'കർഷകൻ',
    AppLang.ta: 'விவசாயி',
    AppLang.hi: 'किसान',
    AppLang.en: 'Planter',
  },
  'role.planter.sub': {
    AppLang.ml: 'പ്ലാന്റർ / എസ്റ്റേറ്റ് ഉടമ',
    AppLang.ta: 'தோட்ட உரிமையாளர்',
    AppLang.hi: 'बागान मालिक',
    AppLang.en: 'Planter / estate owner',
  },
  'role.store_owner': {
    AppLang.ml: 'അഗ്രി സ്റ്റോർ',
    AppLang.ta: 'வேளாண் கடை',
    AppLang.hi: 'कृषि दुकान',
    AppLang.en: 'Agri store',
  },
  'role.store_owner.sub': {
    AppLang.ml: 'വളം / മരുന്ന് കട ഉടമ',
    AppLang.ta: 'உரம் / மருந்து கடை',
    AppLang.hi: 'खाद / दवा दुकान मालिक',
    AppLang.en: 'Agri-input store owner',
  },
  'role.buyer': {
    AppLang.ml: 'ഏലക്ക ബയ്യർ',
    AppLang.ta: 'ஏலக்காய் வாங்குபவர்',
    AppLang.hi: 'इलायची खरीदार',
    AppLang.en: 'Cardamom buyer',
  },
  'role.buyer.sub': {
    AppLang.ml: 'വ്യാപാരി / ബയ്യർ',
    AppLang.ta: 'வியாபாரி',
    AppLang.hi: 'व्यापारी',
    AppLang.en: 'Trader / buyer',
  },
  'role.worker': {
    AppLang.ml: 'ജീവനക്കാർ',
    AppLang.ta: 'பணியாளர்',
    AppLang.hi: 'कर्मचारी',
    AppLang.en: 'Employee',
    AppLang.or: 'କର୍ମଚାରୀ',
    AppLang.bn: 'কর্মী',
  },
  'role.worker.sub': {
    AppLang.ml: 'തോട്ടം തൊഴിലാളി',
    AppLang.ta: 'தோட்டத் தொழிலாளி',
    AppLang.hi: 'खेत मज़दूर',
    AppLang.en: 'Field worker',
    AppLang.or: 'ଶ୍ରମିକ / ଗୋଷ୍ଠୀ ମୁଖ୍ୟ',
    AppLang.bn: 'শ্রমিক / দলনেতা',
  },
  'role.dryer': {
    AppLang.ml: 'ഏലക്ക ഡ്രയർ',
    AppLang.ta: 'ஏலக்காய் உலர்த்தி',
    AppLang.hi: 'इलायची ड्रायर',
    AppLang.en: 'Cardamom dryer',
  },
  'role.dryer.sub': {
    AppLang.ml: 'ഏലക്ക ഉണക്കൽ യൂണിറ്റ്',
    AppLang.ta: 'ஏலக்காய் உலர்த்தும் அலகு',
    AppLang.hi: 'इलायची सुखाने की यूनिट',
    AppLang.en: 'Drying unit (service)',
  },
  'home': {
    AppLang.ml: 'ഹോം',
    AppLang.ta: 'முகப்பு',
    AppLang.hi: 'होम',
    AppLang.en: 'Home',
    AppLang.or: 'ମୂଳ ପୃଷ୍ଠା',
    AppLang.bn: 'হোম',
  },
  'logout': {
    AppLang.ml: 'ലോഗൗട്ട്',
    AppLang.ta: 'வெளியேறு',
    AppLang.hi: 'लॉग आउट',
    AppLang.en: 'Log out',
    AppLang.or: 'ଲଗ ଆଉଟ୍',
    AppLang.bn: 'লগ আউট',
  },
  'comingSoon': {
    AppLang.ml: 'ഉടൻ വരുന്നു',
    AppLang.ta: 'விரைவில்',
    AppLang.hi: 'जल्द आ रहा है',
    AppLang.en: 'Coming soon',
    AppLang.or: 'ଶୀଘ୍ର ଆସୁଛି',
    AppLang.bn: 'শীঘ্রই আসছে',
  },
  'demoOtpHint': {
    AppLang.ml: 'ഡെമോ മോഡ്: OTP 123456',
    AppLang.ta: 'டெமோ: OTP 123456',
    AppLang.hi: 'डेमो मोड: OTP 123456',
    AppLang.en: 'Demo mode: OTP is 123456',
    AppLang.or: 'ଡେମୋ: OTP 123456',
    AppLang.bn: 'ডেমো: OTP 123456',
  },
  'invalidPhone': {
    AppLang.ml: '10 അക്ക മൊബൈൽ നമ്പർ നൽകുക',
    AppLang.ta: '10 இலக்க எண்ணை உள்ளிடவும்',
    AppLang.hi: '10 अंकों का नंबर डालें',
    AppLang.en: 'Enter a 10-digit mobile number',
    AppLang.or: '10 ଅଙ୍କର ମୋବାଇଲ ନମ୍ବର ଦିଅନ୍ତୁ',
    AppLang.bn: '১০ অঙ্কের মোবাইল নম্বর দিন',
  },
  'login.changeNumber': {
    AppLang.ml: 'നമ്പർ മാറ്റുക',
    AppLang.ta: 'எண்ணை மாற்று',
    AppLang.hi: 'नंबर बदलें',
    AppLang.en: 'Change number',
    AppLang.or: 'ନମ୍ବର ବଦଳାନ୍ତୁ',
    AppLang.bn: 'নম্বর বদলান',
  },
  'login.resend': {
    AppLang.ml: 'OTP വീണ്ടും അയക്കുക',
    AppLang.ta: 'OTP மீண்டும் அனுப்பு',
    AppLang.hi: 'OTP फिर भेजें',
    AppLang.en: 'Resend OTP',
    AppLang.or: 'OTP ପୁଣି ପଠାନ୍ତୁ',
    AppLang.bn: 'আবার OTP পাঠান',
  },
  'login.resendIn': {
    AppLang.ml: '{s} സെക്കൻഡ് കഴിഞ്ഞ് വീണ്ടും അയക്കാം',
    AppLang.ta: '{s} விநாடிகளில் மீண்டும் அனுப்பலாம்',
    AppLang.hi: '{s} सेकंड बाद फिर भेज सकते हैं',
    AppLang.en: 'Resend in {s} s',
    AppLang.or: '{s} ସେକେଣ୍ଡ ପରେ ପୁଣି ପଠାଇପାରିବେ',
    AppLang.bn: '{s} সেকেন্ড পরে আবার পাঠাতে পারবেন',
  },
  'invalidOtp': {
    AppLang.ml: 'OTP തെറ്റാണ്',
    AppLang.ta: 'OTP தவறு',
    AppLang.hi: 'OTP गलत है',
    AppLang.en: 'Wrong OTP',
  },
};

/// Look up [key] in [lang], falling back to English, then the key itself.
String tr(String key, AppLang lang) {
  final m = _strings[key];
  if (m == null) return key;
  return m[lang] ?? m[lang.fallback] ?? m[AppLang.en] ?? key;
}

/// All keys, exposed for tests.
Iterable<String> get allStringKeys => _strings.keys;
Map<AppLang, String>? stringEntry(String key) => _strings[key];
