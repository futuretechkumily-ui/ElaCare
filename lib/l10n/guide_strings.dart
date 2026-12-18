import 'strings.dart';

/// Strings for the problem-wise remedy guide (Farm Manager).
const Map<String, Map<AppLang, String>> guideStrings = {
  'guide.pick': {
    AppLang.ml: 'പ്രശ്നം അറിയാമോ? തിരഞ്ഞെടുക്കുക',
    AppLang.ta: 'பிரச்சனை தெரியுமா? தேர்ந்தெடுக்கவும்',
    AppLang.hi: 'समस्या पता है? चुनें',
    AppLang.en: 'Know the problem? Pick it',
  },
  'guide.pickHint': {
    AppLang.ml: 'കീടം, കുമിൾ രോഗം, വളക്കുറവ്',
    AppLang.ta: 'பூச்சி, பூஞ்சை நோய், சத்துக் குறைவு',
    AppLang.hi: 'कीट, फफूंद रोग, पोषक कमी',
    AppLang.en: 'Pest, fungal disease, nutrient shortage',
  },
  'hist.title': {
    AppLang.ml: 'മരുന്ന് പറയും മുമ്പ് ചില ചോദ്യങ്ങൾ',
    AppLang.ta: 'மருந்து சொல்லும் முன் சில கேள்விகள்',
    AppLang.hi: 'दवा बताने से पहले कुछ सवाल',
    AppLang.en: 'A few questions before the advice',
  },
  'hist.applied': {
    AppLang.ml: 'കഴിഞ്ഞ 30 ദിവസത്തിൽ എന്തൊക്കെ ഉപയോഗിച്ചു?',
    AppLang.ta: 'கடந்த 30 நாட்களில் என்ன பயன்படுத்தினீர்கள்?',
    AppLang.hi: 'पिछले 30 दिनों में क्या डाला?',
    AppLang.en: 'What did you apply in the last 30 days?',
  },
  'hist.a.nothing': {
    AppLang.ml: 'ഒന്നുമില്ല',
    AppLang.ta: 'எதுவும் இல்லை',
    AppLang.hi: 'कुछ नहीं',
    AppLang.en: 'Nothing',
  },
  'hist.a.insecticide': {
    AppLang.ml: 'കീടനാശിനി',
    AppLang.ta: 'பூச்சிக்கொல்லி',
    AppLang.hi: 'कीटनाशक',
    AppLang.en: 'Insecticide',
  },
  'hist.a.fungicide': {
    AppLang.ml: 'കുമിൾനാശിനി',
    AppLang.ta: 'பூஞ்சைக்கொல்லி',
    AppLang.hi: 'फफूंदनाशक',
    AppLang.en: 'Fungicide',
  },
  'hist.a.bordeaux': {
    AppLang.ml: 'ബോർഡോ / കോപ്പർ',
    AppLang.ta: 'போர்டோ / காப்பர்',
    AppLang.hi: 'बोर्डो / कॉपर',
    AppLang.en: 'Bordeaux / copper',
  },
  'hist.a.fertilizer': {
    AppLang.ml: 'വളം',
    AppLang.ta: 'உரம்',
    AppLang.hi: 'खाद',
    AppLang.en: 'Fertilizer',
  },
  'hist.a.lime': {
    AppLang.ml: 'കുമ്മായം',
    AppLang.ta: 'சுண்ணாம்பு',
    AppLang.hi: 'चूना',
    AppLang.en: 'Lime',
  },
  'hist.lastSpray': {
    AppLang.ml: 'അവസാനം മരുന്ന് തളിച്ചത് എപ്പോൾ?',
    AppLang.ta: 'கடைசியாக மருந்து தெளித்தது எப்போது?',
    AppLang.hi: 'आखिरी छिड़काव कब किया?',
    AppLang.en: 'When did you last spray?',
  },
  'hist.s.under7': {
    AppLang.ml: '7 ദിവസത്തിനുള്ളിൽ',
    AppLang.ta: '7 நாட்களுக்குள்',
    AppLang.hi: '7 दिन के अंदर',
    AppLang.en: 'Within 7 days',
  },
  'hist.s.under20': {
    AppLang.ml: '7–20 ദിവസം',
    AppLang.ta: '7–20 நாட்கள்',
    AppLang.hi: '7–20 दिन',
    AppLang.en: '7–20 days ago',
  },
  'hist.s.over20': {
    AppLang.ml: '20 ദിവസത്തിൽ കൂടുതൽ',
    AppLang.ta: '20 நாட்களுக்கு மேல்',
    AppLang.hi: '20 दिन से ज़्यादा',
    AppLang.en: 'Over 20 days ago',
  },
  'hist.drums': {
    AppLang.ml: 'ഒരു റൗണ്ടിൽ എത്ര drum (200 L) അടിക്കും?',
    AppLang.ta: 'ஒரு சுற்றில் எத்தனை டிரம் (200 L)?',
    AppLang.hi: 'एक राउंड में कितने ड्रम (200 L)?',
    AppLang.en: 'How many 200 L drums per round?',
  },
  'hist.continue': {
    AppLang.ml: 'ഉപദേശം കാണുക',
    AppLang.ta: 'ஆலோசனையைப் பார்க்கவும்',
    AppLang.hi: 'सलाह देखें',
    AppLang.en: 'See advice',
  },
  'hist.recent': {
    AppLang.ml: 'അടുത്തിടെ മരുന്ന് തളിച്ചിട്ടുണ്ട്. അവസാന സ്പ്രേ കഴിഞ്ഞ് 20 ദിവസമാകും മുമ്പ് വീണ്ടും തളിക്കണോ എന്ന് advisor-നോട് ചോദിക്കുക.',
    AppLang.ta: 'சமீபத்தில் தெளித்துள்ளீர்கள். 20 நாட்களுக்கு முன் மீண்டும் தெளிக்கலாமா என ஆலோசகரிடம் கேளுங்கள்.',
    AppLang.hi: 'हाल ही में छिड़काव हुआ है। 20 दिन से पहले दोबारा छिड़कें या नहीं, सलाहकार से पूछें।',
    AppLang.en: 'You sprayed recently. Ask the advisor before spraying again within 20 days of the last round.',
  },
  'hist.drumsNote': {
    AppLang.ml: 'ഒരു റൗണ്ടിൽ drum-ന്റെ എണ്ണം പെട്ടെന്ന് ഒരുപാട് കുറയ്ക്കരുത്. പതുക്കെ മാത്രം മാറ്റുക.',
    AppLang.ta: 'ஒரு சுற்றின் டிரம் எண்ணிக்கையை திடீரென அதிகம் குறைக்காதீர்கள்; மெதுவாக மாற்றுங்கள்.',
    AppLang.hi: 'एक राउंड के ड्रम अचानक बहुत कम न करें; धीरे-धीरे बदलें।',
    AppLang.en: 'Do not cut the drums per round sharply in one go; change it gradually.',
  },
  'hist.youSaid': {
    AppLang.ml: 'നിങ്ങൾ പറഞ്ഞത്',
    AppLang.ta: 'நீங்கள் சொன்னது',
    AppLang.hi: 'आपने बताया',
    AppLang.en: 'You told us',
  },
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
  'guide.withAll': {
    AppLang.ml: 'ഇതിനൊപ്പം ഇവയെല്ലാം ചേർത്ത്',
    AppLang.ta: 'இதனுடன் இவை அனைத்தையும் சேர்த்து',
    AppLang.hi: 'इसके साथ ये सभी मिलाकर',
    AppLang.en: 'mixed with all of',
  },
  'guide.limeFirst': {
    AppLang.ml: 'ആദ്യം: എല്ലാ തോട്ടത്തിലും മണ്ണ് പരിശോധിച്ച് കുമ്മായമോ ഡോളമൈറ്റോ ഇടുക (ഏപ്രിൽ–മെയ്).',
    AppLang.ta: 'முதலில்: ஒவ்வொரு தோட்டத்திலும் மண் பரிசோதனை செய்து சுண்ணாம்பு அல்லது டோலமைட் இடவும் (ஏப்ரல்–மே).',
    AppLang.hi:
        'पहले: हर बागान में मिट्टी जाँच कर चूना या डोलोमाइट डालें (अप्रैल–मई)।',
    AppLang.en: 'First: test the soil and give lime or dolomite in every farm (April–May).',
  },
  'articles.title': {
    AppLang.ml: 'എക്സ്പെർട്ട് ലേഖനങ്ങൾ',
    AppLang.ta: 'நிபுணர் கட்டுரைகள்',
    AppLang.hi: 'विशेषज्ञ लेख',
    AppLang.en: 'Expert articles',
  },
  'articles.hint': {
    AppLang.ml:
        'മഴക്കാല അഴുകൽ, കുമിൾനാശിനി തരങ്ങൾ, നടീൽ മുതൽ വിളവ് വരെ, സ്യൂഡോമോണസ്',
    AppLang.ta: 'மழைக்கால அழுகல், பூஞ்சைக் கொல்லி வகைகள், நடவு முதல் அறுவடை, சூடோமோனாஸ்',
    AppLang.hi:
        'बारिश में सड़न, फफूंदनाशक प्रकार, रोपाई से तुड़ाई, स्यूडोमोनास',
    AppLang.en:
        'Rainy-season rot, fungicide types, planting to harvest, Pseudomonas',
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
    AppLang.ml: 'DRAFT: ഒരു കൃഷി വിദഗ്ധന്റെ കുറിപ്പിൽ നിന്ന്. ഇതിൽ പല കൂട്ടുകൾക്കും ഏലത്തിന് ഔദ്യോഗിക ലേബൽ അനുമതി ഇല്ലാതിരിക്കാം. തളിക്കും മുമ്പ് കൃഷി ഓഫീസറോട് ചോദിക്കുക.',
    AppLang.ta: 'DRAFT: ஒரு வேளாண் நிபுணரின் குறிப்பிலிருந்து. இவற்றில் பல கலவைகளுக்கு ஏலக்காய்க்கான அதிகாரப்பூர்வ லேபிள் அனுமதி இல்லாமல் இருக்கலாம். தெளிக்கும் முன் வேளாண் அலுவலரிடம் கேளுங்கள்.',
    AppLang.hi: 'DRAFT: एक कृषि विशेषज्ञ के नोट्स से। इनमें से कई मिश्रणों के लिए इलायची पर आधिकारिक लेबल अनुमति न हो सकती है। छिड़काव से पहले कृषि अधिकारी से पूछें।',
    AppLang.en: 'DRAFT from an agri expert\'s notes. Many of these mixes may not have an official label claim for cardamom. Check with an agriculture officer before spraying.',
  },
};
