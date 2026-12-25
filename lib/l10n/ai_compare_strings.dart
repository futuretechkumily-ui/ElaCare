import 'strings.dart';

/// AI compare of two history photo sets (lib/screens/history/history_ai_compare.dart).
const Map<String, Map<AppLang, String>> aiCompareStrings = {
  'aicmp.title': {
    AppLang.ml: 'AI താരതമ്യം',
    AppLang.ta: 'AI ஒப்பீடு',
    AppLang.hi: 'AI तुलना',
    AppLang.en: 'AI compare',
  },
  'aicmp.help': {
    AppLang.ml: 'ഈ രണ്ട് ദിവസത്തെ ഫോട്ടോകൾ തമ്മിൽ എന്ത് മാറി എന്ന് AI പറയും: പുതിയ ചിനപ്പ്, ഇലയുടെ നിറം, രോഗലക്ഷണം, ശരം. ഇതിനിടയിൽ ചെയ്ത മരുന്നും വളവും കൂടി നോക്കും.',
    AppLang.ta: 'இந்த இரண்டு நாள் படங்களுக்கிடையே என்ன மாறியது என்று AI சொல்லும்: புதிய தூர், இலை நிறம், நோய் அறிகுறி, பூங்கொத்து. இடையில் செய்த மருந்து, உரமும் பார்க்கும்.',
    AppLang.hi: 'AI बताएगा कि इन दो दिनों की फ़ोटो में क्या बदला: नए कल्ले, पत्तों का रंग, रोग के लक्षण, फूल की डाली। बीच में दी गई दवा और खाद भी देखेगा।',
    AppLang.en: 'AI tells what changed between these two days: new tillers, leaf colour, signs of disease, panicles. It also looks at the sprays and fertiliser in between.',
  },
  'aicmp.ask': {
    AppLang.ml: 'AI-യോട് ചോദിക്കുക',
    AppLang.ta: 'AI-யிடம் கேள்',
    AppLang.hi: 'AI से पूछें',
    AppLang.en: 'Ask AI',
  },
  'aicmp.askAgain': {
    AppLang.ml: 'വീണ്ടും ചോദിക്കുക',
    AppLang.ta: 'மீண்டும் கேள்',
    AppLang.hi: 'फिर से पूछें',
    AppLang.en: 'Ask again',
  },
  'aicmp.working': {
    AppLang.ml: 'AI ഫോട്ടോകൾ നോക്കുന്നു… ഒരു മിനിറ്റ് വരെ എടുക്കാം',
    AppLang.ta: 'AI படங்களைப் பார்க்கிறது… ஒரு நிமிடம் வரை ஆகலாம்',
    AppLang.hi: 'AI फ़ोटो देख रहा है… एक मिनट तक लग सकता है',
    AppLang.en: 'AI is looking at the photos… this can take up to a minute',
  },
  'aicmp.noPlan': {
    AppLang.ml: 'AI താരതമ്യം trial-ലും paid പ്ലാനിലും മാത്രം',
    AppLang.ta: 'AI ஒப்பீடு trial மற்றும் paid திட்டத்தில் மட்டும்',
    AppLang.hi: 'AI तुलना केवल trial और paid प्लान में',
    AppLang.en: 'AI compare is only in the trial and paid plans',
  },
  'aicmp.limit': {
    AppLang.ml: 'ഈ മാസത്തെ AI താരതമ്യം കഴിഞ്ഞു. അടുത്ത മാസം വീണ്ടും കിട്ടും',
    AppLang.ta:
        'இந்த மாத AI ஒப்பீடு முடிந்தது. அடுத்த மாதம் மீண்டும் கிடைக்கும்',
    AppLang.hi: 'इस महीने की AI तुलना पूरी हो गई। अगले महीने फिर मिलेगी',
    AppLang.en:
        'This month\'s AI compares are used up. You get more next month',
  },
  'aicmp.left': {
    AppLang.ml: 'ഈ മാസം ബാക്കി: {n} / {max}',
    AppLang.ta: 'இந்த மாதம் மீதி: {n} / {max}',
    AppLang.hi: 'इस महीने बाकी: {n} / {max}',
    AppLang.en: 'Left this month: {n} of {max}',
  },
  'aicmp.confirmTitle': {
    AppLang.ml: 'AI-യോട് ചോദിക്കട്ടേ?',
    AppLang.ta: 'AI-யிடம் கேட்கலாமா?',
    AppLang.hi: 'AI से पूछें?',
    AppLang.en: 'Ask AI?',
  },
  'aicmp.confirm': {
    AppLang.ml: 'ഫോട്ടോകൾ AI-ക്ക് അയക്കും. ഇതിന് ഇന്റർനെറ്റ് വേണം.',
    AppLang.ta: 'படங்கள் AI-க்கு அனுப்பப்படும். இணையம் தேவை.',
    AppLang.hi: 'फ़ोटो AI को भेजी जाएंगी। इंटरनेट चाहिए।',
    AppLang.en: 'The photos are sent to the AI. This needs the internet.',
  },
  'aicmp.confirmLeft': {
    AppLang.ml: 'ഫോട്ടോകൾ AI-ക്ക് അയക്കും. ഈ മാസം {max}-ൽ {n} എണ്ണം ബാക്കിയുണ്ട്; ഇത് ഒന്ന് എടുക്കും.',
    AppLang.ta: 'படங்கள் AI-க்கு அனுப்பப்படும். இந்த மாதம் {max}-ல் {n} மீதி; இது ஒன்றை எடுக்கும்.',
    AppLang.hi: 'फ़ोटो AI को भेजी जाएंगी। इस महीने {max} में से {n} बाकी हैं; इसमें एक लगेगी।',
    AppLang.en: 'The photos are sent to the AI. You have {n} of {max} left this month; this uses one.',
  },
  'aicmp.cancel': {
    AppLang.ml: 'വേണ്ട',
    AppLang.ta: 'வேண்டாம்',
    AppLang.hi: 'रद्द करें',
    AppLang.en: 'Cancel',
  },
  'aicmp.pending': {
    AppLang.ml:
        'ഫോട്ടോകൾ ഇനിയും അപ്‌ലോഡ് ആയിട്ടില്ല. ഇന്റർനെറ്റ് വന്ന ശേഷം ശ്രമിക്കുക',
    AppLang.ta: 'படங்கள் இன்னும் பதிவேற்றப்படவில்லை. இணையம் வந்த பின் முயலவும்',
    AppLang.hi: 'फ़ोटो अभी अपलोड नहीं हुई हैं। इंटरनेट आने के बाद कोशिश करें',
    AppLang.en:
        'The photos are not uploaded yet. Try again when you are online',
  },
  'aicmp.sampleLabel': {
    AppLang.ml: 'മാതൃക മാത്രം (ഡെമോ). യഥാർത്ഥ AI ഉത്തരമല്ല',
    AppLang.ta: 'மாதிரி மட்டும் (டெமோ). உண்மையான AI பதில் அல்ல',
    AppLang.hi: 'केवल नमूना (डेमो)। असली AI जवाब नहीं',
    AppLang.en: 'Sample only (demo). Not a real AI answer',
  },
  'aicmp.notSame': {
    AppLang.ml: 'ഈ രണ്ട് ഫോട്ടോകൾ ഒരേ ചെടിയുടേതായി തോന്നുന്നില്ല. ഒരേ സ്ഥലത്ത് നിന്ന് എടുക്കുക',
    AppLang.ta: 'இந்த இரண்டு படங்களும் ஒரே செடியாகத் தெரியவில்லை. ஒரே இடத்தில் இருந்து எடுக்கவும்',
    AppLang.hi: 'ये दो फ़ोटो एक ही पौधे की नहीं लगतीं। एक ही जगह से लें',
    AppLang.en: 'These two photos do not look like the same plant. Take them from the same spot',
  },
  'aicmp.notPlant': {
    AppLang.ml: 'ഫോട്ടോയിൽ ചെടി വ്യക്തമല്ല',
    AppLang.ta: 'படத்தில் செடி தெளிவாக இல்லை',
    AppLang.hi: 'फ़ोटो में पौधा साफ़ नहीं है',
    AppLang.en: 'The plant is not clear in the photo',
  },
  'aicmp.part.wholeClump': {
    AppLang.ml: 'മുഴുവൻ ചുവട്',
    AppLang.ta: 'முழு தூர்',
    AppLang.hi: 'पूरा झुंड',
    AppLang.en: 'Whole clump',
  },
  'aicmp.part.stemBase': {
    AppLang.ml: 'തണ്ടിന്റെ ചുവട്',
    AppLang.ta: 'தண்டின் அடி',
    AppLang.hi: 'तने का निचला भाग',
    AppLang.en: 'Stem base',
  },
  'aicmp.part.panicle': {
    AppLang.ml: 'ശരം',
    AppLang.ta: 'பூங்கொத்து',
    AppLang.hi: 'फूल की डाली',
    AppLang.en: 'Panicles',
  },
  'aicmp.part.leaves': {
    AppLang.ml: 'ഇലകൾ',
    AppLang.ta: 'இலைகள்',
    AppLang.hi: 'पत्ते',
    AppLang.en: 'Leaves',
  },
  'aicmp.part.soil': {
    AppLang.ml: 'മണ്ണ് / പുതയിടൽ',
    AppLang.ta: 'மண் / மூடாக்கு',
    AppLang.hi: 'मिट्टी / मल्च',
    AppLang.en: 'Soil / mulch',
  },
  'aicmp.part.other': {
    AppLang.ml: 'മറ്റുള്ളവ',
    AppLang.ta: 'மற்றவை',
    AppLang.hi: 'अन्य',
    AppLang.en: 'Other',
  },
  'aicmp.trend.better': {
    AppLang.ml: 'മെച്ചപ്പെട്ടു',
    AppLang.ta: 'மேம்பட்டது',
    AppLang.hi: 'बेहतर',
    AppLang.en: 'Better',
  },
  'aicmp.trend.same': {
    AppLang.ml: 'മാറ്റമില്ല',
    AppLang.ta: 'மாற்றமில்லை',
    AppLang.hi: 'वैसा ही',
    AppLang.en: 'Same',
  },
  'aicmp.trend.worse': {
    AppLang.ml: 'മോശമായി',
    AppLang.ta: 'மோசமானது',
    AppLang.hi: 'खराब हुआ',
    AppLang.en: 'Worse',
  },
  'aicmp.trend.unclear': {
    AppLang.ml: 'വ്യക്തമല്ല',
    AppLang.ta: 'தெளிவில்லை',
    AppLang.hi: 'साफ़ नहीं',
    AppLang.en: 'Unclear',
  },
  'aicmp.watch': {
    AppLang.ml: 'ശ്രദ്ധിക്കേണ്ടത്',
    AppLang.ta: 'கவனிக்க வேண்டியது',
    AppLang.hi: 'ध्यान दें',
    AppLang.en: 'Keep an eye on',
  },
  'aicmp.next': {
    AppLang.ml: 'അടുത്തതായി',
    AppLang.ta: 'அடுத்து',
    AppLang.hi: 'आगे क्या करें',
    AppLang.en: 'Next',
  },
  'aicmp.confidence': {
    AppLang.ml: 'ഉറപ്പ്',
    AppLang.ta: 'உறுதி',
    AppLang.hi: 'भरोसा',
    AppLang.en: 'Confidence',
  },
  'aicmp.conf.low': {
    AppLang.ml: 'കുറവ്',
    AppLang.ta: 'குறைவு',
    AppLang.hi: 'कम',
    AppLang.en: 'low',
  },
  'aicmp.conf.medium': {
    AppLang.ml: 'ഇടത്തരം',
    AppLang.ta: 'நடுத்தரம்',
    AppLang.hi: 'मध्यम',
    AppLang.en: 'medium',
  },
  'aicmp.conf.high': {
    AppLang.ml: 'കൂടുതൽ',
    AppLang.ta: 'அதிகம்',
    AppLang.hi: 'ज़्यादा',
    AppLang.en: 'high',
  },
  'aicmp.disclaimer': {
    AppLang.ml: 'AI തെറ്റാം. മരുന്നോ വളമോ മാറ്റും മുമ്പ് അഡ്വൈസറോട് ചോദിക്കുക.',
    AppLang.ta:
        'AI தவறலாம். மருந்து அல்லது உரத்தை மாற்றும் முன் ஆலோசகரிடம் கேளுங்கள்.',
    AppLang.hi: 'AI गलत हो सकता है। दवा या खाद बदलने से पहले सलाहकार से पूछें।',
    AppLang.en: 'AI can be wrong. Ask your advisor before changing a spray or fertiliser.',
  },
  'aicmp.sample.summary': {
    AppLang.ml: 'ചുവട് കൂടുതൽ നിറഞ്ഞു, പുതിയ രണ്ട് ചിനപ്പുകൾ കാണുന്നു. ചില താഴത്തെ ഇലകൾ മഞ്ഞളിച്ചിട്ടുണ്ട്.',
    AppLang.ta: 'தூர் நிறைந்துள்ளது, இரண்டு புதிய தூர்கள் தெரிகின்றன. சில கீழ் இலைகள் மஞ்சளாகியுள்ளன.',
    AppLang.hi: 'झुंड भरा हुआ है, दो नए कल्ले दिख रहे हैं। कुछ निचले पत्ते पीले हुए हैं।',
    AppLang.en: 'The clump is fuller and two new tillers show. Some lower leaves have turned yellow.',
  },
  'aicmp.sample.c1': {
    AppLang.ml: 'രണ്ട് പുതിയ ചിനപ്പുകൾ',
    AppLang.ta: 'இரண்டு புதிய தூர்கள்',
    AppLang.hi: 'दो नए कल्ले',
    AppLang.en: 'Two new tillers',
  },
  'aicmp.sample.c2': {
    AppLang.ml: 'താഴത്തെ ചില ഇലകൾ മഞ്ഞളിച്ചു',
    AppLang.ta: 'சில கீழ் இலைகள் மஞ்சளாயின',
    AppLang.hi: 'कुछ निचले पत्ते पीले हुए',
    AppLang.en: 'Some lower leaves turned yellow',
  },
  'aicmp.sample.w1': {
    AppLang.ml: 'മഞ്ഞളിപ്പ് മുകളിലെ ഇലകളിലേക്ക് പടരുന്നുണ്ടോ',
    AppLang.ta: 'மஞ்சள் மேல் இலைகளுக்கு பரவுகிறதா',
    AppLang.hi: 'क्या पीलापन ऊपर के पत्तों तक फैल रहा है',
    AppLang.en: 'Whether the yellowing spreads to upper leaves',
  },
  'aicmp.sample.next': {
    AppLang.ml: 'അടുത്ത ഫോട്ടോയിൽ വീണ്ടും നോക്കുക. മഞ്ഞളിപ്പ് കൂടിയാൽ അഡ്വൈസറോട് ചോദിക്കുക.',
    AppLang.ta: 'அடுத்த படத்தில் மீண்டும் பாருங்கள். மஞ்சள் அதிகரித்தால் ஆலோசகரிடம் கேளுங்கள்.',
    AppLang.hi: 'अगली फ़ोटो में फिर देखें। पीलापन बढ़े तो सलाहकार से पूछें।',
    AppLang.en: 'Check again in the next photo. If the yellowing grows, ask your advisor.',
  },
};
