import 'strings.dart';

/// Strings for AI photo diagnosis.
const Map<String, Map<AppLang, String>> aiStrings = {
  'ai.title': {
    AppLang.ml: 'ഫോട്ടോ വഴി പരിശോധന (AI)',
    AppLang.ta: 'புகைப்படம் மூலம் சோதனை (AI)',
    AppLang.hi: 'फ़ोटो से जाँच (AI)',
    AppLang.en: 'Check with a photo (AI)',
  },
  'ai.hint': {
    AppLang.ml: 'രോഗം ബാധിച്ച ഭാഗത്തിന്റെ അടുത്തുനിന്നുള്ള വ്യക്തമായ 1–3 ഫോട്ടോ എടുക്കുക',
    AppLang.ta:
        'பாதிக்கப்பட்ட பகுதியின் அருகிலிருந்து தெளிவான 1–3 படங்கள் எடுக்கவும்',
    AppLang.hi: 'प्रभावित हिस्से की पास से 1–3 साफ़ फ़ोटो लें',
    AppLang.en: 'Take 1–3 clear close-up photos of the affected part',
  },
  'ai.check': {
    AppLang.ml: 'പരിശോധിക്കുക',
    AppLang.ta: 'சோதிக்கவும்',
    AppLang.hi: 'जाँचें',
    AppLang.en: 'Check',
  },
  'ai.result': {
    AppLang.ml: 'സാധ്യതയുള്ള പ്രശ്നങ്ങൾ',
    AppLang.ta: 'சாத்தியமான பிரச்சினைகள்',
    AppLang.hi: 'संभावित समस्याएँ',
    AppLang.en: 'Possible problems',
  },
  'ai.notPlant': {
    AppLang.ml: 'ഫോട്ടോയിൽ ഏലമോ കുരുമുളകോ വ്യക്തമല്ല. വീണ്ടും എടുക്കുക.',
    AppLang.ta:
        'படத்தில் ஏலம் அல்லது மிளகு தெளிவாக இல்லை. மீண்டும் எடுக்கவும்.',
    AppLang.hi: 'फ़ोटो में इलायची या काली मिर्च साफ़ नहीं दिख रही। फिर से लें।',
    AppLang.en:
        'No cardamom or pepper plant is clear in the photo. Please retake.',
  },
  'ai.healthy': {
    AppLang.ml: 'വ്യക്തമായ രോഗലക്ഷണങ്ങൾ കണ്ടില്ല',
    AppLang.ta: 'தெளிவான நோய் அறிகுறிகள் இல்லை',
    AppLang.hi: 'कोई साफ़ रोग लक्षण नहीं दिखे',
    AppLang.en: 'No clear signs of disease found',
  },
  'ai.disclaimer': {
    AppLang.ml: 'ഇത് AI നിർദ്ദേശം മാത്രമാണ്. മരുന്ന് തളിക്കുന്നതിന് മുൻപ് വിദഗ്ധനോട് ഉറപ്പാക്കുക.',
    AppLang.ta: 'இது AI பரிந்துரை மட்டுமே. மருந்து தெளிக்கும் முன் நிபுணரிடம் உறுதி செய்யவும்.',
    AppLang.hi:
        'यह केवल AI सुझाव है। दवा छिड़कने से पहले विशेषज्ञ से पुष्टि करें।',
    AppLang.en: 'This is an AI suggestion only. Confirm with an expert before spraying.',
  },
  'ai.sample': {
    AppLang.ml: 'ഡെമോ: ഇത് സാമ്പിൾ ഫലമാണ്, യഥാർത്ഥ AI പരിശോധനയല്ല',
    AppLang.ta: 'டெமோ: இது மாதிரி முடிவு, உண்மையான AI சோதனை அல்ல',
    AppLang.hi: 'डेमो: यह नमूना परिणाम है, असली AI जाँच नहीं',
    AppLang.en: 'Demo: sample result, not a real AI check',
  },
  'ai.sampleAdvice': {
    AppLang.ml: 'രോഗം ബാധിച്ച ഭാഗങ്ങൾ മാറ്റി നശിപ്പിക്കുക. ഗൈഡിലെ നിർദ്ദേശം നോക്കുക, സംശയമുണ്ടെങ്കിൽ advisor-നോട് ചോദിക്കുക.',
    AppLang.ta: 'பாதிக்கப்பட்ட பகுதிகளை அகற்றி அழிக்கவும். வழிகாட்டியைப் பார்க்கவும், சந்தேகம் இருந்தால் ஆலோசகரிடம் கேட்கவும்.',
    AppLang.hi: 'प्रभावित हिस्से हटाकर नष्ट करें। गाइड देखें, शक हो तो सलाहकार से पूछें।',
    AppLang.en: 'Remove and destroy affected parts. Check the guide, and ask an advisor if unsure.',
  },
  'ai.error': {
    AppLang.ml: 'പരിശോധന നടന്നില്ല. ഇന്റർനെറ്റ് നോക്കി വീണ്ടും ശ്രമിക്കുക.',
    AppLang.ta:
        'சோதனை நடக்கவில்லை. இணையத்தைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
    AppLang.hi: 'जाँच नहीं हो सकी। इंटरनेट देखकर फिर कोशिश करें।',
    AppLang.en: 'Check failed. Check your internet and try again.',
  },
  'ai.askAdvisor': {
    AppLang.ml: 'advisor-നോട് ചോദിക്കുക',
    AppLang.ta: 'ஆலோசகரிடம் கேளுங்கள்',
    AppLang.hi: 'सलाहकार से पूछें',
    AppLang.en: 'Ask an advisor',
  },
  'conf.high': {
    AppLang.ml: 'ഉയർന്ന സാധ്യത',
    AppLang.ta: 'அதிக வாய்ப்பு',
    AppLang.hi: 'अधिक संभावना',
    AppLang.en: 'Likely',
  },
  'conf.medium': {
    AppLang.ml: 'ഇടത്തരം സാധ്യത',
    AppLang.ta: 'நடுத்தர வாய்ப்பு',
    AppLang.hi: 'मध्यम संभावना',
    AppLang.en: 'Possible',
  },
  'conf.low': {
    AppLang.ml: 'കുറഞ്ഞ സാധ്യത',
    AppLang.ta: 'குறைந்த வாய்ப்பு',
    AppLang.hi: 'कम संभावना',
    AppLang.en: 'Less likely',
  },
  'ai.left': {
    AppLang.ml: 'ഇന്ന് {left} ഫോട്ടോ പരിശോധന ബാക്കി (ദിവസം {limit})',
    AppLang.ta: 'இன்று {left} புகைப்பட சோதனை மீதம் (நாளுக்கு {limit})',
    AppLang.hi: 'आज {left} फ़ोटो जाँच बाकी (रोज़ {limit})',
    AppLang.en: '{left} photo checks left today (of {limit} a day)',
  },
  'ai.limit': {
    AppLang.ml: 'ഇന്നത്തെ ഫോട്ടോ പരിശോധന തീർന്നു. നാളെ വീണ്ടും ശ്രമിക്കുക. പ്ലാൻ എടുത്താൽ ദിവസം 4 എണ്ണം വരെ പരിശോധിക്കാം.',
    AppLang.ta: 'இன்றைய புகைப்பட சோதனை முடிந்தது. நாளை மீண்டும் முயற்சிக்கவும். திட்டத்தில் நாளுக்கு 4 வரை.',
    AppLang.hi: 'आज की फ़ोटो जाँच पूरी हो गई। कल फिर कोशिश करें। प्लान लेने पर रोज़ 4 तक।',
    AppLang.en: 'Photo checks for today are used up. Try again tomorrow. With a plan you get up to 4 a day.',
  },
};
