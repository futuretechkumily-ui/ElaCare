// Generated from Jinu's help list (2026-12-18). Edit freely.
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../state/user_role.dart';

/// One step-by-step help guide. Video links are added by an admin
/// (help_videos table), per guide and language.
class HelpGuide {
  const HelpGuide({
    required this.id,
    required this.icon,
    required this.roles,
    required this.text,
  });
  final String id;
  final IconData icon;

  /// Roles that see this guide; empty = everyone.
  final Set<UserRole> roles;

  /// Title, short line and steps per language.
  final Map<AppLang, (String, String, List<String>)> text;

  (String, String, List<String>) of(AppLang lang) =>
      text[lang] ?? text[lang.fallback] ?? text[AppLang.en]!;

  bool forRole(UserRole r) => roles.isEmpty || roles.contains(r);
}

const helpGuides = <HelpGuide>[
  HelpGuide(
    id: 'start',
    icon: Icons.login,
    roles: {},
    text: {
      AppLang.ml: (
        'തുടക്കം',
        'ഫോൺ നമ്പർ ഉപയോഗിച്ച് login',
        [
          'ഭാഷയും നിങ്ങളുടെ റോളും തിരഞ്ഞെടുക്കുക.',
          '10 അക്ക മൊബൈൽ നമ്പർ ടൈപ്പ് ചെയ്ത് Send OTP അമർത്തുക.',
          'SMS-ൽ വരുന്ന 6 അക്ക കോഡ് ടൈപ്പ് ചെയ്യുക. Logout ചെയ്യുന്നതുവരെ വീണ്ടും ചോദിക്കില്ല.',
        ],
      ),
      AppLang.ta: (
        'தொடக்கம்',
        'தொலைபேசி எண்ணுடன் உள்நுழைக',
        [
          'மொழியையும் உங்கள் பங்கையும் தேர்வு செய்யவும்.',
          '10 இலக்க மொபைல் எண்ணை தட்டச்சு செய்து Send OTP அழுத்தவும்.',
          'SMS-இல் வரும் 6 இலக்க குறியீட்டை தட்டச்சு செய்யவும். வெளியேறும் வரை மீண்டும் கேட்காது.',
        ],
      ),
      AppLang.hi: (
        'शुरुआत',
        'फ़ोन नंबर से लॉगिन',
        [
          'अपनी भाषा और भूमिका चुनें।',
          '10 अंकों का मोबाइल नंबर लिखें और Send OTP दबाएँ।',
          'SMS में आया 6 अंकों का कोड लिखें। लॉगआउट करने तक दोबारा नहीं पूछेगा।',
        ],
      ),
      AppLang.en: (
        'Getting started',
        'Sign in with your phone number',
        [
          'Pick your language and your role.',
          'Type your 10-digit mobile number and tap Send OTP.',
          'Type the 6-digit code from the SMS. You stay signed in until you log out.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'lock',
    icon: Icons.lock,
    roles: {},
    text: {
      AppLang.ml: (
        'App lock',
        'PIN അല്ലെങ്കിൽ fingerprint',
        [
          'മുകളിലെ ആൾ ഐക്കൺ അമർത്തി Account തുറക്കുക.',
          'App lock ഓൺ ആക്കി 4 അക്ക PIN സെറ്റ് ചെയ്യുക.',
          'ഫോണിൽ fingerprint ഉണ്ടെങ്കിൽ അതും ടിക്ക് ചെയ്യുക.',
        ],
      ),
      AppLang.ta: (
        'App lock',
        'PIN அல்லது கைரேகை',
        [
          'மேலே உள்ள நபர் ஐகானை அழுத்தி Account திறக்கவும்.',
          'App lock-ஐ இயக்கி 4 இலக்க PIN அமைக்கவும்.',
          'போனில் கைரேகை இருந்தால் அதையும் தேர்வு செய்யவும்.',
        ],
      ),
      AppLang.hi: (
        'ऐप लॉक',
        'PIN या फ़िंगरप्रिंट',
        [
          'ऊपर व्यक्ति आइकन दबाकर Account खोलें।',
          'App lock चालू करें और 4 अंकों का PIN रखें।',
          'फ़ोन में फ़िंगरप्रिंट हो तो उसे भी चुनें।',
        ],
      ),
      AppLang.en: (
        'App lock',
        'PIN or fingerprint',
        [
          'Open Account (person icon at the top).',
          'Turn on App lock and set a 4-digit PIN.',
          'Tick fingerprint / screen lock if your phone has it.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'plan',
    icon: Icons.payment,
    roles: {
      UserRole.planter,
      UserRole.storeOwner,
      UserRole.buyer,
      UserRole.dryer,
    },
    text: {
      AppLang.ml: (
        'Plan & payment',
        'Free trial, വാർഷിക plan',
        [
          'മുകളിലെ Plan അമർത്തിയാൽ ബാക്കി ദിവസം കാണാം.',
          'UPI വഴി പണം അടയ്ക്കുക, QR scan ചെയ്യുക അല്ലെങ്കിൽ UPI ID copy ചെയ്യുക.',
          'UPI transaction ID ടൈപ്പ് ചെയ്യുക. Admin പരിശോധിച്ച് ഒരു വർഷം ചേർക്കും.',
        ],
      ),
      AppLang.ta: (
        'திட்டம் & கட்டணம்',
        'இலவச சோதனை, ஆண்டு திட்டம்',
        [
          'மேலே Plan அழுத்தி மீதமுள்ள நாட்களைப் பார்க்கவும்.',
          'UPI மூலம் செலுத்தவும், QR ஸ்கேன் செய்யவும் அல்லது UPI ID நகலெடுக்கவும்.',
          'UPI பரிவர்த்தனை ID-ஐ உள்ளிடவும். Admin சரிபார்த்து ஒரு ஆண்டு சேர்ப்பார்.',
        ],
      ),
      AppLang.hi: (
        'प्लान और भुगतान',
        'फ़्री ट्रायल, सालाना प्लान',
        [
          'ऊपर Plan दबाकर बचे दिन देखें।',
          'UPI से भुगतान करें, QR स्कैन करें या UPI ID कॉपी करें।',
          'UPI ट्रांज़ैक्शन ID लिखें। एडमिन जाँचकर एक साल जोड़ देगा।',
        ],
      ),
      AppLang.en: (
        'Plan & payment',
        'Free trial and yearly plan',
        [
          'Tap Plan at the top to see days left.',
          'Pay by UPI, scan the QR or copy the UPI ID.',
          'Type the UPI transaction ID. Admin checks it and adds one year.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'location',
    icon: Icons.location_on,
    roles: {
      UserRole.storeOwner,
      UserRole.buyer,
      UserRole.worker,
      UserRole.dryer,
    },
    text: {
      AppLang.ml: (
        'എന്റെ സ്ഥലം',
        'Map-ൽ സ്ഥലം അടയാളപ്പെടുത്തുക',
        [
          'Account തുറന്ന് \'എന്റെ സ്ഥലം (map)\' അമർത്തുക.',
          'GPS button അമർത്തുക, അല്ലെങ്കിൽ map-ൽ തൊട്ട് ഈ സ്ഥലം ഉപയോഗിക്കുക.',
          'ഡീൽ / ബുക്കിംഗ് ഉള്ളവർക്ക് \'വഴി\', \'സ്ഥലം അയയ്ക്കുക\' buttons കിട്ടും.',
        ],
      ),
      AppLang.ta: (
        'என் இடம்',
        'வரைபடத்தில் இடத்தைக் குறிக்கவும்',
        [
          'Account திறந்து \'என் இடம்\' அழுத்தவும்.',
          'GPS பொத்தானை அழுத்தவும் அல்லது வரைபடத்தில் தொட்டு இந்த இடத்தைப் பயன்படுத்தவும்.',
          'ஒப்பந்தம் / முன்பதிவு உள்ளவர்களுக்கு \'வழி\', \'பகிர்\' பொத்தான்கள் கிடைக்கும்.',
        ],
      ),
      AppLang.hi: (
        'मेरी जगह',
        'मैप पर अपनी जगह चिह्नित करें',
        [
          'Account खोलें और \'मेरी जगह (मैप)\' दबाएँ।',
          'GPS बटन दबाएँ या मैप पर टैप करके यह जगह चुनें।',
          'डील / बुकिंग वालों को \'रास्ता\' और \'भेजें\' बटन मिलते हैं।',
        ],
      ),
      AppLang.en: (
        'My location',
        'Mark your place on the map',
        [
          'Open Account and tap My location (map).',
          'Tap My current location (GPS) or tap the map, then Use this point.',
          'People with a deal or booking get Directions and Share buttons.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'sell',
    icon: Icons.sell,
    roles: {UserRole.planter},
    text: {
      AppLang.ml: (
        'ഏലക്ക വിൽക്കാം',
        'Lot ഇടുക, buyer quote നേടുക',
        [
          '\'ഏലക്ക വിൽക്കുക\' അമർത്തി പുതിയ lot തുടങ്ങുക.',
          'Size, kg, litre weight, ഈർപ്പം നൽകി നല്ല ഫോട്ടോകൾ ചേർക്കുക.',
          'Buyers quote അയയ്ക്കും. ഒന്ന് accept ചെയ്താൽ buyer-ന്റെ ഫോൺ കാണാം.',
        ],
      ),
      AppLang.ta: (
        'ஏலக்காய் விற்பனை',
        'லாட் போடுங்கள், விலை பெறுங்கள்',
        [
          '\'ஏலக்காய் விற்க\' அழுத்தி புதிய லாட் தொடங்கவும்.',
          'அளவு, கிலோ, லிட்டர் எடை, ஈரப்பதம் கொடுத்து தெளிவான படங்களைச் சேர்க்கவும்.',
          'வாங்குபவர்கள் விலை அனுப்புவார்கள். ஒன்றை ஏற்றால் அவரின் எண் தெரியும்.',
        ],
      ),
      AppLang.hi: (
        'इलायची बेचें',
        'लॉट डालें, खरीदार के भाव पाएँ',
        [
          '\'इलायची बेचें\' दबाकर नया लॉट बनाएँ।',
          'साइज़, किलो, लीटर वज़न, नमी भरें और साफ़ फ़ोटो जोड़ें।',
          'खरीदार भाव भेजेंगे। एक स्वीकार करें तो उसका नंबर दिखेगा।',
        ],
      ),
      AppLang.en: (
        'Sell cardamom',
        'Post a lot, get buyer quotes',
        [
          'Tap Sell cardamom, then New lot.',
          'Choose size, kg, litre weight and moisture; add clear photos.',
          'Buyers send quotes. Accept one to see the buyer\'s phone.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'doctor',
    icon: Icons.healing,
    roles: {UserRole.planter},
    text: {
      AppLang.ml: (
        'Crop doctor',
        'ലക്ഷണം, AI photo, advisor',
        [
          'Crop doctor തുറന്ന് കാണുന്ന ലക്ഷണം തിരഞ്ഞെടുക്കുക, അല്ലെങ്കിൽ ഫോട്ടോ എടുക്കുക.',
          'AI photo check സാധ്യതയുള്ള രോഗങ്ങൾ പറയും; ചോദിച്ചാൽ കൂടുതൽ ഫോട്ടോ ചേർക്കുക.',
          'ഉറപ്പില്ലെങ്കിൽ advisor-നോട് ചോദിക്കുക.',
          '\'ഏലം ഹിസ്റ്ററി\' തുറന്ന് ഒരു ചെടിയുടെ ഫോട്ടോ, മരുന്ന്, വളം എന്നിവ സൂക്ഷിക്കുക; അന്നും ഇന്നും താരതമ്യം ചെയ്യുക.',
        ],
      ),
      AppLang.ta: (
        'பயிர் மருத்துவர்',
        'அறிகுறி, AI படம், ஆலோசகர்',
        [
          'பயிர் மருத்துவர் திறந்து அறிகுறியைத் தேர்வு செய்யவும் அல்லது படம் எடுக்கவும்.',
          'AI படச் சோதனை வாய்ப்புள்ள நோய்களைக் காட்டும்; கேட்டால் மேலும் படங்கள் சேர்க்கவும்.',
          'சந்தேகம் இருந்தால் ஆலோசகரிடம் கேளுங்கள்.',
          '\'ஏலச்செடி வரலாறு\' திறந்து ஒரு செடியின் படங்கள், மருந்து, உரம் ஆகியவற்றைச் சேமித்து, அன்றும் இன்றும் ஒப்பிடுங்கள்.',
        ],
      ),
      AppLang.hi: (
        'फ़सल डॉक्टर',
        'लक्षण, AI फ़ोटो, सलाहकार',
        [
          'फ़सल डॉक्टर खोलें और लक्षण चुनें या फ़ोटो लें।',
          'AI फ़ोटो जाँच संभावित रोग बताएगी; माँगे तो और फ़ोटो दें।',
          'पक्का न हो तो सलाहकार से पूछें।',
          '\'इलायची का इतिहास\' खोलकर एक पौधे की फ़ोटो, दवा और खाद रखें; तब और अब की तुलना करें।',
        ],
      ),
      AppLang.en: (
        'Crop doctor',
        'Symptoms, AI photo check, advisor',
        [
          'Open Crop doctor and pick what you see, or take a photo.',
          'AI photo check gives likely problems; add more photos if asked.',
          'Ask an advisor if you are not sure.',
          'Open Cardamom history to keep photos, sprays and fertiliser of one plant, and compare then and now.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'myAdvisor',
    icon: Icons.support_agent,
    roles: {UserRole.planter},
    text: {
      AppLang.ml: (
        'എന്റെ അഡ്വൈസർ',
        'സ്ഥിരം അഡ്വൈസർ, നിർദ്ദേശങ്ങൾ',
        [
          'Crop doctor തുറന്ന് \'എന്റെ അഡ്വൈസർ\' അമർത്തി ഒരാളെ തിരഞ്ഞെടുക്കുക. എല്ലാ കൃഷിസ്ഥലവും അല്ലെങ്കിൽ ചിലത് മാത്രം കാണിക്കാം.',
          'അഡ്വൈസർ സമ്മതിച്ചാൽ നിങ്ങളുടെ ഹിസ്റ്ററിയും മണ്ണ് പരിശോധനയും നോക്കി നിർദ്ദേശം അയയ്ക്കും.',
          'നിർദ്ദേശം തുറന്ന് \'ചെയ്തു\' അമർത്തിയാൽ അത് ഹിസ്റ്ററിയിൽ ചേർക്കാം. സംശയം ഉണ്ടെങ്കിൽ അവിടെ തന്നെ ചോദിക്കുക.',
          'എപ്പോൾ വേണമെങ്കിലും \'നിർത്തുക\' അമർത്താം; പിന്നെ അഡ്വൈസർക്ക് ഒന്നും കാണാൻ കഴിയില്ല.',
        ],
      ),
      AppLang.ta: (
        'என் ஆலோசகர்',
        'நிரந்தர ஆலோசகர், பரிந்துரைகள்',
        [
          'பயிர் மருத்துவர் திறந்து \'என் ஆலோசகர்\' அழுத்தி ஒருவரைத் தேர்வு செய்யவும். எல்லா தோட்டங்களையும் அல்லது சிலவற்றை மட்டும் காட்டலாம்.',
          'ஆலோசகர் ஏற்றதும் உங்கள் வரலாறும் மண் பரிசோதனையும் பார்த்து பரிந்துரை அனுப்புவார்.',
          'பரிந்துரையைத் திறந்து \'செய்துவிட்டேன்\' அழுத்தினால் அதை வரலாற்றில் சேர்க்கலாம். சந்தேகம் இருந்தால் அங்கேயே கேளுங்கள்.',
          'எப்போது வேண்டுமானாலும் \'நிறுத்து\' அழுத்தலாம்; பிறகு ஆலோசகரால் எதையும் பார்க்க முடியாது.',
        ],
      ),
      AppLang.hi: (
        'मेरा सलाहकार',
        'स्थायी सलाहकार, सुझाव',
        [
          'फ़सल डॉक्टर खोलकर \'मेरा सलाहकार\' दबाएँ और एक को चुनें। सभी खेत या सिर्फ़ कुछ दिखा सकते हैं।',
          'सलाहकार के मानने पर वह आपका इतिहास और मिट्टी जाँच देखकर सुझाव भेजेगा।',
          'सुझाव खोलकर \'कर दिया\' दबाएँ तो वह इतिहास में जुड़ सकता है। सवाल हो तो वहीं पूछें।',
          'कभी भी \'बंद करें\' दबा सकते हैं; फिर सलाहकार को कुछ नहीं दिखेगा।',
        ],
      ),
      AppLang.en: (
        'My advisor',
        'One permanent advisor, suggestions',
        [
          'Open Crop doctor, tap My advisor and choose one. Show all farms or only some.',
          'Once the advisor accepts, they read your history and soil tests and send suggestions.',
          'Open a suggestion and tap Done to add it to your history. Ask there if you are not sure.',
          'Tap Stop at any time; the advisor then sees nothing.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'farm',
    icon: Icons.map,
    roles: {UserRole.planter},
    text: {
      AppLang.ml: (
        'എന്റെ തോട്ടം',
        'Map-ൽ തോട്ടം, daily sheet',
        [
          '\'എന്റെ തോട്ടം\' തുറന്ന് ഓരോ തോട്ടവും map-ൽ അടയാളപ്പെടുത്തുക.',
          'Daily sheet-ൽ ഹാജർ, ഏലക്ക എടുത്ത kg, സ്പ്രേ എഴുതുക.',
          'സ്പ്രേ തീയതി അനുസരിച്ച് പറിക്കാവുന്ന ദിവസം ഓർമ്മിപ്പിക്കും.',
        ],
      ),
      AppLang.ta: (
        'என் தோட்டம்',
        'வரைபடத்தில் தோட்டம், தினசரி தாள்',
        [
          '\'என் தோட்டம்\' திறந்து ஒவ்வொரு தோட்டத்தையும் வரைபடத்தில் குறிக்கவும்.',
          'தினசரி தாளில் வருகை, பறித்த கிலோ, தெளிப்பு எழுதவும்.',
          'தெளிப்பு தேதியின்படி பறிக்க பாதுகாப்பான நாள் நினைவூட்டப்படும்.',
        ],
      ),
      AppLang.hi: (
        'मेरा बाग़',
        'मैप पर बाग़, रोज़ की शीट',
        [
          '\'मेरा बाग़\' खोलें और हर बाग़ मैप पर चिह्नित करें।',
          'रोज़ की शीट में हाज़िरी, तुड़ाई किलो और छिड़काव लिखें।',
          'छिड़काव की तारीख से तुड़ाई का सुरक्षित दिन याद दिलाया जाएगा।',
        ],
      ),
      AppLang.en: (
        'My farm',
        'Farms on the map, daily sheet',
        [
          'Open My farm and tap Pick on map for each farm.',
          'Use the daily sheet for attendance, picking kg and sprays.',
          'The spray date sets the safe-to-pick reminder.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'inputs',
    icon: Icons.storefront,
    roles: {UserRole.planter},
    text: {
      AppLang.ml: (
        'വളം / മരുന്ന് വാങ്ങാം',
        'കട വില താരതമ്യം, ബുക്കിംഗ്',
        [
          'Inputs തുറന്ന് മരുന്നിന്റെയോ ഉൽപ്പന്നത്തിന്റെയോ പേര് തിരയുക.',
          'കുറഞ്ഞ വില / അടുത്ത കട ക്രമത്തിൽ നോക്കി pickup അല്ലെങ്കിൽ delivery ബുക്ക് ചെയ്യുക.',
          'My bookings-ൽ കടയിലേക്ക് Call, WhatsApp, വഴി buttons ഉണ്ട്.',
        ],
      ),
      AppLang.ta: (
        'உள்ளீடுகள் வாங்க',
        'கடை விலை ஒப்பீடு, முன்பதிவு',
        [
          'Inputs திறந்து மருந்து அல்லது பொருளைத் தேடவும்.',
          'குறைந்த விலை / அருகிலுள்ளது என வரிசைப்படுத்தி முன்பதிவு செய்யவும்.',
          'My bookings-இல் கடைக்கு அழைப்பு, WhatsApp, வழி பொத்தான்கள் உள்ளன.',
        ],
      ),
      AppLang.hi: (
        'खाद / दवा खरीदें',
        'दुकान के भाव मिलाएँ, बुक करें',
        [
          'Inputs खोलें और दवा या उत्पाद खोजें।',
          'सबसे सस्ता या सबसे पास से छाँटें और बुक करें।',
          'My bookings में दुकान को कॉल, WhatsApp और रास्ता बटन हैं।',
        ],
      ),
      AppLang.en: (
        'Buy inputs',
        'Compare store prices and book',
        [
          'Open Inputs and search the chemical or product.',
          'Sort by cheapest or nearest and book pickup or delivery.',
          'My bookings shows Call, WhatsApp and Directions to the store.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'labour',
    icon: Icons.groups,
    roles: {UserRole.planter},
    text: {
      AppLang.ml: (
        'ജോലിക്കാരെ കണ്ടെത്താം',
        'ജോലി ഇടുക, group ബുക്ക് ചെയ്യുക',
        [
          'Labour തുറന്ന് ജോലി, ദിവസം, കൂലി എന്നിവ നൽകി ജോലി ഇടുക.',
          'ജോലിക്കാരുടെ group-കൾ offer അയയ്ക്കും; ഇഷ്ടമുള്ളത് ബുക്ക് ചെയ്യുക.',
          'ബുക്ക് ചെയ്താൽ leader-ന്റെ ഫോണും സ്ഥലവും കിട്ടും.',
        ],
      ),
      AppLang.ta: (
        'தொழிலாளர்களைக் கண்டறிய',
        'வேலை போடுங்கள், குழுவை முன்பதிவு செய்யுங்கள்',
        [
          'Labour திறந்து வேலை வகை, நாட்கள், கூலியுடன் வேலை போடவும்.',
          'தொழிலாளர் குழுக்கள் வாய்ப்பு அனுப்பும்; பிடித்ததை முன்பதிவு செய்யவும்.',
          'முன்பதிவுக்குப் பிறகு தலைவரின் எண்ணும் இடமும் கிடைக்கும்.',
        ],
      ),
      AppLang.hi: (
        'मज़दूर ढूँढें',
        'काम डालें, ग्रुप बुक करें',
        [
          'Labour खोलें और काम, दिन और मज़दूरी के साथ काम डालें।',
          'मज़दूर ग्रुप ऑफ़र भेजेंगे; पसंद वाला बुक करें।',
          'बुकिंग के बाद लीडर का नंबर और जगह मिलेगी।',
        ],
      ),
      AppLang.en: (
        'Find workers',
        'Post a job, book a group',
        [
          'Open Labour and post a job with work type, days and wage.',
          'Worker groups send offers; book the one you like.',
          'After booking you get the leader\'s phone and their place.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'findDryer',
    icon: Icons.local_fire_department,
    roles: {UserRole.planter},
    text: {
      AppLang.ml: (
        'ഡ്രയർ കണ്ടെത്താം',
        'ഒഴിവ്, നിരക്ക്, വഴി',
        [
          '\'ഏലക്ക ഡ്രയർ\' തുറന്നാൽ അടുത്തുള്ള ഡ്രയറുകളും ഇന്നത്തെ ഒഴിവും കാണാം.',
          'കിലോ നിരക്കും സേവനങ്ങളും നോക്കി വിളിക്കുക അല്ലെങ്കിൽ slot ബുക്ക് ചെയ്യുക.',
          'നിങ്ങളുടെ പച്ച / ഉണക്ക kg, receipt, ബാക്കി തുക \'എന്റെ ഉണക്കൽ\'-ൽ കാണാം.',
        ],
      ),
      AppLang.ta: (
        'உலர்த்தி கண்டறிய',
        'காலியிடம், கட்டணம், வழி',
        [
          '\'ஏலக்காய் உலர்த்தி\' திறந்து அருகிலுள்ள உலர்த்திகளையும் இன்றைய காலியிடத்தையும் பார்க்கவும்.',
          'கிலோ கட்டணம், சேவைகளைப் பார்த்து அழைக்கவும் அல்லது slot முன்பதிவு செய்யவும்.',
          'உங்கள் பச்சை / உலர் கிலோ, ரசீது, நிலுவை \'என் உலர்த்தல்\'-இல் தெரியும்.',
        ],
      ),
      AppLang.hi: (
        'ड्रायर ढूँढें',
        'खाली जगह, रेट, रास्ता',
        [
          '\'इलायची ड्रायर\' खोलें, पास के ड्रायर और आज की खाली जगह देखें।',
          'प्रति किलो रेट और सेवाएँ देखकर कॉल करें या स्लॉट बुक करें।',
          'आपका हरा / सूखा किलो, रसीद और बकाया \'मेरी सुखाई\' में दिखेगा।',
        ],
      ),
      AppLang.en: (
        'Find a dryer',
        'Free space, rate and directions',
        [
          'Open Cardamom dryers to see nearby drying units and free space today.',
          'Check the rate per kg and services, then call or book a slot.',
          'Your green and dry kg, receipts and balance appear under My drying.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'quote',
    icon: Icons.request_quote,
    roles: {UserRole.buyer},
    text: {
      AppLang.ml: (
        'Lot-ന് quote',
        'Lot കാണുക, ഫോട്ടോ zoom, വില അയയ്ക്കുക',
        [
          'വിൽപ്പനയ്ക്കുള്ള lot-കൾ തുറക്കുക; ഫോട്ടോ തൊട്ടാൽ zoom ചെയ്യാം.',
          'കിലോയ്ക്കുള്ള വിലയും എത്ര സമയം സാധുവാണെന്നും അയയ്ക്കുക.',
          'Planter accept ചെയ്താൽ ഫോണും തോട്ടത്തിന്റെ സ്ഥലവും കിട്ടും.',
        ],
      ),
      AppLang.ta: (
        'லாட்டுக்கு விலை',
        'லாட் பார்க்க, படம் பெரிதாக்க, விலை அனுப்ப',
        [
          'விற்பனை லாட்களைத் திறக்கவும்; படத்தைத் தொட்டு பெரிதாக்கவும்.',
          'கிலோ விலையும் செல்லுபடி நேரமும் அனுப்பவும்.',
          'விவசாயி ஏற்றால் அவரின் எண்ணும் தோட்ட இடமும் கிடைக்கும்.',
        ],
      ),
      AppLang.hi: (
        'लॉट पर भाव',
        'लॉट देखें, फ़ोटो ज़ूम, भाव भेजें',
        [
          'बिक्री वाले लॉट खोलें; फ़ोटो दबाकर ज़ूम करें।',
          'प्रति किलो भाव और वैधता भेजें।',
          'किसान स्वीकार करे तो उसका नंबर और बाग़ की जगह मिलेगी।',
        ],
      ),
      AppLang.en: (
        'Quote on lots',
        'See lots, zoom photos, send a price',
        [
          'Open Lots for sale; tap a photo to zoom.',
          'Send your price per kg and how long it is valid.',
          'When the planter accepts, you get their phone and farm location.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'history',
    icon: Icons.history,
    roles: {UserRole.buyer},
    text: {
      AppLang.ml: (
        'എന്റെ quotes & history',
        'പഴയ quote, വാങ്ങിയത്, വിറ്റ വില',
        [
          '\'My quotes & history\' തുറക്കുക.',
          'മാസം തിരഞ്ഞെടുത്താൽ വാങ്ങിയതിന്റെ ആകെ കാണാം.',
          'മറ്റൊരാൾക്ക് വിറ്റ lot-ന്റെ വില പേരില്ലാതെ കാണിക്കും.',
        ],
      ),
      AppLang.ta: (
        'என் விலைகள் & வரலாறு',
        'பழைய விலை, வாங்கியவை, விற்ற விலை',
        [
          '\'My quotes & history\' திறக்கவும்.',
          'மாதத்தைத் தேர்வு செய்து வாங்கியவற்றின் மொத்தம் பார்க்கவும்.',
          'மற்றவருக்கு விற்ற லாட்டின் விலை பெயர் இல்லாமல் தெரியும்.',
        ],
      ),
      AppLang.hi: (
        'मेरे भाव और इतिहास',
        'पुराने भाव, खरीद, बिकी कीमत',
        [
          '\'My quotes & history\' खोलें।',
          'महीना चुनकर खरीद का कुल देखें।',
          'किसी और को बिके लॉट की कीमत बिना नाम के दिखती है।',
        ],
      ),
      AppLang.en: (
        'My quotes & history',
        'Past quotes, purchases, sold prices',
        [
          'Open My quotes & history.',
          'Pick a month to see totals of what you bought.',
          'Lots sold to someone else show the sold price, without names.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'store',
    icon: Icons.store,
    roles: {UserRole.storeOwner},
    text: {
      AppLang.ml: (
        'കട സജ്ജമാക്കുക',
        'പേര്, map-ൽ സ്ഥലം, ഫോൺ',
        [
          '\'Set up store\' അമർത്തി പേരും കടയുടെ ഫോണും നൽകുക.',
          '\'map-ൽ അടയാളപ്പെടുത്തുക\' അമർത്തി കടയുടെ കൃത്യ സ്ഥലം ഇടുക.',
          'Admin approve ചെയ്താൽ planter-മാർക്ക് കട കാണാം.',
        ],
      ),
      AppLang.ta: (
        'கடையை அமைக்க',
        'பெயர், வரைபட இடம், தொலைபேசி',
        [
          '\'Set up store\' அழுத்தி பெயர், கடை எண்ணை நிரப்பவும்.',
          '\'வரைபடத்தில் குறிக்கவும்\' அழுத்தி கடையின் சரியான இடத்தை வைக்கவும்.',
          'Admin அங்கீகரித்த பிறகு விவசாயிகள் கடையைப் பார்க்கலாம்.',
        ],
      ),
      AppLang.hi: (
        'दुकान सेट करें',
        'नाम, मैप पर जगह, फ़ोन',
        [
          '\'Set up store\' दबाकर नाम और दुकान का फ़ोन भरें।',
          '\'मैप पर चिह्नित करें\' दबाकर दुकान की सही जगह रखें।',
          'एडमिन मंज़ूर करे, फिर किसान दुकान देख सकेंगे।',
        ],
      ),
      AppLang.en: (
        'Set up your store',
        'Name, place on map, phone',
        [
          'Tap Set up store and fill the name and business phone.',
          'Tap Mark on map to put the exact shop point.',
          'Admin approves the store; then planters can find it.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'bookings',
    icon: Icons.receipt_long,
    roles: {UserRole.storeOwner},
    text: {
      AppLang.ml: (
        'ഉൽപ്പന്നം & ബുക്കിംഗ്',
        'Stock ചേർക്കുക, വിൽപ്പന close',
        [
          '\'Add product\' അമർത്തി മരുന്ന്, brand, pack, വില, stock നൽകുക.',
          'പുതിയ ബുക്കിംഗിൽ planter-നെ Call, WhatsApp, വഴി buttons ഉണ്ട്.',
          'വിറ്റ ശേഷം \'Mark sale closed\' അമർത്തി bill തുക ടൈപ്പ് ചെയ്യുക.',
        ],
      ),
      AppLang.ta: (
        'பொருட்கள் & முன்பதிவுகள்',
        'இருப்பு சேர்க்க, விற்பனை முடிக்க',
        [
          '\'Add product\' அழுத்தி மருந்து, பிராண்ட், பேக், விலை, இருப்பு கொடுக்கவும்.',
          'புதிய முன்பதிவில் விவசாயிக்கு அழைப்பு, WhatsApp, வழி பொத்தான்கள் உள்ளன.',
          'விற்ற பிறகு \'Mark sale closed\' அழுத்தி பில் தொகையை உள்ளிடவும்.',
        ],
      ),
      AppLang.hi: (
        'उत्पाद और बुकिंग',
        'स्टॉक जोड़ें, बिक्री बंद करें',
        [
          '\'Add product\' दबाकर दवा, ब्रांड, पैक, दाम और स्टॉक भरें।',
          'नई बुकिंग में किसान को कॉल, WhatsApp, रास्ता बटन हैं।',
          'बिक्री के बाद \'Mark sale closed\' दबाकर बिल राशि लिखें।',
        ],
      ),
      AppLang.en: (
        'Products & bookings',
        'Add stock, close sales',
        [
          'Tap Add product, pick the chemical, brand, pack, price and stock.',
          'New bookings show the planter with Call, WhatsApp and Directions.',
          'After the sale, tap Mark sale closed and type the bill amount.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'dryerSetup',
    icon: Icons.settings,
    roles: {UserRole.dryer},
    text: {
      AppLang.ml: (
        'ഡ്രയർ രജിസ്റ്റർ ചെയ്യുക',
        'Capacity, നിരക്ക്, map',
        [
          'ഡ്രയറിന്റെ പേര്, ഒരു batch capacity, പച്ച കിലോ നിരക്ക് നൽകുക.',
          'Map-ൽ ഡ്രയർ അടയാളപ്പെടുത്തി സേവനങ്ങൾ ചേർക്കുക.',
          'ഓരോ ദിവസവും രാവിലെ ഇന്നത്തെ ഒഴിവ് update ചെയ്യുക; planter-മാർക്ക് കാണാം.',
        ],
      ),
      AppLang.ta: (
        'உலர்த்தியைப் பதிவு செய்ய',
        'கொள்ளளவு, கட்டணம், வரைபடம்',
        [
          'உலர்த்தி பெயர், ஒரு தொகுதி கொள்ளளவு, பச்சை கிலோ கட்டணம் நிரப்பவும்.',
          'வரைபடத்தில் குறித்து சேவைகளைச் சேர்க்கவும்.',
          'தினமும் காலையில் இன்றைய காலியிடத்தைப் புதுப்பிக்கவும்.',
        ],
      ),
      AppLang.hi: (
        'ड्रायर रजिस्टर करें',
        'क्षमता, रेट, मैप',
        [
          'ड्रायर का नाम, एक बैच की क्षमता और हरे किलो का रेट भरें।',
          'मैप पर ड्रायर चिह्नित करें और सेवाएँ जोड़ें।',
          'हर सुबह आज की खाली जगह अपडेट करें।',
        ],
      ),
      AppLang.en: (
        'Register your dryer',
        'Capacity, rate, map point',
        [
          'Fill the dryer name, capacity per batch and rate per green kg.',
          'Mark the dryer on the map and list your services.',
          'Update today\'s free space each morning so planters can find you.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'receive',
    icon: Icons.move_to_inbox,
    roles: {UserRole.dryer},
    text: {
      AppLang.ml: (
        'പച്ച ഏലക്ക സ്വീകരിക്കുക',
        'കൂലി സഹിതം receipt',
        [
          '\'Receive\' അമർത്തി planter-നെ തിരഞ്ഞെടുക്കുക അല്ലെങ്കിൽ ചേർക്കുക.',
          'പച്ച kg, ചാക്ക്, quality, ഈർപ്പം ടൈപ്പ് ചെയ്യുക.',
          'Save ചെയ്താൽ കൂലി = പച്ച kg × നിരക്ക് receipt-ൽ വരും; WhatsApp-ൽ അയയ്ക്കാം.',
        ],
      ),
      AppLang.ta: (
        'பச்சை ஏலக்காய் பெறுதல்',
        'கூலியுடன் ரசீது',
        [
          '\'Receive\' அழுத்தி விவசாயியைத் தேர்வு செய்யவும் அல்லது சேர்க்கவும்.',
          'பச்சை கிலோ, மூட்டை, தரம், ஈரப்பதம் உள்ளிடவும்.',
          'சேமித்தால் கூலி = பச்சை கிலோ × கட்டணம் ரசீதில் வரும்; WhatsApp-இல் அனுப்பலாம்.',
        ],
      ),
      AppLang.hi: (
        'हरी इलायची लें',
        'मज़दूरी सहित रसीद',
        [
          '\'Receive\' दबाकर किसान चुनें या जोड़ें।',
          'हरा किलो, बोरी, गुणवत्ता और नमी लिखें।',
          'सेव करें: रसीद में मज़दूरी = हरा किलो × रेट; WhatsApp पर भेजें।',
        ],
      ),
      AppLang.en: (
        'Receive green cardamom',
        'Receipt with labour charge',
        [
          'Tap Receive, pick or add the planter.',
          'Type green kg, bags, quality and moisture.',
          'Save: the receipt shows labour = green kg × rate; share it on WhatsApp.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'batch',
    icon: Icons.local_fire_department,
    roles: {UserRole.dryer},
    text: {
      AppLang.ml: (
        'Batch ഉണക്കുക',
        'Ratio, പ്രതീക്ഷിച്ചതും കിട്ടിയതും',
        [
          'Receipt തുറന്ന് \'Start batch\' അമർത്തി 5:1, 6:1 അല്ലെങ്കിൽ custom ratio തിരഞ്ഞെടുക്കുക.',
          'പ്രതീക്ഷിക്കുന്ന ഉണക്ക kg app കാണിക്കും; ഉണക്കൽ നടക്കുന്നതിനനുസരിച്ച് status മാറ്റുക.',
          'കിട്ടിയ ഉണക്ക kg ടൈപ്പ് ചെയ്താൽ yield %, ഭാരക്കുറവ് കാണാം.',
        ],
      ),
      AppLang.ta: (
        'தொகுதியை உலர்த்த',
        'விகிதம், எதிர்பார்ப்பு, உண்மை',
        [
          'ரசீதைத் திறந்து \'Start batch\' அழுத்தி 5:1, 6:1 அல்லது தனி விகிதம் தேர்வு செய்யவும்.',
          'எதிர்பார்க்கும் உலர் கிலோ தெரியும்; உலர்த்தல் நடக்க நிலையை மாற்றவும்.',
          'கிடைத்த உலர் கிலோ உள்ளிட்டால் மகசூல் %, எடை இழப்பு தெரியும்.',
        ],
      ),
      AppLang.hi: (
        'बैच सुखाएँ',
        'अनुपात, अनुमानित और असली सूखा किलो',
        [
          'रसीद खोलें, \'Start batch\' दबाएँ; 5:1, 6:1 या अपना अनुपात चुनें।',
          'ऐप अनुमानित सूखा किलो दिखाएगा; सुखाई के साथ स्थिति बदलें।',
          'असली सूखा किलो लिखें, उपज % और वज़न घटाव दिखेगा।',
        ],
      ),
      AppLang.en: (
        'Dry a batch',
        'Ratio, expected and actual dry kg',
        [
          'Open the receipt and tap Start batch; pick 5:1, 6:1 or a custom ratio.',
          'The app shows expected dry kg; move the status as drying goes on.',
          'Type the actual dry kg to see yield % and weight loss.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'deliver',
    icon: Icons.local_shipping,
    roles: {UserRole.dryer},
    text: {
      AppLang.ml: (
        'തിരികെ നൽകലും പണവും',
        'ഉണക്ക ഏലക്ക, ledger',
        [
          'കഴിഞ്ഞ batch-ൽ \'Deliver\' അമർത്തി തിരികെ നൽകിയ ഉണക്ക kg ടൈപ്പ് ചെയ്യുക (ഭാഗികമായും ആകാം).',
          'Delivery receipt-ഉം stock-ഉം തനിയെ മാറും.',
          'കിട്ടിയ പണം ചേർക്കുക; ഓരോ planter-ന്റെയും ledger-ൽ ബാക്കി കാണാം.',
        ],
      ),
      AppLang.ta: (
        'திருப்பிக் கொடுத்தல் & பணம்',
        'உலர் ஏலக்காய், கணக்கு',
        [
          'முடிந்த தொகுதியில் \'Deliver\' அழுத்தி திருப்பிய உலர் கிலோவை உள்ளிடவும் (பகுதியும் சரி).',
          'விநியோக ரசீதும் இருப்பும் தானாக மாறும்.',
          'பணம் பதிவு செய்யவும்; ஒவ்வொரு விவசாயியின் கணக்கில் நிலுவை தெரியும்.',
        ],
      ),
      AppLang.hi: (
        'वापसी और भुगतान',
        'सूखी इलायची, खाता',
        [
          'तैयार बैच पर \'Deliver\' दबाएँ और लौटाया सूखा किलो लिखें (आंशिक भी)।',
          'डिलीवरी रसीद और स्टॉक अपने आप बदलेंगे।',
          'भुगतान दर्ज करें; हर किसान के खाते में बकाया दिखेगा।',
        ],
      ),
      AppLang.en: (
        'Deliver & take payment',
        'Return dry cardamom, ledger',
        [
          'Tap Deliver on a finished batch and type the dry kg returned (part is fine).',
          'The delivery receipt and stock update by themselves.',
          'Record payments; each planter\'s ledger shows the balance.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'expense',
    icon: Icons.account_balance_wallet,
    roles: {UserRole.dryer},
    text: {
      AppLang.ml: (
        'ദിവസ ചെലവും report-ഉം',
        'ചെലവ്, ലാഭം, report',
        [
          '\'Expenses\' അമർത്തി വൈദ്യുതി, വിറക്, ഇന്ധനം, കൂലി തുടങ്ങിയവ ചേർക്കുക.',
          'ദിവസം close ചെയ്യുമ്പോൾ ചെലവ് പച്ച kg അനുസരിച്ച് വിഭജിക്കും (നിങ്ങളുടെ കണക്കിന് മാത്രം).',
          'Report-ൽ ഉൽപ്പാദനം, കൂലി വരുമാനം, ചെലവ്, ലാഭം ദിവസം / മാസം തിരിച്ച് കാണാം.',
        ],
      ),
      AppLang.ta: (
        'தினசரி செலவு & அறிக்கை',
        'செலவு, லாபம், அறிக்கை',
        [
          '\'Expenses\' அழுத்தி மின்சாரம், விறகு, எரிபொருள், கூலி போன்றவை சேர்க்கவும்.',
          'நாளை முடிக்கும்போது செலவு பச்சை கிலோ படி பிரிக்கப்படும் (உங்கள் கணக்குக்கு மட்டும்).',
          'அறிக்கையில் உற்பத்தி, கூலி வருமானம், செலவு, லாபம் தெரியும்.',
        ],
      ),
      AppLang.hi: (
        'रोज़ का खर्च और रिपोर्ट',
        'खर्च, मुनाफ़ा, रिपोर्ट',
        [
          '\'Expenses\' दबाकर बिजली, लकड़ी, ईंधन, मज़दूरी आदि जोड़ें।',
          'दिन बंद करने पर खर्च हरे किलो के अनुसार बँटेगा (सिर्फ़ आपके हिसाब के लिए)।',
          'रिपोर्ट में उत्पादन, मज़दूरी आय, खर्च और मुनाफ़ा दिखेगा।',
        ],
      ),
      AppLang.en: (
        'Daily expenses & reports',
        'Costs, profit, reports',
        [
          'Tap Expenses and add electricity, firewood, fuel, wages and others.',
          'Close the day: costs are split by green kg for your own records only.',
          'Reports show production, labour income, costs and profit by day or month.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'join',
    icon: Icons.qr_code,
    roles: {UserRole.worker},
    text: {
      AppLang.ml: (
        'തോട്ടത്തിൽ ചേരുക',
        'Join code, check-in, പരിഭാഷ',
        [
          'Planter-നോട് 6 അക്ക join code ചോദിച്ച് ടൈപ്പ് ചെയ്യുക.',
          'ജോലി ദിവസം \'Check in\' അമർത്തുക.',
          'Phrase book ഉപയോഗിച്ച് നിങ്ങളുടെ ഭാഷയിൽ planter-നോട് സംസാരിക്കാം.',
        ],
      ),
      AppLang.ta: (
        'தோட்டத்தில் சேர',
        'சேர்க்கை குறியீடு, வருகை, மொழிபெயர்ப்பு',
        [
          'விவசாயியிடம் 6 இலக்க குறியீட்டைக் கேட்டு உள்ளிடவும்.',
          'வேலை நாளில் \'Check in\' அழுத்தவும்.',
          'சொற்றொடர் புத்தகத்தைப் பயன்படுத்தி உங்கள் மொழியில் பேசலாம்.',
        ],
      ),
      AppLang.hi: (
        'बाग़ से जुड़ें',
        'जॉइन कोड, हाज़िरी, अनुवाद',
        [
          'किसान से 6 अंकों का जॉइन कोड लेकर लिखें।',
          'काम के दिन \'Check in\' दबाएँ।',
          'वाक्य पुस्तिका से अपनी भाषा में किसान से बात करें।',
        ],
      ),
      AppLang.en: (
        'Join a farm',
        'Join code, check-in, translator',
        [
          'Ask the planter for the 6-digit farm join code and type it.',
          'Tap Check in each work day.',
          'Use the phrase book to talk with the planter in your language.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'group',
    icon: Icons.groups,
    roles: {UserRole.worker},
    text: {
      AppLang.ml: (
        'ജോലിക്കാരുടെ group (leader)',
        'Group ഇടുക, ബുക്കിംഗ് നേടുക',
        [
          'Labour board തുറന്ന് group ഉണ്ടാക്കുക: എണ്ണം, കഴിവുകൾ, കൂലി, സ്ഥലം.',
          'Planter-മാരുടെ ജോലികൾക്ക് offer അയയ്ക്കുക.',
          'ബുക്ക് ചെയ്താൽ planter-ന്റെ ഫോണും തോട്ടത്തിലേക്കുള്ള വഴിയും കിട്ടും.',
        ],
      ),
      AppLang.ta: (
        'தொழிலாளர் குழு (தலைவர்)',
        'குழுவைப் போடுங்கள், முன்பதிவு பெறுங்கள்',
        [
          'Labour board திறந்து குழுவை உருவாக்கவும்: எண்ணிக்கை, திறன், கூலி, இடம்.',
          'விவசாயிகளின் வேலைகளுக்கு வாய்ப்பு அனுப்பவும்.',
          'முன்பதிவுக்குப் பிறகு விவசாயியின் எண்ணும் தோட்டத்துக்கு வழியும் கிடைக்கும்.',
        ],
      ),
      AppLang.hi: (
        'मज़दूर ग्रुप (लीडर)',
        'ग्रुप डालें, बुकिंग पाएँ',
        [
          'Labour board खोलें और ग्रुप बनाएँ: संख्या, हुनर, मज़दूरी, जगह।',
          'किसानों के काम पर ऑफ़र भेजें।',
          'बुकिंग के बाद किसान का नंबर और बाग़ का रास्ता मिलेगा।',
        ],
      ),
      AppLang.en: (
        'Worker group (leader)',
        'Post your group, get bookings',
        [
          'Open Labour board and create your group: size, skills, wage, place.',
          'Send offers on planters\' jobs.',
          'After booking you get the planter\'s phone and directions to the farm.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'advisor',
    icon: Icons.support_agent,
    roles: {UserRole.advisor},
    text: {
      AppLang.ml: (
        'Planter-മാർക്ക് മറുപടി',
        'Inbox, guide തിരുത്തൽ',
        [
          'Inbox തുറന്ന് തുറന്നിരിക്കുന്ന case തിരഞ്ഞെടുക്കുക.',
          'ഫോട്ടോയും ഉത്തരങ്ങളും നോക്കി ഉപദേശം അയയ്ക്കുക.',
          'രോഗ പേജിലെ edit ഐക്കൺ ഉപയോഗിച്ച് guide തിരുത്താം.',
          'കൃഷിയുടെ പഴയ വിവരം വേണമെങ്കിൽ ചോദ്യം തുറന്ന് \'ഹിസ്റ്ററി ചോദിക്കുക\' അമർത്തുക; planter സമ്മതിച്ചാൽ കാണാം.',
          '\'എന്റെ പ്ലാന്റർമാർ\' തുറന്നാൽ നിങ്ങളെ സ്ഥിരം അഡ്വൈസറാക്കിയവരുടെ വിവരങ്ങൾ കാണാം, എപ്പോൾ വേണമെങ്കിലും നിർദ്ദേശം അയയ്ക്കാം.',
        ],
      ),
      AppLang.ta: (
        'விவசாயிகளுக்கு பதில்',
        'இன்பாக்ஸ், வழிகாட்டி திருத்தம்',
        [
          'இன்பாக்ஸ் திறந்து திறந்த வழக்கைத் தேர்வு செய்யவும்.',
          'படங்களையும் பதில்களையும் படித்து ஆலோசனை அனுப்பவும்.',
          'நோய்ப் பக்கத்தின் திருத்து ஐகானால் வழிகாட்டியைத் திருத்தலாம்.',
          'பழைய விவரம் வேண்டுமெனில் கேள்வியைத் திறந்து \'வரலாற்றைக் கேள்\' அழுத்தவும்; விவசாயி சம்மதித்தால் பார்க்கலாம்.',
          '\'என் பிளாண்டர்கள்\' திறந்து, உங்களை நிரந்தர ஆலோசகராக்கியவர்களின் விவரங்களைப் பார்த்து எப்போதும் பரிந்துரை அனுப்பலாம்.',
        ],
      ),
      AppLang.hi: (
        'किसानों को जवाब',
        'इनबॉक्स, गाइड सुधार',
        [
          'इनबॉक्स खोलें और खुला केस चुनें।',
          'फ़ोटो और जवाब देखकर सलाह भेजें।',
          'रोग पेज के एडिट आइकन से गाइड सुधारें।',
          'पुरानी जानकारी चाहिए तो सवाल खोलकर \'इतिहास माँगें\' दबाएँ; किसान सहमत हो तो दिखेगा।',
          '\'मेरे प्लांटर\' खोलकर उन किसानों का रिकॉर्ड देखें जिन्होंने आपको स्थायी सलाहकार बनाया है, और कभी भी सुझाव भेजें।',
        ],
      ),
      AppLang.en: (
        'Answer planters',
        'Inbox and guide editing',
        [
          'Open the inbox and pick an open case.',
          'Read the photos and answers, then reply with advice.',
          'Use the edit icon on a disease page to correct the guide.',
          'To see how the crop did before, open the question and tap Ask for the history; you see it when the planter agrees.',
          'Open My planters to read the records of planters who keep you as their advisor, and send suggestions at any time.',
        ],
      ),
    },
  ),
  HelpGuide(
    id: 'adminVideos',
    icon: Icons.video_library,
    roles: {UserRole.admin},
    text: {
      AppLang.ml: (
        'Tutorial video ചേർക്കുക',
        'ഓരോ guide-നും YouTube link',
        [
          'Video YouTube-ൽ upload ചെയ്യുക (Unlisted മതി).',
          'Admin-ൽ \'Help videos\' തുറന്ന് guide-ഉം ഭാഷയും തിരഞ്ഞെടുക്കുക.',
          'Link paste ചെയ്ത് save; പുതിയ APK ഇല്ലാതെ എല്ലാവർക്കും കാണാം.',
        ],
      ),
      AppLang.ta: (
        'பயிற்சி வீடியோ சேர்க்க',
        'ஒவ்வொரு வழிகாட்டிக்கும் YouTube இணைப்பு',
        [
          'வீடியோவை YouTube-இல் பதிவேற்றவும் (Unlisted போதும்).',
          'Admin-இல் \'Help videos\' திறந்து வழிகாட்டியும் மொழியும் தேர்வு செய்யவும்.',
          'இணைப்பை ஒட்டி சேமிக்கவும்; புதிய APK இல்லாமல் அனைவருக்கும் தெரியும்.',
        ],
      ),
      AppLang.hi: (
        'ट्यूटोरियल वीडियो जोड़ें',
        'हर गाइड के लिए YouTube लिंक',
        [
          'वीडियो YouTube पर अपलोड करें (Unlisted ठीक है)।',
          'Admin में \'Help videos\' खोलें, गाइड और भाषा चुनें।',
          'लिंक चिपकाकर सेव करें; बिना नए APK के सबको दिखेगा।',
        ],
      ),
      AppLang.en: (
        'Add tutorial videos',
        'Paste a YouTube link per guide',
        [
          'Upload the video to YouTube (Unlisted is fine).',
          'Open Admin, Help videos, pick the guide and language.',
          'Paste the link and save; users see it at once, no new APK.',
        ],
      ),
    },
  ),
];

/// Guides for one role, in list order.
List<HelpGuide> guidesFor(UserRole r) => [
  for (final g in helpGuides)
    if (g.forRole(r)) g,
];
