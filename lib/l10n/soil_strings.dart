import 'strings.dart';

/// Strings for soil test reading. Advice is general until an agronomist reviews it.
const Map<String, Map<AppLang, String>> soilStrings = {
  'soil.title': {
    AppLang.ml: 'മണ്ണ് പരിശോധന',
    AppLang.ta: 'மண் பரிசோதனை',
    AppLang.hi: 'मिट्टी जाँच',
    AppLang.en: 'Soil test',
  },
  'soil.add': {
    AppLang.ml: 'റിപ്പോർട്ട് ചേർക്കുക',
    AppLang.ta: 'அறிக்கை சேர்க்கவும்',
    AppLang.hi: 'रिपोर्ट जोड़ें',
    AppLang.en: 'Add report',
  },
  'soil.hint': {
    AppLang.ml:
        'മണ്ണ് പരിശോധനാ കാർഡിലെ അക്കങ്ങൾ ഇവിടെ നൽകുക. അറിയാത്തവ ഒഴിവാക്കാം.',
    AppLang.ta: 'மண் பரிசோதனை அட்டையிலுள்ள எண்களை இங்கே உள்ளிடவும். தெரியாதவற்றை விடலாம்.',
    AppLang.hi: 'मिट्टी जाँच कार्ड के अंक यहाँ भरें। जो पता नहीं, छोड़ दें।',
    AppLang.en: 'Enter the numbers from your soil test card. Leave out what you do not have.',
  },
  'soil.ph': {
    AppLang.ml: 'pH',
    AppLang.ta: 'pH',
    AppLang.hi: 'pH',
    AppLang.en: 'pH',
  },
  'soil.oc': {
    AppLang.ml: 'ജൈവ കാർബൺ (%)',
    AppLang.ta: 'கரிம கார்பன் (%)',
    AppLang.hi: 'जैविक कार्बन (%)',
    AppLang.en: 'Organic carbon (%)',
  },
  'soil.p': {
    AppLang.ml: 'ഫോസ്ഫറസ് (കി.ഗ്രാം/ഹെക്ടർ)',
    AppLang.ta: 'பாஸ்பரஸ் (கி.கி/ஹெக்டேர்)',
    AppLang.hi: 'फ़ॉस्फ़ोरस (कि.ग्रा./हेक्टेयर)',
    AppLang.en: 'Phosphorus (kg/ha)',
  },
  'soil.k': {
    AppLang.ml: 'പൊട്ടാഷ് (കി.ഗ്രാം/ഹെക്ടർ)',
    AppLang.ta: 'பொட்டாஷ் (கி.கி/ஹெக்டேர்)',
    AppLang.hi: 'पोटाश (कि.ग्रा./हेक्टेयर)',
    AppLang.en: 'Potassium (kg/ha)',
  },
  'soil.lab': {
    AppLang.ml: 'ലാബ് / കുറിപ്പ്',
    AppLang.ta: 'ஆய்வகம் / குறிப்பு',
    AppLang.hi: 'लैब / नोट',
    AppLang.en: 'Lab / note',
  },
  'soil.save': {
    AppLang.ml: 'വായിച്ച് നിർദ്ദേശം കാണുക',
    AppLang.ta: 'படித்து பரிந்துரை காண்க',
    AppLang.hi: 'पढ़कर सलाह देखें',
    AppLang.en: 'Read and get advice',
  },
  'soil.result': {
    AppLang.ml: 'നിങ്ങളുടെ മണ്ണ്',
    AppLang.ta: 'உங்கள் மண்',
    AppLang.hi: 'आपकी मिट्टी',
    AppLang.en: 'Your soil',
  },
  'soil.advice': {
    AppLang.ml: 'എന്ത് ചെയ്യണം',
    AppLang.ta: 'என்ன செய்ய வேண்டும்',
    AppLang.hi: 'क्या करें',
    AppLang.en: 'What to do',
  },
  'soil.draft': {
    AppLang.ml: 'ഇത് പൊതുവായ നിർദ്ദേശം മാത്രം. കൃത്യമായ അളവിന് മണ്ണ് പരിശോധനാ ലാബിന്റെയോ കൃഷി ഓഫീസറുടെയോ ഉപദേശം തേടുക.',
    AppLang.ta: 'இது பொது ஆலோசனை மட்டுமே. அளவுக்கு மண் ஆய்வகம் அல்லது வேளாண் அலுவலரிடம் கேட்கவும்.',
    AppLang.hi:
        'यह केवल सामान्य सलाह है। मात्रा के लिए मिट्टी लैब या कृषि अधिकारी से पूछें।',
    AppLang.en: 'This is general advice only. Ask the soil lab or agriculture officer for exact quantities.',
  },
  'soil.empty': {
    AppLang.ml: 'ഇതുവരെ റിപ്പോർട്ട് ഇല്ല',
    AppLang.ta: 'இன்னும் அறிக்கை இல்லை',
    AppLang.hi: 'अभी कोई रिपोर्ट नहीं',
    AppLang.en: 'No reports yet',
  },
  'soil.findLime': {
    AppLang.ml: 'കുമ്മായം / ഡോളോമൈറ്റ് വില നോക്കുക',
    AppLang.ta: 'சுண்ணாம்பு / டோலமைட் விலை பார்க்க',
    AppLang.hi: 'चूना / डोलोमाइट का भाव देखें',
    AppLang.en: 'Find lime / dolomite prices',
  },
  'rating.low': {
    AppLang.ml: 'കുറവ്',
    AppLang.ta: 'குறைவு',
    AppLang.hi: 'कम',
    AppLang.en: 'Low',
  },
  'rating.medium': {
    AppLang.ml: 'ഇടത്തരം',
    AppLang.ta: 'நடுத்தரம்',
    AppLang.hi: 'मध्यम',
    AppLang.en: 'Medium',
  },
  'rating.high': {
    AppLang.ml: 'കൂടുതൽ',
    AppLang.ta: 'அதிகம்',
    AppLang.hi: 'अधिक',
    AppLang.en: 'High',
  },
  'ph.veryAcidic': {
    AppLang.ml: 'വളരെ കൂടിയ അമ്ലത',
    AppLang.ta: 'மிக அதிக அமிலம்',
    AppLang.hi: 'बहुत अधिक अम्लीय',
    AppLang.en: 'Very acidic',
  },
  'ph.acidic': {
    AppLang.ml: 'അമ്ലത കൂടുതൽ',
    AppLang.ta: 'அமிலம் அதிகம்',
    AppLang.hi: 'अम्लीय',
    AppLang.en: 'Too acidic',
  },
  'ph.good': {
    AppLang.ml: 'അനുയോജ്യം',
    AppLang.ta: 'ஏற்றது',
    AppLang.hi: 'उपयुक्त',
    AppLang.en: 'Good',
  },
  'ph.high': {
    AppLang.ml: 'കൂടുതൽ',
    AppLang.ta: 'அதிகம்',
    AppLang.hi: 'अधिक',
    AppLang.en: 'High',
  },
  'soil.adv.phVeryAcidic': {
    AppLang.ml: 'മണ്ണിൽ അമ്ലത വളരെ കൂടുതലാണ്. ഏപ്രിൽ–മെയ് മാസത്തിൽ കുമ്മായമോ ഡോളോമൈറ്റോ ചേർക്കുക. വളം ഇടുന്നതിന് രണ്ടാഴ്ച മുൻപ് ചേർക്കണം.',
    AppLang.ta: 'மண் மிகவும் அமிலமாக உள்ளது. ஏப்ரல்–மே மாதத்தில் சுண்ணாம்பு அல்லது டோலமைட் இடவும். உரம் இடுவதற்கு இரண்டு வாரம் முன் இடவும்.',
    AppLang.hi: 'मिट्टी बहुत अम्लीय है। अप्रैल–मई में चूना या डोलोमाइट डालें, खाद से दो हफ़्ते पहले।',
    AppLang.en: 'Soil is very acidic. Apply lime or dolomite in April–May, two weeks before fertilizer.',
  },
  'soil.adv.phAcidic': {
    AppLang.ml: 'അമ്ലത അല്പം കൂടുതലാണ്. ഏപ്രിൽ–മെയ് മാസത്തിൽ കുറഞ്ഞ അളവിൽ കുമ്മായമോ ഡോളോമൈറ്റോ ചേർക്കുക.',
    AppLang.ta: 'அமிலம் சற்று அதிகம். ஏப்ரல்–மே மாதத்தில் குறைந்த அளவு சுண்ணாம்பு அல்லது டோலமைட் இடவும்.',
    AppLang.hi: 'मिट्टी थोड़ी अधिक अम्लीय है। अप्रैल–मई में थोड़ा चूना या डोलोमाइट डालें।',
    AppLang.en: 'Soil is a little too acidic. Apply a small dose of lime or dolomite in April–May.',
  },
  'soil.adv.phGood': {
    AppLang.ml: 'pH അനുയോജ്യമാണ്. ഇപ്പോൾ കുമ്മായം ആവശ്യമില്ല.',
    AppLang.ta: 'pH ஏற்றதாக உள்ளது. இப்போது சுண்ணாம்பு தேவையில்லை.',
    AppLang.hi: 'pH ठीक है। अभी चूने की ज़रूरत नहीं।',
    AppLang.en: 'pH is good. No lime needed now.',
  },
  'soil.adv.phHigh': {
    AppLang.ml: 'pH കൂടുതലാണ്. കുമ്മായമോ ചാരമോ ഇടരുത്.',
    AppLang.ta: 'pH அதிகம். சுண்ணாம்பு அல்லது சாம்பல் இட வேண்டாம்.',
    AppLang.hi: 'pH अधिक है। चूना या राख न डालें।',
    AppLang.en: 'pH is high. Do not add lime or ash.',
  },
  'soil.adv.oc.low': {
    AppLang.ml: 'ജൈവാംശം കുറവാണ്. ചാണകം, കമ്പോസ്റ്റ്, കരിയില പുത എന്നിവ കൂടുതൽ ചേർക്കുക.',
    AppLang.ta:
        'கரிமப் பொருள் குறைவு. சாணம், உரம், இலை மூடாக்கு அதிகம் இடவும்.',
    AppLang.hi: 'जैविक अंश कम है। गोबर, कम्पोस्ट और पत्तों की मल्चिंग बढ़ाएँ।',
    AppLang.en:
        'Organic matter is low. Add more cow dung, compost and leaf mulch.',
  },
  'soil.adv.oc.medium': {
    AppLang.ml: 'ജൈവാംശം ഇടത്തരമാണ്. പുതയിടലും കമ്പോസ്റ്റും തുടരുക.',
    AppLang.ta: 'கரிமப் பொருள் நடுத்தரம். மூடாக்கும் உரமும் தொடரவும்.',
    AppLang.hi: 'जैविक अंश मध्यम है। मल्चिंग और कम्पोस्ट जारी रखें।',
    AppLang.en: 'Organic matter is medium. Keep up mulching and compost.',
  },
  'soil.adv.oc.high': {
    AppLang.ml: 'ജൈവാംശം നല്ല നിലയിലാണ്.',
    AppLang.ta: 'கரிமப் பொருள் நல்ல நிலையில் உள்ளது.',
    AppLang.hi: 'जैविक अंश अच्छा है।',
    AppLang.en: 'Organic matter is good.',
  },
  'soil.adv.p.low': {
    AppLang.ml: 'ഫോസ്ഫറസ് കുറവാണ്. ഫോസ്ഫറസ് വളം കൂട്ടുക. അമ്ലമണ്ണിൽ രാജ്‌ഫോസ് (റോക്ക് ഫോസ്ഫേറ്റ്) നല്ലതാണ്.',
    AppLang.ta: 'பாஸ்பரஸ் குறைவு. பாஸ்பரஸ் உரத்தை அதிகரிக்கவும். அமில மண்ணில் ராக் பாஸ்பேட் நல்லது.',
    AppLang.hi: 'फ़ॉस्फ़ोरस कम है। फ़ॉस्फ़ोरस खाद बढ़ाएँ। अम्लीय मिट्टी में रॉक फ़ॉस्फ़ेट अच्छा है।',
    AppLang.en: 'Phosphorus is low. Increase phosphorus fertilizer; rock phosphate suits acidic soil.',
  },
  'soil.adv.p.medium': {
    AppLang.ml: 'ഫോസ്ഫറസ് ഇടത്തരമാണ്. സാധാരണ അളവിൽ വളം നൽകുക.',
    AppLang.ta: 'பாஸ்பரஸ் நடுத்தரம். வழக்கமான அளவில் உரம் இடவும்.',
    AppLang.hi: 'फ़ॉस्फ़ोरस मध्यम है। सामान्य मात्रा में खाद दें।',
    AppLang.en: 'Phosphorus is medium. Use the normal fertilizer dose.',
  },
  'soil.adv.p.high': {
    AppLang.ml: 'ഫോസ്ഫറസ് കൂടുതലാണ്. ഫോസ്ഫറസ് വളം കുറയ്ക്കാം, ചെലവ് ലാഭിക്കാം.',
    AppLang.ta:
        'பாஸ்பரஸ் அதிகம். பாஸ்பரஸ் உரத்தைக் குறைத்து செலவை மிச்சப்படுத்தலாம்.',
    AppLang.hi: 'फ़ॉस्फ़ोरस अधिक है। फ़ॉस्फ़ोरस खाद घटाकर पैसा बचाएँ।',
    AppLang.en:
        'Phosphorus is high. You can cut phosphorus fertilizer and save money.',
  },
  'soil.adv.k.low': {
    AppLang.ml: 'പൊട്ടാഷ് കുറവാണ്. പൊട്ടാഷ് വളം കൂട്ടുക; കായുടെ വലിപ്പത്തിനും ഗുണത്തിനും ഇത് പ്രധാനമാണ്.',
    AppLang.ta: 'பொட்டாஷ் குறைவு. பொட்டாஷ் உரத்தை அதிகரிக்கவும்; காய் அளவுக்கும் தரத்துக்கும் இது முக்கியம்.',
    AppLang.hi: 'पोटाश कम है। पोटाश खाद बढ़ाएँ; दाने के आकार और गुणवत्ता के लिए यह ज़रूरी है।',
    AppLang.en: 'Potassium is low. Increase potash; it matters for capsule size and quality.',
  },
  'soil.adv.k.medium': {
    AppLang.ml: 'പൊട്ടാഷ് ഇടത്തരമാണ്. സാധാരണ അളവിൽ വളം നൽകുക.',
    AppLang.ta: 'பொட்டாஷ் நடுத்தரம். வழக்கமான அளவில் உரம் இடவும்.',
    AppLang.hi: 'पोटाश मध्यम है। सामान्य मात्रा में खाद दें।',
    AppLang.en: 'Potassium is medium. Use the normal fertilizer dose.',
  },
  'soil.adv.k.high': {
    AppLang.ml: 'പൊട്ടാഷ് കൂടുതലാണ്. പൊട്ടാഷ് വളം കുറയ്ക്കാം.',
    AppLang.ta: 'பொட்டாஷ் அதிகம். பொட்டாஷ் உரத்தைக் குறைக்கலாம்.',
    AppLang.hi: 'पोटाश अधिक है। पोटाश खाद घटा सकते हैं।',
    AppLang.en: 'Potassium is high. You can reduce potash.',
  },
};
