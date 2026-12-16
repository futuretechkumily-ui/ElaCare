import 'strings.dart';

/// Strings for the extra photos the crop doctor asks for (`view.NAME` is the
/// title, `view.NAME.how` tells the farmer how to take it).
const Map<String, Map<AppLang, String>> photoViewStrings = {
  'ai.needMore': {
    AppLang.ml: 'കൃത്യമായി പറയാൻ കൂടുതൽ ഫോട്ടോ വേണം',
    AppLang.ta: 'சரியாகச் சொல்ல இன்னும் படங்கள் வேண்டும்',
    AppLang.hi: 'पक्का बताने के लिए और फ़ोटो चाहिए',
    AppLang.en: 'More photos needed to be sure',
  },
  'ai.needMoreHint': {
    AppLang.ml: 'ഒരു ഫോട്ടോയിൽ നിന്ന് ഈ രോഗങ്ങളെ വേർതിരിച്ചറിയാൻ കഴിയുന്നില്ല. താഴെ പറയുന്ന ഫോട്ടോകൾ എടുത്ത് വീണ്ടും പരിശോധിക്കുക.',
    AppLang.ta: 'ஒரு படத்தில் இருந்து இந்த நோய்களை வேறுபடுத்த முடியவில்லை. கீழே உள்ள படங்களை எடுத்து மீண்டும் சோதிக்கவும்.',
    AppLang.hi: 'एक फ़ोटो से इन रोगों में फ़र्क नहीं हो पा रहा। नीचे बताई फ़ोटो लेकर फिर से जाँचें।',
    AppLang.en: 'One photo is not enough to tell these problems apart. Take the photos below and check again.',
  },
  'ai.firstGuess': {
    AppLang.ml: 'ഇപ്പോഴത്തെ ഊഹം (ഉറപ്പില്ല)',
    AppLang.ta: 'தற்போதைய ஊகம் (உறுதி இல்லை)',
    AppLang.hi: 'अभी का अनुमान (पक्का नहीं)',
    AppLang.en: 'First guess (not sure yet)',
  },
  'ai.recheck': {
    AppLang.ml: 'എല്ലാ ഫോട്ടോയും വെച്ച് വീണ്ടും പരിശോധിക്കുക',
    AppLang.ta: 'எல்லா படங்களுடன் மீண்டும் சோதிக்கவும்',
    AppLang.hi: 'सभी फ़ोटो के साथ फिर से जाँचें',
    AppLang.en: 'Check again with all photos',
  },
  'ai.recheckHint': {
    AppLang.ml: 'കുറഞ്ഞത് ഒരു ഫോട്ടോ കൂടി ചേർക്കുക',
    AppLang.ta: 'குறைந்தது இன்னும் ஒரு படம் சேர்க்கவும்',
    AppLang.hi: 'कम से कम एक फ़ोटो और जोड़ें',
    AppLang.en: 'Add at least one more photo',
  },
  'ai.takePhoto': {
    AppLang.ml: 'ഫോട്ടോ എടുക്കുക',
    AppLang.ta: 'படம் எடு',
    AppLang.hi: 'फ़ोटो लें',
    AppLang.en: 'Take photo',
  },
  'ai.sampleWhy': {
    AppLang.ml: 'ഡെമോ: ഈ ഭാഗം കണ്ടാൽ രണ്ട് രോഗങ്ങളെയും വേർതിരിച്ചറിയാം',
    AppLang.ta:
        'டெமோ: இந்தப் பகுதியைப் பார்த்தால் இரண்டு நோய்களையும் வேறுபடுத்தலாம்',
    AppLang.hi: 'डेमो: यह हिस्सा देखकर दोनों रोगों में फ़र्क किया जा सकता है',
    AppLang.en: 'Demo: this part shows which of the two problems it is',
  },
  'view.leafTop': {
    AppLang.ml: 'ഇലയുടെ മുകൾഭാഗം',
    AppLang.ta: 'இலையின் மேல்பக்கம்',
    AppLang.hi: 'पत्ते का ऊपरी भाग',
    AppLang.en: 'Leaf, upper side',
  },
  'view.leafTop.how': {
    AppLang.ml: 'പാടുകളുള്ള ഒരു മുഴുവൻ ഇല, അടുത്തുനിന്ന്, വെളിച്ചത്തിൽ',
    AppLang.ta: 'புள்ளிகள் உள்ள ஒரு முழு இலை, அருகிலிருந்து, வெளிச்சத்தில்',
    AppLang.hi: 'धब्बों वाला एक पूरा पत्ता, पास से, रोशनी में',
    AppLang.en: 'One whole affected leaf, close up, in good light',
  },
  'view.leafUnder': {
    AppLang.ml: 'ഇലയുടെ അടിഭാഗം',
    AppLang.ta: 'இலையின் அடிப்பக்கம்',
    AppLang.hi: 'पत्ते का निचला भाग',
    AppLang.en: 'Underside of the leaf',
  },
  'view.leafUnder.how': {
    AppLang.ml: 'ഇല മറിച്ചുപിടിച്ച് അടിവശം വളരെ അടുത്തുനിന്ന് (ചിലന്തിവല, പ്രാണികൾ, പൊടി കാണണം)',
    AppLang.ta: 'இலையைத் திருப்பி அடிப்பக்கம் மிக அருகிலிருந்து (வலை, பூச்சிகள், தூள் தெரிய வேண்டும்)',
    AppLang.hi: 'पत्ता पलटकर निचला भाग बहुत पास से (जाला, कीड़े, पाउडर दिखे)',
    AppLang.en: 'Turn the leaf over, very close (webbing, insects or powder should show)',
  },
  'view.youngLeaf': {
    AppLang.ml: 'പുതിയ ഇളം ഇല',
    AppLang.ta: 'புதிய இளம் இலை',
    AppLang.hi: 'नया कोमल पत्ता',
    AppLang.en: 'Newest young leaf',
  },
  'view.youngLeaf.how': {
    AppLang.ml: 'ചിമ്പിന്റെ മുകളിൽ ചുരുണ്ടിരിക്കുന്ന / പുതുതായി വിരിഞ്ഞ ഇല, അടുത്തുനിന്ന്',
    AppLang.ta: 'தண்டின் மேல் சுருண்ட / புதிதாக விரிந்த இலை, அருகிலிருந்து',
    AppLang.hi: 'तने के ऊपर मुड़ा हुआ / नया खुला पत्ता, पास से',
    AppLang.en:
        'The rolled or just-opened leaf at the top of the tiller, close up',
  },
  'view.wholeClump': {
    AppLang.ml: 'മുഴുവൻ ചുവട് (കൂട്ടം)',
    AppLang.ta: 'முழு செடி (கொத்து)',
    AppLang.hi: 'पूरा पौधा (झुंड)',
    AppLang.en: 'Whole clump',
  },
  'view.wholeClump.how': {
    AppLang.ml: '2–3 അടി മാറിനിന്ന് ചെടി മുഴുവനായി കാണുന്ന ഫോട്ടോ',
    AppLang.ta: '2–3 அடி தள்ளி நின்று செடி முழுதும் தெரியும் படம்',
    AppLang.hi: '2–3 कदम दूर से पूरा पौधा दिखे ऐसी फ़ोटो',
    AppLang.en: 'Step back 2–3 steps so the whole plant is in the photo',
  },
  'view.stemBase': {
    AppLang.ml: 'ചിമ്പിന്റെ ചുവട് (മണ്ണിനോട് ചേർന്ന്)',
    AppLang.ta: 'தண்டின் அடிப்பகுதி (மண்ணை ஒட்டி)',
    AppLang.hi: 'तने का निचला भाग (मिट्टी के पास)',
    AppLang.en: 'Base of the tiller (at soil level)',
  },
  'view.stemBase.how': {
    AppLang.ml: 'ചപ്പുചവറുകൾ മാറ്റി, ചിമ്പ് / വള്ളി മണ്ണിനോട് ചേരുന്ന ഭാഗം അടുത്തുനിന്ന് (ദ്വാരം, അഴുകൽ, നിറം മാറ്റം കാണണം)',
    AppLang.ta: 'குப்பைகளை அகற்றி, தண்டு / கொடி மண்ணை ஒட்டும் இடம் அருகிலிருந்து (துளை, அழுகல், நிற மாற்றம் தெரிய வேண்டும்)',
    AppLang.hi: 'कचरा हटाकर, तना / बेल जहाँ मिट्टी से मिलती है, पास से (छेद, सड़न, रंग बदलाव दिखे)',
    AppLang.en: 'Clear the litter; close up of where the tiller or vine meets the soil (holes, rot, colour change)',
  },
  'view.stemCut': {
    AppLang.ml: 'ചിമ്പ് നെടുകെ കീറിയത്',
    AppLang.ta: 'தண்டை நீளவாக்கில் பிளந்தது',
    AppLang.hi: 'तना लंबाई में चीरा हुआ',
    AppLang.en: 'Tiller split open',
  },
  'view.stemCut.how': {
    AppLang.ml: 'രോഗമുള്ള ഒരു ചിമ്പ് / ഇളംതണ്ട് നെടുകെ കീറി ഉൾഭാഗം (പുഴു, തുരന്ന വഴി, തവിട്ട് നിറം)',
    AppLang.ta: 'நோயுற்ற ஒரு தண்டை நீளவாக்கில் பிளந்து உள்பகுதி (புழு, துளைத்த பாதை, பழுப்பு நிறம்)',
    AppLang.hi: 'रोगी तना लंबाई में चीरकर अंदर का भाग (इल्ली, सुरंग, भूरा रंग)',
    AppLang.en: 'Split one affected tiller or shoot lengthwise and show the inside (larva, tunnel, brown streaks)',
  },
  'view.panicle': {
    AppLang.ml: 'ശരം / തിരി',
    AppLang.ta: 'கதிர் / காம்பு',
    AppLang.hi: 'पुष्पगुच्छ / बाली',
    AppLang.en: 'Panicle / spike',
  },
  'view.panicle.how': {
    AppLang.ml: 'ഒരു ശരം (കുരുമുളകിൽ തിരി) മുഴുവനായി, ഉണങ്ങിയ / കൊത്തിയ ഭാഗം വ്യക്തമായി',
    AppLang.ta:
        'ஒரு கதிர் (மிளகில் காம்பு) முழுவதும், காய்ந்த / துளைத்த பகுதி தெளிவாக',
    AppLang.hi:
        'एक पूरा पुष्पगुच्छ (काली मिर्च में बाली), सूखा / छेदा हिस्सा साफ़',
    AppLang.en:
        'One whole panicle (pepper spike), with the dry or bored part clear',
  },
  'view.capsule': {
    AppLang.ml: 'കായകൾ അടുത്തുനിന്ന്',
    AppLang.ta: 'காய்கள் அருகிலிருந்து',
    AppLang.hi: 'फलियाँ पास से',
    AppLang.en: 'Capsules close up',
  },
  'view.capsule.how': {
    AppLang.ml: 'രോഗമുള്ള കായകൾ (കുരുമുളക് മണികൾ) വളരെ അടുത്തുനിന്ന്, പുറംതൊലി വ്യക്തമായി',
    AppLang.ta:
        'நோயுற்ற காய்கள் (மிளகு மணிகள்) மிக அருகிலிருந்து, தோல் தெளிவாக',
    AppLang.hi: 'रोगी फलियाँ (काली मिर्च के दाने) बहुत पास से, छिलका साफ़',
    AppLang.en:
        'Affected capsules (pepper berries) very close, skin clearly visible',
  },
  'view.capsuleCut': {
    AppLang.ml: 'കായ മുറിച്ചത്',
    AppLang.ta: 'காயை வெட்டியது',
    AppLang.hi: 'फली काटकर',
    AppLang.en: 'Capsule cut open',
  },
  'view.capsuleCut.how': {
    AppLang.ml:
        'രോഗമുള്ള ഒരു കായ നടുവെ മുറിച്ച് ഉൾഭാഗം (പുഴു, കറുത്ത വിത്ത്, പൊള്ള)',
    AppLang.ta:
        'நோயுற்ற ஒரு காயை நடுவில் வெட்டி உள்பகுதி (புழு, கருப்பு விதை, வெற்று)',
    AppLang.hi: 'एक रोगी फली बीच से काटकर अंदर का भाग (इल्ली, काले बीज, खोखला)',
    AppLang.en: 'Cut one affected capsule or berry in half and show the inside (larva, black seeds, hollow)',
  },
  'view.root': {
    AppLang.ml: 'വേരുകൾ',
    AppLang.ta: 'வேர்கள்',
    AppLang.hi: 'जड़ें',
    AppLang.en: 'Roots',
  },
  'view.root.how': {
    AppLang.ml: 'ചുവട്ടിലെ മണ്ണ് അല്പം മാറ്റി കുറച്ച് വേര് എടുത്ത്, മണ്ണ് കഴുകി അടുത്തുനിന്ന് (മുഴകൾ, പുഴുക്കൾ, അഴുകൽ)',
    AppLang.ta: 'அடி மண்ணை சற்று நீக்கி சில வேர்களை எடுத்து, மண் கழுவி அருகிலிருந்து (முடிச்சுகள், புழுக்கள், அழுகல்)',
    AppLang.hi: 'जड़ के पास की मिट्टी हटाकर कुछ जड़ें निकालें, मिट्टी धोकर पास से (गाँठें, इल्लियाँ, सड़न)',
    AppLang.en: 'Dig a little at the base, pull some roots, wash off the soil, close up (knots, grubs, rot)',
  },
  'view.rhizome': {
    AppLang.ml: 'കിഴങ്ങ് (റൈസോം)',
    AppLang.ta: 'கிழங்கு (ரைசோம்)',
    AppLang.hi: 'प्रकंद (राइज़ोम)',
    AppLang.en: 'Rhizome',
  },
  'view.rhizome.how': {
    AppLang.ml:
        'ചുവട്ടിലെ മണ്ണ് മാറ്റി കിഴങ്ങ് കാണുന്ന ഫോട്ടോ (മൃദുവായ / അഴുകിയ ഭാഗം)',
    AppLang.ta:
        'அடி மண்ணை நீக்கி கிழங்கு தெரியும் படம் (மென்மையான / அழுகிய பகுதி)',
    AppLang.hi: 'जड़ की मिट्टी हटाकर प्रकंद दिखे ऐसी फ़ोटो (नरम / सड़ा हिस्सा)',
    AppLang.en: 'Clear the soil at the base so the rhizome shows (soft or rotten parts)',
  },
};
