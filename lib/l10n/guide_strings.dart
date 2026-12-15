import 'strings.dart';

/// Strings for the problem-wise remedy guide (Farm Manager).
const Map<String, Map<AppLang, String>> guideStrings = {
  'guide.title': {
    AppLang.ml: 'കീടം, രോഗം, വളം ഗൈഡ്',
    AppLang.ta: 'பூச்சி, நோய், உர வழிகாட்டி',
    AppLang.hi: 'कीट, रोग, खाद गाइड',
    AppLang.en: 'Pest, disease & nutrient guide',
  },
  'guide.cat.insect': {
    AppLang.ml: 'കീടങ്ങൾ',
    AppLang.ta: 'பூச்சிகள்',
    AppLang.hi: 'कीट',
    AppLang.en: 'Insects',
  },
  'guide.cat.fungus': {
    AppLang.ml: 'കുമിൾ രോഗം',
    AppLang.ta: 'பூஞ்சை நோய்',
    AppLang.hi: 'फफूंद रोग',
    AppLang.en: 'Fungal',
  },
  'guide.cat.nutrient': {
    AppLang.ml: 'വളം',
    AppLang.ta: 'உரம்',
    AppLang.hi: 'पोषक तत्व',
    AppLang.en: 'Nutrients',
  },
  'guide.grp.soil': {
    AppLang.ml: 'മണ്ണിലെ കീടങ്ങൾ',
    AppLang.ta: 'மண் பூச்சிகள்',
    AppLang.hi: 'मिट्टी के कीट',
    AppLang.en: 'Soil pests',
  },
  'guide.options': {
    AppLang.ml: 'മരുന്ന് കൂട്ടുകൾ',
    AppLang.ta: 'மருந்து கலவைகள்',
    AppLang.hi: 'दवा मिश्रण',
    AppLang.en: 'remedy options',
  },
  'guide.option': {
    AppLang.ml: 'കൂട്ട്',
    AppLang.ta: 'கலவை',
    AppLang.hi: 'विकल्प',
    AppLang.en: 'Option',
  },
  'guide.with': {
    AppLang.ml: 'ഇതിനൊപ്പം',
    AppLang.ta: 'இதனுடன்',
    AppLang.hi: 'इसके साथ',
    AppLang.en: 'mixed with',
  },
  'guide.oneOf': {
    AppLang.ml: 'ഇതിനൊപ്പം ഇവയിൽ ഏതെങ്കിലും ഒന്ന്',
    AppLang.ta: 'இதனுடன் இவற்றில் ஏதேனும் ஒன்று',
    AppLang.hi: 'इसके साथ इनमें से कोई एक',
    AppLang.en: 'mixed with one of',
  },
  'guide.partnerPending': {
    AppLang.ml: 'കൂടെ ചേർക്കേണ്ട മരുന്ന് ഉടൻ ചേർക്കും',
    AppLang.ta: 'சேர்க்க வேண்டிய மருந்து விரைவில் சேர்க்கப்படும்',
    AppLang.hi: 'साथ मिलाने वाली दवा जल्द जोड़ी जाएगी',
    AppLang.en: 'Mixing partner to be added soon',
  },
  'guide.pending': {
    AppLang.ml: 'വിദഗ്ധന്റെ നിർദ്ദേശം ഉടൻ ചേർക്കും',
    AppLang.ta: 'நிபுணர் பரிந்துரை விரைவில் சேர்க்கப்படும்',
    AppLang.hi: 'विशेषज्ञ की सलाह जल्द जोड़ी जाएगी',
    AppLang.en: 'Expert advice coming soon',
  },
  'guide.doseTbd': {
    AppLang.ml: 'അളവ്: ഉറപ്പാക്കാനുണ്ട്. ലേബൽ നോക്കുക.',
    AppLang.ta: 'அளவு: உறுதிசெய்யப்பட வேண்டும். லேபிளைப் பார்க்கவும்.',
    AppLang.hi: 'मात्रा: पुष्टि बाकी। लेबल देखें।',
    AppLang.en: 'Dose: to be confirmed. Follow the label.',
  },
  'guide.dose': {
    AppLang.ml: 'അളവ്',
    AppLang.ta: 'அளவு',
    AppLang.hi: 'मात्रा',
    AppLang.en: 'Dose',
  },
  'guide.items': {
    AppLang.ml: 'ഇതിൽ പെടുന്നവ',
    AppLang.ta: 'இதில் அடங்குபவை',
    AppLang.hi: 'इसमें शामिल',
    AppLang.en: 'Includes',
  },
  'guide.tapToFind': {
    AppLang.ml: 'പേരിൽ തൊട്ടാൽ അടുത്തുള്ള കടകളിലെ വില കാണാം.',
    AppLang.ta: 'பெயரைத் தொட்டால் அருகிலுள்ள கடைகளின் விலை தெரியும்.',
    AppLang.hi: 'नाम पर टैप करें, पास की दुकानों के दाम देखें।',
    AppLang.en: 'Tap a name to compare prices in nearby stores.',
  },
  'guide.draftNote': {
    AppLang.ml:
        'DRAFT: ഒരു കൃഷി വിദഗ്ധന്റെ കുറിപ്പിൽ നിന്ന്. ഇതിൽ പല കൂട്ടുകൾക്കും ഏലത്തിന് ഔദ്യോഗിക ലേബൽ അനുമതി ഇല്ലാതിരിക്കാം. തളിക്കും മുമ്പ് കൃഷി ഓഫീസറോട് ചോദിക്കുക.',
    AppLang.ta:
        'DRAFT: ஒரு வேளாண் நிபுணரின் குறிப்பிலிருந்து. இவற்றில் பல கலவைகளுக்கு ஏலக்காய்க்கான அதிகாரப்பூர்வ லேபிள் அனுமதி இல்லாமல் இருக்கலாம். தெளிக்கும் முன் வேளாண் அலுவலரிடம் கேளுங்கள்.',
    AppLang.hi:
        'DRAFT: एक कृषि विशेषज्ञ के नोट्स से। इनमें से कई मिश्रणों के लिए इलायची पर आधिकारिक लेबल अनुमति न हो सकती है। छिड़काव से पहले कृषि अधिकारी से पूछें।',
    AppLang.en:
        'DRAFT from an agri expert\'s notes. Many of these mixes may not have an official label claim for cardamom. Check with an agriculture officer before spraying.',
  },
};
