/// Ready-made farm instructions and worker replies in all app languages.
///
/// Using fixed, checked phrases instead of machine translation keeps the
/// meaning exact for safety-critical work like spraying. {block} is filled in.
library;

import '../l10n/strings.dart';

class Phrase {
  const Phrase(this.id, this.text, {this.icon = 'task'});
  final String id;
  final Map<AppLang, String> text;
  final String icon;

  String render(AppLang lang, {String block = ''}) =>
      pickLang(text, lang).replaceAll('{block}', block).trim();
}

const instructions = <Phrase>[
  Phrase('cut_rotten', {
    AppLang.ml: '{block}-ലെ അഴുകിയ തണ്ടുകൾ മുറിച്ചു മാറ്റുക.',
    AppLang.ta: '{block}-இல் அழுகிய தண்டுகளை வெட்டி அகற்றவும்.',
    AppLang.hi: '{block} में सड़े हुए तनों को काटकर हटाएँ।',
    AppLang.en: 'Cut and remove rotten stems in {block}.',
    AppLang.or: '{block}ରେ ପଚିଯାଇଥିବା ଗଛ ଡାଳ କାଟି ହଟାନ୍ତୁ।',
    AppLang.bn: '{block}-এ পচা কাণ্ডগুলো কেটে সরিয়ে ফেলুন।',
  }),
  Phrase('fertilize', {
    AppLang.ml: '{block}-ൽ വളം ഇടുക.',
    AppLang.ta: '{block}-இல் உரம் இடவும்.',
    AppLang.hi: '{block} में खाद डालें।',
    AppLang.en: 'Apply fertilizer in {block}.',
    AppLang.or: '{block}ରେ ସାର ଦିଅନ୍ତୁ।',
    AppLang.bn: '{block}-এ সার দিন।',
  }),
  Phrase('spray', {
    AppLang.ml: '{block}-ൽ മരുന്ന് തളിക്കുക. മാസ്കും കയ്യുറയും ധരിക്കുക.',
    AppLang.ta: '{block}-இல் மருந்து தெளிக்கவும். முகக்கவசம், கையுறை அணியவும்.',
    AppLang.hi: '{block} में दवा छिड़कें। मास्क और दस्ताने पहनें।',
    AppLang.en: 'Spray the medicine in {block}. Wear a mask and gloves.',
    AppLang.or: '{block}ରେ ଔଷଧ ସିଞ୍ଚନ କରନ୍ତୁ। ମାସ୍କ ଓ ଗ୍ଲୋଭସ୍ ପିନ୍ଧନ୍ତୁ।',
    AppLang.bn: '{block}-এ ওষুধ স্প্রে করুন। মাস্ক ও গ্লাভস পরুন।',
  }),
  Phrase('weed', {
    AppLang.ml: '{block}-ൽ ചെടികൾക്ക് ചുറ്റുമുള്ള കള പറിക്കുക.',
    AppLang.ta: '{block}-இல் செடிகளைச் சுற்றி களை எடுக்கவும்.',
    AppLang.hi: '{block} में पौधों के चारों ओर खरपतवार निकालें।',
    AppLang.en: 'Remove weeds around the plants in {block}.',
    AppLang.or: '{block}ରେ ଗଛ ଚାରିପାଖ ଘାସ ବାଛନ୍ତୁ।',
    AppLang.bn: '{block}-এ গাছের চারপাশের আগাছা তুলুন।',
  }),
  Phrase('harvest', {
    AppLang.ml: '{block}-ൽ പഴുത്ത കായകൾ പറിക്കുക.',
    AppLang.ta: '{block}-இல் பழுத்த காய்களைப் பறிக்கவும்.',
    AppLang.hi: '{block} में पकी हुई फलियाँ तोड़ें।',
    AppLang.en: 'Harvest the ripe capsules in {block}.',
    AppLang.or: '{block}ରେ ପାଚିଲା ଅଳେଇଚ ତୋଳନ୍ତୁ।',
    AppLang.bn: '{block}-এ পাকা এলাচ তুলুন।',
  }),
  Phrase('irrigate', {
    AppLang.ml: '{block}-ൽ ചെടികൾക്ക് വെള്ളം ഒഴിക്കുക.',
    AppLang.ta: '{block}-இல் செடிகளுக்கு நீர் பாய்ச்சவும்.',
    AppLang.hi: '{block} में पौधों को पानी दें।',
    AppLang.en: 'Water the plants in {block}.',
    AppLang.or: '{block}ରେ ଗଛକୁ ପାଣି ଦିଅନ୍ତୁ।',
    AppLang.bn: '{block}-এ গাছে জল দিন।',
  }),
  Phrase('mulch', {
    AppLang.ml: '{block}-ൽ ചെടികൾക്ക് ചുറ്റും പുതയിടുക.',
    AppLang.ta: '{block}-இல் செடிகளைச் சுற்றி மூடாக்கு இடவும்.',
    AppLang.hi: '{block} में पौधों के चारों ओर मल्च बिछाएँ।',
    AppLang.en: 'Spread mulch around the plants in {block}.',
    AppLang.or: '{block}ରେ ଗଛ ଚାରିପାଖେ ପତ୍ର ବିଛାନ୍ତୁ।',
    AppLang.bn: '{block}-এ গাছের চারপাশে মালচ বিছিয়ে দিন।',
  }),
  Phrase('shade', {
    AppLang.ml: '{block}-ലെ തണൽമരങ്ങളുടെ ശിഖരങ്ങൾ മുറിക്കുക.',
    AppLang.ta: '{block}-இல் நிழல் மரக் கிளைகளை வெட்டவும்.',
    AppLang.hi: '{block} में छायादार पेड़ों की डालियाँ छाँटें।',
    AppLang.en: 'Trim the shade tree branches in {block}.',
    AppLang.or: '{block}ରେ ଛାଇ ଗଛର ଡାଳ କାଟନ୍ତୁ।',
    AppLang.bn: '{block}-এ ছায়া গাছের ডাল ছাঁটুন।',
  }),
  Phrase('dryer', {
    AppLang.ml: 'പറിച്ച ഏലക്ക ഡ്രയറിൽ ഇടുക.',
    AppLang.ta: 'பறித்த ஏலக்காயை உலர்த்தியில் போடவும்.',
    AppLang.hi: 'तोड़ी हुई इलायची ड्रायर में डालें।',
    AppLang.en: 'Load the harvested cardamom into the dryer.',
    AppLang.or: 'ତୋଳା ଅଳେଇଚକୁ ଡ୍ରାୟରରେ ଭରନ୍ତୁ।',
    AppLang.bn: 'তোলা এলাচ ড্রায়ারে ভরুন।',
  }),
  Phrase('trash', {
    AppLang.ml: '{block}-ലെ ചിമ്പുകളിലെ ഉണങ്ങിയ ഇലയും തണ്ടും വൃത്തിയാക്കുക.',
    AppLang.ta:
        '{block}-இல் தூர்களில் உள்ள காய்ந்த இலை, தண்டுகளை சுத்தம் செய்யவும்.',
    AppLang.hi: '{block} में पौधों की सूखी पत्तियाँ और तने साफ़ करें।',
    AppLang.en: 'Clean the dry leaves and stems from the clumps in {block}.',
    AppLang.or: '{block}ରେ ଗଛ ମୂଳର ଶୁଖିଲା ପତ୍ର ଓ ଡାଳ ସଫା କରନ୍ତୁ।',
    AppLang.bn: '{block}-এ গাছের গোড়ার শুকনো পাতা ও ডাল পরিষ্কার করুন।',
  }),
  Phrase('earth_up', {
    AppLang.ml: '{block}-ൽ ചെടികളുടെ ചുവട്ടിൽ മണ്ണ് കയറ്റിയിടുക.',
    AppLang.ta: '{block}-இல் செடிகளின் அடியில் மண் அணைக்கவும்.',
    AppLang.hi: '{block} में पौधों की जड़ों पर मिट्टी चढ़ाएँ।',
    AppLang.en: 'Earth up the base of the plants in {block}.',
    AppLang.or: '{block}ରେ ଗଛ ମୂଳରେ ମାଟି ଚଢ଼ାନ୍ତୁ।',
    AppLang.bn: '{block}-এ গাছের গোড়ায় মাটি তুলে দিন।',
  }),
  Phrase('lime', {
    AppLang.ml: '{block}-ൽ ചെടി ഒന്നിന് പറഞ്ഞ അളവിൽ കുമ്മായം / ഡോളമൈറ്റ് ഇടുക.',
    AppLang.ta: '{block}-இல் ஒவ்வொரு செடிக்கும் சொன்ன அளவு சுண்ணாம்பு / டோலமைட் இடவும்.',
    AppLang.hi:
        '{block} में हर पौधे पर बताई गई मात्रा में चूना / डोलोमाइट डालें।',
    AppLang.en: 'Apply lime / dolomite in {block}, the amount told per plant.',
    AppLang.or:
        '{block}ରେ ପ୍ରତି ଗଛରେ କୁହାଯାଇଥିବା ପରିମାଣରେ ଚୂନ / ଡୋଲୋମାଇଟ୍ ଦିଅନ୍ତୁ।',
    AppLang.bn: '{block}-এ প্রতি গাছে বলা পরিমাণে চুন / ডলোমাইট দিন।',
  }),
  Phrase('plant', {
    AppLang.ml: '{block}-ൽ പുതിയ തൈകൾ നടുക.',
    AppLang.ta: '{block}-இல் புதிய நாற்றுகளை நடவும்.',
    AppLang.hi: '{block} में नए पौधे लगाएँ।',
    AppLang.en: 'Plant the new seedlings in {block}.',
    AppLang.or: '{block}ରେ ନୂଆ ଚାରା ଲଗାନ୍ତୁ।',
    AppLang.bn: '{block}-এ নতুন চারা লাগান।',
  }),
  Phrase('pits', {
    AppLang.ml: '{block}-ൽ തൈ നടാനുള്ള കുഴികൾ എടുക്കുക.',
    AppLang.ta: '{block}-இல் நடவுக்கான குழிகள் தோண்டவும்.',
    AppLang.hi: '{block} में पौधे लगाने के लिए गड्ढे खोदें।',
    AppLang.en: 'Dig pits for planting in {block}.',
    AppLang.or: '{block}ରେ ଚାରା ଲଗାଇବା ପାଇଁ ଗାତ ଖୋଳନ୍ତୁ।',
    AppLang.bn: '{block}-এ চারা লাগানোর জন্য গর্ত খুঁড়ুন।',
  }),
  Phrase('carry', {
    AppLang.ml: 'പറിച്ച ഏലക്ക ചാക്കിലാക്കി സ്റ്റോറിലേക്ക് എത്തിക്കുക.',
    AppLang.ta:
        'பறித்த ஏலக்காயை மூட்டையில் கட்டி கிடங்குக்கு கொண்டு செல்லவும்.',
    AppLang.hi: 'तोड़ी हुई इलायची बोरी में भरकर स्टोर तक पहुँचाएँ।',
    AppLang.en: 'Bag the picked cardamom and carry it to the store.',
    AppLang.or: 'ତୋଳା ଅଳେଇଚକୁ ବସ୍ତାରେ ଭରି ଷ୍ଟୋରକୁ ନିଅନ୍ତୁ।',
    AppLang.bn: 'তোলা এলাচ বস্তায় ভরে স্টোরে নিয়ে যান।',
  }),
  Phrase('wash', {
    AppLang.ml: 'പറിച്ച ഏലക്ക വൃത്തിയായി കഴുകുക.',
    AppLang.ta: 'பறித்த ஏலக்காயை சுத்தமாக கழுவவும்.',
    AppLang.hi: 'तोड़ी हुई इलायची अच्छे से धोएँ।',
    AppLang.en: 'Wash the picked cardamom clean.',
    AppLang.or: 'ତୋଳା ଅଳେଇଚକୁ ଭଲ ଭାବେ ଧୁଅନ୍ତୁ।',
    AppLang.bn: 'তোলা এলাচ ভালো করে ধুয়ে নিন।',
  }),
  Phrase('grade', {
    AppLang.ml: 'ഉണങ്ങിയ ഏലക്ക വലുപ്പം അനുസരിച്ച് തരം തിരിക്കുക.',
    AppLang.ta: 'உலர்ந்த ஏலக்காயை அளவு வாரியாக தரம் பிரிக்கவும்.',
    AppLang.hi: 'सूखी इलायची को आकार के अनुसार छाँटें।',
    AppLang.en: 'Grade the dried cardamom by size.',
    AppLang.or: 'ଶୁଖିଲା ଅଳେଇଚକୁ ଆକାର ଅନୁଯାୟୀ ବାଛନ୍ତୁ।',
    AppLang.bn: 'শুকনো এলাচ আকার অনুযায়ী বাছাই করুন।',
  }),
  Phrase('sprinkler', {
    AppLang.ml: '{block}-ൽ പൈപ്പും സ്പ്രിംഗ്ലറും ഓൺ ചെയ്ത് നനയ്ക്കുക.',
    AppLang.ta: '{block}-இல் குழாய், தெளிப்பான் இயக்கி நீர் பாய்ச்சவும்.',
    AppLang.hi: '{block} में पाइप और स्प्रिंकलर चालू करके पानी दें।',
    AppLang.en: 'Water {block} with the pipes and sprinklers.',
    AppLang.or: '{block}ରେ ପାଇପ ଓ ସ୍ପ୍ରିଙ୍କଲର ଚଲାଇ ପାଣି ଦିଅନ୍ତୁ।',
    AppLang.bn: '{block}-এ পাইপ ও স্প্রিংকলার চালিয়ে জল দিন।',
  }),
  Phrase('drain', {
    AppLang.ml:
        '{block}-ലെ ഓടയും ചാലും വൃത്തിയാക്കുക, വെള്ളം കെട്ടിനിൽക്കരുത്.',
    AppLang.ta: '{block}-இல் வாய்க்கால், கால்வாய்களை சுத்தம் செய்யவும், நீர் தேங்கக்கூடாது.',
    AppLang.hi: '{block} में नाली साफ़ करें, पानी रुकना नहीं चाहिए।',
    AppLang.en: 'Clear the drains in {block}; no water should stand.',
    AppLang.or: '{block}ରେ ନାଳ ସଫା କରନ୍ତୁ, ପାଣି ଜମିବା ଉଚିତ ନୁହେଁ।',
    AppLang.bn: '{block}-এ নালা পরিষ্কার করুন, জল যেন না জমে।',
  }),
  Phrase('shed', {
    AppLang.ml: 'ഷെഡും സ്റ്റോറും വൃത്തിയാക്കുക.',
    AppLang.ta: 'கொட்டகையும் கிடங்கையும் சுத்தம் செய்யவும்.',
    AppLang.hi: 'शेड और स्टोर साफ़ करें।',
    AppLang.en: 'Clean the shed and the store.',
    AppLang.or: 'ଶେଡ୍ ଓ ଷ୍ଟୋର ସଫା କରନ୍ତୁ।',
    AppLang.bn: 'শেড ও স্টোর পরিষ্কার করুন।',
  }),
  Phrase('machine', {
    AppLang.ml: 'മെഷീനും പമ്പും പ്രവർത്തിപ്പിക്കുക, എന്തെങ്കിലും കുഴപ്പമുണ്ടെങ്കിൽ ഉടനെ അറിയിക്കുക.',
    AppLang.ta:
        'இயந்திரம், பம்பை இயக்கவும்; ஏதேனும் கோளாறு இருந்தால் உடனே சொல்லவும்.',
    AppLang.hi: 'मशीन और पंप चलाएँ, कोई खराबी हो तो तुरंत बताएँ।',
    AppLang.en:
        'Run the machine and the pump; tell me at once if anything is wrong.',
    AppLang.or: 'ମେସିନ ଓ ପମ୍ପ ଚଲାନ୍ତୁ, କିଛି ଖରାପ ହେଲେ ତୁରନ୍ତ ଜଣାନ୍ତୁ।',
    AppLang.bn: 'মেশিন ও পাম্প চালান, কোনো গোলমাল হলে সঙ্গে সঙ্গে জানান।',
  }),
  Phrase('fence', {
    AppLang.ml: '{block}-ലെ വേലി നന്നാക്കുക.',
    AppLang.ta: '{block}-இல் வேலியை சரி செய்யவும்.',
    AppLang.hi: '{block} में बाड़ ठीक करें।',
    AppLang.en: 'Repair the fence in {block}.',
    AppLang.or: '{block}ରେ ବାଡ଼ ମରାମତି କରନ୍ତୁ।',
    AppLang.bn: '{block}-এ বেড়া মেরামত করুন।',
  }),
  Phrase('count', {
    AppLang.ml: '{block}-ലെ ചെടികളുടെ എണ്ണമെടുത്ത് പറയുക.',
    AppLang.ta: '{block}-இல் செடிகளை எண்ணி சொல்லவும்.',
    AppLang.hi: '{block} में पौधे गिनकर बताएँ।',
    AppLang.en: 'Count the plants in {block} and tell me.',
    AppLang.or: '{block}ରେ ଗଛ ଗଣି କୁହନ୍ତୁ।',
    AppLang.bn: '{block}-এ গাছ গুনে বলুন।',
  }),
  Phrase('come_office', {
    AppLang.ml: 'ഓഫീസിലേക്ക് വരിക.',
    AppLang.ta: 'அலுவலகத்திற்கு வரவும்.',
    AppLang.hi: 'ऑफ़िस में आइए।',
    AppLang.en: 'Come to the office.',
    AppLang.or: 'ଅଫିସକୁ ଆସନ୍ତୁ।',
    AppLang.bn: 'অফিসে আসুন।',
  }),
  Phrase('stop_rain', {
    AppLang.ml: 'മഴ കാരണം ഇന്ന് ജോലി നിർത്തുക.',
    AppLang.ta: 'மழை காரணமாக இன்று வேலையை நிறுத்தவும்.',
    AppLang.hi: 'बारिश के कारण आज काम बंद करें।',
    AppLang.en: 'Stop work today because of the rain.',
    AppLang.or: 'ବର୍ଷା ପାଇଁ ଆଜି କାମ ବନ୍ଦ କରନ୍ତୁ।',
    AppLang.bn: 'বৃষ্টির জন্য আজ কাজ বন্ধ করুন।',
  }),
];

const deadlines = <Phrase>[
  Phrase('now', {
    AppLang.ml: 'ഇപ്പോൾ തന്നെ ചെയ്യുക.',
    AppLang.ta: 'இப்போதே செய்யவும்.',
    AppLang.hi: 'अभी करें।',
    AppLang.en: 'Do it now.',
    AppLang.or: 'ଏବେ କରନ୍ତୁ।',
    AppLang.bn: 'এখনই করুন।',
  }),
  Phrase('hour1', {
    AppLang.ml: 'ഒരു മണിക്കൂറിനുള്ളിൽ തീർക്കണം.',
    AppLang.ta: 'ஒரு மணி நேரத்தில் முடிக்கவும்.',
    AppLang.hi: 'एक घंटे में पूरा करें।',
    AppLang.en: 'Finish within one hour.',
    AppLang.or: 'ଏକ ଘଣ୍ଟା ଭିତରେ ଶେଷ କରନ୍ତୁ।',
    AppLang.bn: 'এক ঘণ্টার মধ্যে শেষ করুন।',
  }),
  Phrase('hour2', {
    AppLang.ml: 'രണ്ട് മണിക്കൂറിനുള്ളിൽ തീർക്കണം.',
    AppLang.ta: 'இரண்டு மணி நேரத்தில் முடிக்கவும்.',
    AppLang.hi: 'दो घंटे में पूरा करें।',
    AppLang.en: 'Finish within two hours.',
    AppLang.or: 'ଦୁଇ ଘଣ୍ଟା ଭିତରେ ଶେଷ କରନ୍ତୁ।',
    AppLang.bn: 'দুই ঘণ্টার মধ্যে শেষ করুন।',
  }),
  Phrase('noon', {
    AppLang.ml: 'ഉച്ചയ്ക്ക് മുമ്പ് തീർക്കണം.',
    AppLang.ta: 'மதியத்துக்கு முன் முடிக்கவும்.',
    AppLang.hi: 'दोपहर से पहले पूरा करें।',
    AppLang.en: 'Finish before noon.',
    AppLang.or: 'ଦ୍ୱିପ୍ରହର ପୂର୍ବରୁ ଶେଷ କରନ୍ତୁ।',
    AppLang.bn: 'দুপুরের আগে শেষ করুন।',
  }),
  Phrase('evening', {
    AppLang.ml: 'വൈകുന്നേരത്തിന് മുമ്പ് തീർക്കണം.',
    AppLang.ta: 'மாலைக்குள் முடிக்கவும்.',
    AppLang.hi: 'शाम तक पूरा करें।',
    AppLang.en: 'Finish by evening.',
    AppLang.or: 'ସନ୍ଧ୍ୟା ସୁଦ୍ଧା ଶେଷ କରନ୍ତୁ।',
    AppLang.bn: 'সন্ধ্যার মধ্যে শেষ করুন।',
  }),
  Phrase('tomorrow', {
    AppLang.ml: 'നാളെ ചെയ്യുക.',
    AppLang.ta: 'நாளை செய்யவும்.',
    AppLang.hi: 'कल करें।',
    AppLang.en: 'Do it tomorrow.',
    AppLang.or: 'କାଲି କରନ୍ତୁ।',
    AppLang.bn: 'কাল করুন।',
  }),
  Phrase('afternoon', {
    AppLang.ml: 'ഉച്ചയ്ക്ക് ശേഷം ചെയ്യുക.',
    AppLang.ta: 'மதியத்திற்குப் பிறகு செய்யவும்.',
    AppLang.hi: 'दोपहर के बाद करें।',
    AppLang.en: 'Do it in the afternoon.',
    AppLang.or: 'ଦ୍ୱିପ୍ରହର ପରେ କରନ୍ତୁ।',
    AppLang.bn: 'দুপুরের পরে করুন।',
  }),
  Phrase('all_day', {
    AppLang.ml: 'ഇന്ന് മുഴുവൻ ഈ ജോലി ചെയ്യുക.',
    AppLang.ta: 'இன்று முழுவதும் இந்த வேலையை செய்யவும்.',
    AppLang.hi: 'आज पूरे दिन यही काम करें।',
    AppLang.en: 'Do this work all day today.',
    AppLang.or: 'ଆଜି ସାରା ଦିନ ଏହି କାମ କରନ୍ତୁ।',
    AppLang.bn: 'আজ সারাদিন এই কাজ করুন।',
  }),
  Phrase('tomorrow_morning', {
    AppLang.ml: 'നാളെ രാവിലെ ചെയ്യുക.',
    AppLang.ta: 'நாளை காலை செய்யவும்.',
    AppLang.hi: 'कल सुबह करें।',
    AppLang.en: 'Do it tomorrow morning.',
    AppLang.or: 'କାଲି ସକାଳେ କରନ୍ତୁ।',
    AppLang.bn: 'কাল সকালে করুন।',
  }),
  Phrase('two_days', {
    AppLang.ml: 'രണ്ട് ദിവസത്തിനുള്ളിൽ തീർക്കണം.',
    AppLang.ta: 'இரண்டு நாட்களில் முடிக்கவும்.',
    AppLang.hi: 'दो दिन में पूरा करें।',
    AppLang.en: 'Finish within two days.',
    AppLang.or: 'ଦୁଇ ଦିନ ଭିତରେ ଶେଷ କରନ୍ତୁ।',
    AppLang.bn: 'দুই দিনের মধ্যে শেষ করুন।',
  }),
  Phrase('this_week', {
    AppLang.ml: 'ഈ ആഴ്ചയ്ക്കുള്ളിൽ തീർക്കണം.',
    AppLang.ta: 'இந்த வாரத்திற்குள் முடிக்கவும்.',
    AppLang.hi: 'इस हफ़्ते के अंदर पूरा करें।',
    AppLang.en: 'Finish within this week.',
    AppLang.or: 'ଏହି ସପ୍ତାହ ଭିତରେ ଶେଷ କରନ୍ତୁ।',
    AppLang.bn: 'এই সপ্তাহের মধ্যে শেষ করুন।',
  }),
];

/// Notes added to an instruction (several can be picked).
const extras = <Phrase>[
  Phrase('safety', {
    AppLang.ml: 'മാസ്കും കയ്യുറയും ധരിക്കുക.',
    AppLang.ta: 'முகக்கவசம், கையுறை அணியவும்.',
    AppLang.hi: 'मास्क और दस्ताने पहनें।',
    AppLang.en: 'Wear a mask and gloves.',
    AppLang.or: 'ମାସ୍କ ଓ ଗ୍ଲୋଭସ୍ ପିନ୍ଧନ୍ତୁ।',
    AppLang.bn: 'মাস্ক ও গ্লাভস পরুন।',
  }),
  Phrase('wash_hands', {
    AppLang.ml: 'ജോലി കഴിഞ്ഞ് കയ്യും മുഖവും സോപ്പിട്ട് കഴുകുക.',
    AppLang.ta: 'வேலை முடிந்ததும் கை, முகத்தை சோப்பால் கழுவவும்.',
    AppLang.hi: 'काम के बाद हाथ-मुँह साबुन से धोएँ।',
    AppLang.en: 'Wash hands and face with soap after work.',
    AppLang.or: 'କାମ ପରେ ହାତ ମୁହଁ ସାବୁନରେ ଧୁଅନ୍ତୁ।',
    AppLang.bn: 'কাজের পরে হাত-মুখ সাবান দিয়ে ধুয়ে নিন।',
  }),
  Phrase('no_eat', {
    AppLang.ml: 'മരുന്നടിക്കുമ്പോൾ ഭക്ഷണം കഴിക്കുകയോ പുകവലിക്കുകയോ ചെയ്യരുത്.',
    AppLang.ta: 'தெளிக்கும்போது சாப்பிடவோ புகைக்கவோ கூடாது.',
    AppLang.hi: 'छिड़काव के समय कुछ न खाएँ, बीड़ी-सिगरेट न पिएँ।',
    AppLang.en: 'Do not eat or smoke while spraying.',
    AppLang.or: 'ଔଷଧ ସିଞ୍ଚନ ବେଳେ କିଛି ଖାଆନ୍ତୁ ନାହିଁ କି ଧୂମପାନ କରନ୍ତୁ ନାହିଁ।',
    AppLang.bn: 'স্প্রে করার সময় কিছু খাবেন না, ধূমপান করবেন না।',
  }),
  Phrase('children', {
    AppLang.ml: 'കുട്ടികളെ അടുത്തേക്ക് വരാൻ അനുവദിക്കരുത്.',
    AppLang.ta: 'குழந்தைகளை அருகில் வர விடாதீர்கள்.',
    AppLang.hi: 'बच्चों को पास न आने दें।',
    AppLang.en: 'Keep children away.',
    AppLang.or: 'ପିଲାମାନଙ୍କୁ ପାଖକୁ ଆସିବାକୁ ଦିଅନ୍ତୁ ନାହିଁ।',
    AppLang.bn: 'বাচ্চাদের কাছে আসতে দেবেন না।',
  }),
  Phrase('photo', {
    AppLang.ml: 'ജോലി കഴിഞ്ഞാൽ ഒരു ഫോട്ടോ എടുത്ത് അയയ്ക്കുക.',
    AppLang.ta: 'வேலை முடிந்ததும் ஒரு புகைப்படம் எடுத்து அனுப்பவும்.',
    AppLang.hi: 'काम पूरा होने पर एक फ़ोटो खींचकर भेजें।',
    AppLang.en: 'Send a photo when the work is done.',
    AppLang.or: 'କାମ ସରିଲେ ଗୋଟିଏ ଫଟୋ ଉଠାଇ ପଠାନ୍ତୁ।',
    AppLang.bn: 'কাজ শেষ হলে একটা ছবি তুলে পাঠান।',
  }),
  Phrase('report', {
    AppLang.ml: 'ജോലി കഴിഞ്ഞാൽ ഉടനെ അറിയിക്കുക.',
    AppLang.ta: 'வேலை முடிந்ததும் உடனே சொல்லவும்.',
    AppLang.hi: 'काम पूरा होते ही बताएँ।',
    AppLang.en: 'Tell me as soon as the work is done.',
    AppLang.or: 'କାମ ସରିବା ମାତ୍ରେ ଜଣାନ୍ତୁ।',
    AppLang.bn: 'কাজ শেষ হলেই জানান।',
  }),
  Phrase('careful', {
    AppLang.ml: 'ശ്രദ്ധിച്ച് ചെയ്യുക, ചെടികൾക്ക് കേട് വരുത്തരുത്.',
    AppLang.ta: 'கவனமாக செய்யவும், செடிகளை சேதப்படுத்தக்கூடாது.',
    AppLang.hi: 'ध्यान से करें, पौधों को नुकसान न हो।',
    AppLang.en: 'Work carefully; do not damage the plants.',
    AppLang.or: 'ଧ୍ୟାନ ଦେଇ କାମ କରନ୍ତୁ, ଗଛର କ୍ଷତି କରନ୍ତୁ ନାହିଁ।',
    AppLang.bn: 'সাবধানে কাজ করুন, গাছের ক্ষতি করবেন না।',
  }),
];

/// Deadline with a time or date the planter picks: {time} / {date}.
const timedDeadlines = <Phrase>[
  Phrase('by_time', {
    AppLang.ml: '{time}-ന് മുമ്പ് തീർക്കണം.',
    AppLang.ta: '{time}-க்கு முன் முடிக்கவும்.',
    AppLang.hi: '{time} से पहले पूरा करें।',
    AppLang.en: 'Finish before {time}.',
    AppLang.or: '{time} ପୂର୍ବରୁ ଶେଷ କରନ୍ତୁ।',
    AppLang.bn: '{time}-এর আগে শেষ করুন।',
  }),
  Phrase('on_date', {
    AppLang.ml: '{date}-ന് ചെയ്യുക.',
    AppLang.ta: '{date} அன்று செய்யவும்.',
    AppLang.hi: '{date} को करें।',
    AppLang.en: 'Do it on {date}.',
    AppLang.or: '{date} ରେ କରନ୍ତୁ।',
    AppLang.bn: '{date} তারিখে করুন।',
  }),
];

const replies = <Phrase>[
  Phrase('done', {
    AppLang.ml: 'ജോലി കഴിഞ്ഞു.',
    AppLang.ta: 'வேலை முடிந்தது.',
    AppLang.hi: 'काम हो गया।',
    AppLang.en: 'Work is done.',
    AppLang.or: 'କାମ ସରିଗଲା।',
    AppLang.bn: 'কাজ শেষ।',
  }),
  Phrase('started', {
    AppLang.ml: 'ജോലി തുടങ്ങി.',
    AppLang.ta: 'வேலை தொடங்கியது.',
    AppLang.hi: 'काम शुरू कर दिया।',
    AppLang.en: 'Started the work.',
    AppLang.or: 'କାମ ଆରମ୍ଭ କଲୁ।',
    AppLang.bn: 'কাজ শুরু করেছি।',
  }),
  Phrase('need_medicine', {
    AppLang.ml: 'മരുന്ന് വേണം.',
    AppLang.ta: 'மருந்து தேவை.',
    AppLang.hi: 'दवा चाहिए।',
    AppLang.en: 'Medicine is needed.',
    AppLang.or: 'ଔଷଧ ଦରକାର।',
    AppLang.bn: 'ওষুধ দরকার।',
  }),
  Phrase('need_tools', {
    AppLang.ml: 'പണിയായുധങ്ങൾ വേണം.',
    AppLang.ta: 'கருவிகள் தேவை.',
    AppLang.hi: 'औज़ार चाहिए।',
    AppLang.en: 'Tools are needed.',
    AppLang.or: 'ଯନ୍ତ୍ରପାତି ଦରକାର।',
    AppLang.bn: 'যন্ত্রপাতি দরকার।',
  }),
  Phrase('late', {
    AppLang.ml: 'വൈകും, വൈകുന്നേരം തീർക്കാം.',
    AppLang.ta: 'தாமதமாகும், மாலைக்குள் முடிப்போம்.',
    AppLang.hi: 'देर होगी, शाम तक पूरा करेंगे।',
    AppLang.en: 'Will be late, will finish by evening.',
    AppLang.or: 'ଡେରି ହେବ, ସନ୍ଧ୍ୟା ସୁଦ୍ଧା ଶେଷ କରିବୁ।',
    AppLang.bn: 'দেরি হবে, সন্ধ্যার মধ্যে শেষ করব।',
  }),
  Phrase('problem', {
    AppLang.ml: 'ഒരു പ്രശ്നമുണ്ട്, ദയവായി വരിക.',
    AppLang.ta: 'ஒரு பிரச்சனை உள்ளது, தயவுசெய்து வாருங்கள்.',
    AppLang.hi: 'एक समस्या है, कृपया आइए।',
    AppLang.en: 'There is a problem, please come.',
    AppLang.or: 'ଗୋଟିଏ ସମସ୍ୟା ଅଛି, ଦୟାକରି ଆସନ୍ତୁ।',
    AppLang.bn: 'একটা সমস্যা আছে, দয়া করে আসুন।',
  }),
];

/// Builds the message in all app languages.
///
/// [time] and [date] fill a deadline from [timedDeadlines]; [extras]
/// are added after the deadline in the order given.
Map<AppLang, String> composeInstruction(
  Phrase instruction, {
  String block = '',
  Phrase? deadline,
  List<Phrase> extras = const [],
  String time = '',
  String date = '',
}) => {
  for (final l in AppLang.values)
    l: [
      instruction.render(l, block: block),
      if (deadline != null)
        deadline
            .render(l)
            .replaceAll('{time}', time)
            .replaceAll('{date}', date),
      for (final e in extras)
        // The spray phrase already asks for a mask and gloves.
        if (!(e.id == 'safety' && instruction.id == 'spray')) e.render(l),
    ].join(' '),
};

Map<AppLang, String> composeReply(Phrase reply) => {
  for (final l in AppLang.values) l: reply.render(l),
};
