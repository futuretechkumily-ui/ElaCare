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
enum AppLang { ml, ta, hi, en }

extension AppLangX on AppLang {
  String get code => name;

  /// Name of the language written in its own script.
  String get nativeName => switch (this) {
    AppLang.ml => 'മലയാളം',
    AppLang.ta => 'தமிழ்',
    AppLang.hi => 'हिन्दी',
    AppLang.en => 'English',
  };

  String get englishName => switch (this) {
    AppLang.ml => 'Malayalam',
    AppLang.ta => 'Tamil',
    AppLang.hi => 'Hindi',
    AppLang.en => 'English',
  };
}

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
  ...adminStrings,
  ...ppcStrings,
  ...callStrings,
  ...accountStrings,
  ...planStrings,
  ...guideEditStrings,
  'app.name': {
    AppLang.ml: 'ഏല-കെയർ',
    AppLang.ta: 'ஏல-கேர்',
    AppLang.hi: 'एला-केयर',
    AppLang.en: 'Ela-Care',
  },
  'app.farmManager': {
    AppLang.ml: 'ഫാം മാനേജർ',
    AppLang.ta: 'பண்ணை மேலாளர்',
    AppLang.hi: 'फ़ार्म मैनेजर',
    AppLang.en: 'Farm Manager',
  },
  'app.for': {
    AppLang.ml: 'ഏലം കർഷകർക്കും ഏലക്ക വ്യാപാരികൾക്കും വളം-കീടനാശിനി കടകൾക്കും',
    AppLang.ta:
        'ஏலக்காய் விவசாயிகள், ஏல வியாபாரிகள், உரம்-பூச்சிமருந்து கடைகளுக்கு',
    AppLang.hi: 'इलायची किसानों, इलायची व्यापारियों और खाद-दवा दुकानों के लिए',
    AppLang.en: 'For cardamom growers, cardamom dealers and agri-input stores',
  },
  'tagline': {
    AppLang.ml: 'ഏലം, കുരുമുളക് കർഷകർക്കായി',
    AppLang.ta: 'ஏலக்காய், மிளகு விவசாயிகளுக்காக',
    AppLang.hi: 'इलायची और काली मिर्च किसानों के लिए',
    AppLang.en: 'For cardamom and pepper growers',
  },
  'chooseLanguage': {
    AppLang.ml: 'ഭാഷ തിരഞ്ഞെടുക്കുക',
    AppLang.ta: 'மொழியைத் தேர்ந்தெடுக்கவும்',
    AppLang.hi: 'भाषा चुनें',
    AppLang.en: 'Choose your language',
  },
  'login': {
    AppLang.ml: 'ലോഗിൻ ചെയ്യുക',
    AppLang.ta: 'உள்நுழைக',
    AppLang.hi: 'लॉग इन करें',
    AppLang.en: 'Log in',
  },
  'mobileNumber': {
    AppLang.ml: 'മൊബൈൽ നമ്പർ',
    AppLang.ta: 'மொபைல் எண்',
    AppLang.hi: 'मोबाइल नंबर',
    AppLang.en: 'Mobile number',
  },
  'getOtp': {
    AppLang.ml: 'OTP നേടുക',
    AppLang.ta: 'OTP பெறுக',
    AppLang.hi: 'OTP भेजें',
    AppLang.en: 'Get OTP',
  },
  'enterOtp': {
    AppLang.ml: 'OTP നൽകുക',
    AppLang.ta: 'OTP ஐ உள்ளிடவும்',
    AppLang.hi: 'OTP डालें',
    AppLang.en: 'Enter OTP',
  },
  'verify': {
    AppLang.ml: 'സ്ഥിരീകരിക്കുക',
    AppLang.ta: 'சரிபார்க்கவும்',
    AppLang.hi: 'पुष्टि करें',
    AppLang.en: 'Verify',
  },
  'yourName': {
    AppLang.ml: 'നിങ്ങളുടെ പേര്',
    AppLang.ta: 'உங்கள் பெயர்',
    AppLang.hi: 'आपका नाम',
    AppLang.en: 'Your name',
  },
  'whoAreYou': {
    AppLang.ml: 'നിങ്ങൾ ആരാണ്?',
    AppLang.ta: 'நீங்கள் யார்?',
    AppLang.hi: 'आप कौन हैं?',
    AppLang.en: 'Who are you?',
  },
  'continue': {
    AppLang.ml: 'തുടരുക',
    AppLang.ta: 'தொடரவும்',
    AppLang.hi: 'आगे बढ़ें',
    AppLang.en: 'Continue',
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
    AppLang.ml: 'ഏലം ബയ്യർ',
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
  },
  'role.worker.sub': {
    AppLang.ml: 'തോട്ടം തൊഴിലാളി',
    AppLang.ta: 'தோட்டத் தொழிலாளி',
    AppLang.hi: 'खेत मज़दूर',
    AppLang.en: 'Field worker',
  },
  'home': {
    AppLang.ml: 'ഹോം',
    AppLang.ta: 'முகப்பு',
    AppLang.hi: 'होम',
    AppLang.en: 'Home',
  },
  'logout': {
    AppLang.ml: 'ലോഗൗട്ട്',
    AppLang.ta: 'வெளியேறு',
    AppLang.hi: 'लॉग आउट',
    AppLang.en: 'Log out',
  },
  'comingSoon': {
    AppLang.ml: 'ഉടൻ വരുന്നു',
    AppLang.ta: 'விரைவில்',
    AppLang.hi: 'जल्द आ रहा है',
    AppLang.en: 'Coming soon',
  },
  'demoOtpHint': {
    AppLang.ml: 'ഡെമോ മോഡ്: OTP 123456',
    AppLang.ta: 'டெமோ: OTP 123456',
    AppLang.hi: 'डेमो मोड: OTP 123456',
    AppLang.en: 'Demo mode: OTP is 123456',
  },
  'invalidPhone': {
    AppLang.ml: '10 അക്ക മൊബൈൽ നമ്പർ നൽകുക',
    AppLang.ta: '10 இலக்க எண்ணை உள்ளிடவும்',
    AppLang.hi: '10 अंकों का नंबर डालें',
    AppLang.en: 'Enter a 10-digit mobile number',
  },
  'invalidOtp': {
    AppLang.ml: 'OTP തെറ്റാണ്',
    AppLang.ta: 'OTP தவறு',
    AppLang.hi: 'OTP गलत है',
    AppLang.en: 'Wrong OTP',
  },
};

/// Look up [key] in [lang], falling back to English, then the key itself.
String tr(String key, AppLang lang) =>
    _strings[key]?[lang] ?? _strings[key]?[AppLang.en] ?? key;

/// All keys, exposed for tests.
Iterable<String> get allStringKeys => _strings.keys;
Map<AppLang, String>? stringEntry(String key) => _strings[key];
