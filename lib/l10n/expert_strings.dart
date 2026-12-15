import 'strings.dart';

/// Strings for features from the agri expert's advice (Dec 2026).
const Map<String, Map<AppLang, String>> expertStrings = {
  'cal.byMonth': {
    AppLang.ml: 'മാസം അനുസരിച്ച്',
    AppLang.ta: 'மாதப்படி',
    AppLang.hi: 'महीने के अनुसार',
    AppLang.en: 'By month',
  },
  'cal.byWeather': {
    AppLang.ml: 'കാലാവസ്ഥ അനുസരിച്ച്',
    AppLang.ta: 'வானிலைப்படி',
    AppLang.hi: 'मौसम के अनुसार',
    AppLang.en: 'By weather',
  },
  'cal.noWeather': {
    AppLang.ml: 'കാലാവസ്ഥ ലഭ്യമല്ല',
    AppLang.ta: 'வானிலை கிடைக்கவில்லை',
    AppLang.hi: 'मौसम उपलब्ध नहीं',
    AppLang.en: 'Weather not available',
  },
  'cal.weatherIntro': {
    AppLang.ml: 'ഫ്യൂസേറിയം പോലുള്ള അഴുകൽ രോഗങ്ങൾക്ക് വർഷത്തിൽ 3-4 പ്രതിരോധ ഡോസ് വേണം. തീയതി നോക്കിയല്ല, മഴയും വെയിലും തണുപ്പും നോക്കിയാണ് സമയം തീരുമാനിക്കേണ്ടത്.',
    AppLang.ta: 'ஃபியூசேரியம் போன்ற அழுகல் நோய்களுக்கு ஆண்டுக்கு 3-4 தடுப்பு டோஸ் தேவை. தேதியை அல்ல, மழை, வெயில், குளிரைப் பார்த்து நேரம் தீர்மானிக்கவும்.',
    AppLang.hi: 'फ्यूजेरियम जैसे सड़न रोगों के लिए साल में 3-4 बचाव खुराक चाहिए। समय तारीख से नहीं, बारिश, धूप और ठंड देखकर तय करें।',
    AppLang.en: 'Rots such as Fusarium need 3-4 preventive rounds a year, timed by rain, sun and cold rather than by date.',
  },
  'cal.rainPast': {
    AppLang.ml: 'കഴിഞ്ഞ 7 ദിവസം മഴ',
    AppLang.ta: 'கடந்த 7 நாள் மழை',
    AppLang.hi: 'पिछले 7 दिन बारिश',
    AppLang.en: 'Rain, last 7 days',
  },
  'cal.rainNext': {
    AppLang.ml: 'അടുത്ത 7 ദിവസം',
    AppLang.ta: 'அடுத்த 7 நாள்',
    AppLang.hi: 'अगले 7 दिन',
    AppLang.en: 'next 7 days',
  },
  'cal.activeNow': {
    AppLang.ml: 'ഇപ്പോൾ ഈ സാഹചര്യമാണ്: ശ്രദ്ധിക്കുക',
    AppLang.ta: 'இப்போது இந்த நிலை: கவனிக்கவும்',
    AppLang.hi: 'अभी यही स्थिति है: ध्यान दें',
    AppLang.en: 'Conditions match now: act',
  },
  'cal.notNow': {
    AppLang.ml: 'ഇപ്പോൾ ഇല്ല',
    AppLang.ta: 'இப்போது இல்லை',
    AppLang.hi: 'अभी नहीं',
    AppLang.en: 'Not now',
  },
  'cal.weatherDraft': {
    AppLang.ml: 'DRAFT: മഴയുടെയും താപനിലയുടെയും അളവുകൾ വിദഗ്ധൻ ഇനിയും ഉറപ്പാക്കാനുണ്ട്.',
    AppLang.ta:
        'DRAFT: மழை, வெப்பநிலை அளவுகளை நிபுணர் இன்னும் உறுதிசெய்ய வேண்டும்.',
    AppLang.hi: 'DRAFT: बारिश और तापमान की सीमाएँ विशेषज्ञ को अभी तय करनी हैं।',
    AppLang.en: 'DRAFT: the rain and temperature limits are still to be confirmed by the expert.',
  },
  'season.preMonsoon': {
    AppLang.ml: 'മൺസൂണിന് മുമ്പുള്ള പ്രതിരോധ ഡോസ്',
    AppLang.ta: 'பருவமழைக்கு முன் தடுப்பு டோஸ்',
    AppLang.hi: 'मानसून से पहले बचाव खुराक',
    AppLang.en: 'Pre-monsoon preventive round',
  },
  'season.preMonsoon.body': {
    AppLang.ml: 'വേനൽമഴ കിട്ടുന്നു. മൺസൂൺ തുടങ്ങും മുമ്പ് ഫ്യൂസേറിയം/അഴുകലിനെതിരെ പ്രതിരോധ സ്പ്രേ അല്ലെങ്കിൽ drench പ്ലാൻ ചെയ്യുക.',
    AppLang.ta: 'கோடை மழை பெய்கிறது. பருவமழைக்கு முன் ஃபியூசேரியம்/அழுகலுக்கு தடுப்பு தெளிப்பு அல்லது ஊற்றல் திட்டமிடுங்கள்.',
    AppLang.hi: 'गर्मी की बारिश हो रही है। मानसून से पहले फ्यूजेरियम/सड़न के लिए बचाव छिड़काव या ड्रेंच की योजना बनाएँ।',
    AppLang.en: 'Summer rain is here. Plan a preventive spray or drench against Fusarium and rots before the monsoon.',
  },
  'season.preMonsoon.when': {
    AppLang.ml: 'മാർച്ച്–മെയ്, വേനൽമഴയ്ക്ക് ശേഷം',
    AppLang.ta: 'மார்ச்–மே, கோடை மழைக்குப் பின்',
    AppLang.hi: 'मार्च–मई, गर्मी की बारिश के बाद',
    AppLang.en: 'Mar–May, after summer rain',
  },
  'season.sunAfterRain': {
    AppLang.ml: 'കനത്ത മഴയ്ക്ക് ശേഷം വെയിൽ',
    AppLang.ta: 'கனமழைக்குப் பின் வெயில்',
    AppLang.hi: 'भारी बारिश के बाद धूप',
    AppLang.en: 'Sun after heavy rain',
  },
  'season.sunAfterRain.body': {
    AppLang.ml: 'കനത്ത മഴയ്ക്ക് ശേഷം വെയിൽ തെളിയുന്നു. ഫ്യൂസേറിയം വീണ്ടും പടരാൻ സാധ്യതയുണ്ട്, സ്പ്രേ പ്ലാൻ ചെയ്യുക.',
    AppLang.ta: 'கனமழைக்குப் பின் வெயில். ஃபியூசேரியம் மீண்டும் பரவலாம், தெளிப்பு திட்டமிடுங்கள்.',
    AppLang.hi: 'भारी बारिश के बाद धूप निकल रही है। फ्यूजेरियम फिर फैल सकता है, छिड़काव की योजना बनाएँ।',
    AppLang.en: 'Sun is breaking after heavy rain. Fusarium can spread again; plan a spray.',
  },
  'season.sunAfterRain.when': {
    AppLang.ml: 'ജൂൺ–ആഗസ്റ്റ്',
    AppLang.ta: 'ஜூன்–ஆகஸ்ட்',
    AppLang.hi: 'जून–अगस्त',
    AppLang.en: 'Jun–Aug',
  },
  'season.coldMist': {
    AppLang.ml: 'തണുത്ത കാറ്റും മഞ്ഞും',
    AppLang.ta: 'குளிர் காற்றும் பனியும்',
    AppLang.hi: 'ठंडी हवा और कोहरा',
    AppLang.en: 'Cold wind and mist',
  },
  'season.coldMist.body': {
    AppLang.ml: 'തണുപ്പും മഞ്ഞും തുടങ്ങി. ഈ സമയത്ത് ഫ്യൂസേറിയം പ്രശ്നം വീണ്ടും തുടങ്ങാം, പ്രതിരോധ ഡോസ് നൽകുക.',
    AppLang.ta: 'குளிரும் பனியும் தொடங்கியது. ஃபியூசேரியம் மீண்டும் தொடங்கலாம், தடுப்பு டோஸ் கொடுங்கள்.',
    AppLang.hi: 'ठंड और कोहरा शुरू हो गया है। फ्यूजेरियम फिर शुरू हो सकता है, बचाव खुराक दें।',
    AppLang.en: 'Cold and mist have started. Fusarium can flare up now; give a preventive round.',
  },
  'season.coldMist.when': {
    AppLang.ml: 'സെപ്റ്റംബർ–ഡിസംബർ',
    AppLang.ta: 'செப்டம்பர்–டிசம்பர்',
    AppLang.hi: 'सितंबर–दिसंबर',
    AppLang.en: 'Sep–Dec',
  },
  'season.heatThenRain': {
    AppLang.ml: 'ചൂടിന് ശേഷം വേനൽമഴ',
    AppLang.ta: 'வெப்பத்திற்குப் பின் கோடை மழை',
    AppLang.hi: 'गर्मी के बाद बारिश',
    AppLang.en: 'Rain after heat',
  },
  'season.heatThenRain.body': {
    AppLang.ml: 'നല്ല ചൂടിന് ശേഷം മഴ വരുന്നു. കിഴങ്ങിലും തണ്ടിലും ഇലയിലും ഫ്യൂസേറിയം വരാൻ സാധ്യത, ശ്രദ്ധിക്കുക.',
    AppLang.ta: 'அதிக வெப்பத்திற்குப் பின் மழை வருகிறது. கிழங்கு, தண்டு, இலையில் ஃபியூசேரியம் வரலாம்.',
    AppLang.hi: 'तेज़ गर्मी के बाद बारिश आ रही है। प्रकंद, तना और पत्ती पर फ्यूजेरियम आ सकता है।',
    AppLang.en: 'Rain is coming after a hot spell. Watch rhizome, stem and leaves for Fusarium.',
  },
  'season.heatThenRain.when': {
    AppLang.ml: 'ജനുവരി–മാർച്ച്',
    AppLang.ta: 'ஜனவரி–மார்ச்',
    AppLang.hi: 'जनवरी–मार्च',
    AppLang.en: 'Jan–Mar',
  },
  'season.limeNow': {
    AppLang.ml: 'കുമ്മായം ഇടാൻ സമയം',
    AppLang.ta: 'சுண்ணாம்பு இட நேரம்',
    AppLang.hi: 'चूना डालने का समय',
    AppLang.en: 'Time to lime',
  },
  'season.limeNow.body': {
    AppLang.ml: 'മണ്ണിൽ ഈർപ്പമുണ്ട്. മെയ് 15-ന് മുമ്പ് കുമ്മായം ഇടുക. എത്ര വേണമെന്ന് മണ്ണ് പരിശോധനയിൽ കാണാം.',
    AppLang.ta: 'மண்ணில் ஈரம் உள்ளது. மே 15-க்கு முன் சுண்ணாம்பு இடுங்கள். அளவை மண் பரிசோதனையில் பாருங்கள்.',
    AppLang.hi: 'मिट्टी में नमी है। 15 मई से पहले चूना डालें। मात्रा मिट्टी जाँच में देखें।',
    AppLang.en: 'The soil is moist. Lime before May 15; see the soil test for how much.',
  },
  'season.limeNow.when': {
    AppLang.ml: 'ഏപ്രിൽ 1 – മെയ് 15, മഴയ്ക്ക് ശേഷം',
    AppLang.ta: 'ஏப்ரல் 1 – மே 15, மழைக்குப் பின்',
    AppLang.hi: '1 अप्रैल – 15 मई, बारिश के बाद',
    AppLang.en: 'Apr 1 – May 15, after rain',
  },
  'farm.plants': {
    AppLang.ml: 'ചെടികളുടെ എണ്ണം',
    AppLang.ta: 'செடிகளின் எண்ணிக்கை',
    AppLang.hi: 'पौधों की संख्या',
    AppLang.en: 'Number of plants',
  },
  'farm.plantsHint': {
    AppLang.ml: 'അറിയില്ലെങ്കിൽ ഒഴിവാക്കാം (ഏക്കറിന് 400 എന്ന് കണക്കാക്കും)',
    AppLang.ta: 'தெரியாவிட்டால் விடலாம் (ஏக்கருக்கு 400 என கணக்கிடும்)',
    AppLang.hi: 'पता नहीं तो छोड़ दें (प्रति एकड़ 400 माना जाएगा)',
    AppLang.en: 'Leave blank if unsure (we assume 400 an acre)',
  },
  'lime.title': {
    AppLang.ml: 'എത്ര കുമ്മായം വാങ്ങണം',
    AppLang.ta: 'எவ்வளவு சுண்ணாம்பு வாங்க வேண்டும்',
    AppLang.hi: 'कितना चूना खरीदें',
    AppLang.en: 'How much lime to buy',
  },
  'lime.perPlant': {
    AppLang.ml: 'ഒരു ചെടിക്ക്',
    AppLang.ta: 'ஒரு செடிக்கு',
    AppLang.hi: 'प्रति पौधा',
    AppLang.en: 'per plant',
  },
  'lime.plants': {
    AppLang.ml: 'ചെടി',
    AppLang.ta: 'செடிகள்',
    AppLang.hi: 'पौधे',
    AppLang.en: 'plants',
  },
  'lime.estimated': {
    AppLang.ml: 'ചെടികളുടെ എണ്ണം ഏക്കറിൽ നിന്ന് കണക്കാക്കിയതാണ്. കൃത്യമായ എണ്ണം Farm setup-ൽ നൽകുക.',
    AppLang.ta: 'செடி எண்ணிக்கை ஏக்கரிலிருந்து கணக்கிடப்பட்டது. சரியான எண்ணை Farm setup-இல் கொடுக்கவும்.',
    AppLang.hi:
        'पौधों की संख्या एकड़ से अनुमानित है। सही संख्या Farm setup में दें।',
    AppLang.en: 'Plant count estimated from acres. Enter the exact number in farm setup.',
  },
  'lime.noFarm': {
    AppLang.ml: 'ആകെ അളവ് കാണാൻ Farm setup-ൽ ചെടികളുടെ എണ്ണം നൽകുക.',
    AppLang.ta:
        'மொத்த அளவைக் காண Farm setup-இல் செடி எண்ணிக்கையைக் கொடுக்கவும்.',
    AppLang.hi: 'कुल मात्रा देखने के लिए Farm setup में पौधों की संख्या दें।',
    AppLang.en: 'Add your plant count in farm setup to see the total.',
  },
  'lime.more': {
    AppLang.ml:
        'pH 4.5-ൽ താഴെയാണ്. കൂടുതൽ കുമ്മായം വേണ്ടിവരാം, വിദഗ്ധനോട് ചോദിക്കുക.',
    AppLang.ta:
        'pH 4.5-க்கு கீழ். அதிக சுண்ணாம்பு தேவைப்படலாம், நிபுணரிடம் கேளுங்கள்.',
    AppLang.hi: 'pH 4.5 से कम है। ज़्यादा चूना लग सकता है, विशेषज्ञ से पूछें।',
    AppLang.en: 'pH is below 4.5. More lime may be needed; ask an expert.',
  },
  'lime.when': {
    AppLang.ml: 'വേനൽമഴ കിട്ടിയ ശേഷം, മെയ് 15-ന് മുമ്പ് ഇടുക. എങ്കിൽ ജൂണിൽ മൺസൂൺ തുടങ്ങുമ്പോൾ pH ശരിയായ നിലയിലെത്തും.',
    AppLang.ta: 'கோடை மழைக்குப் பின், மே 15-க்கு முன் இடுங்கள். ஜூனில் பருவமழை தொடங்கும்போது pH சரியாகும்.',
    AppLang.hi: 'गर्मी की बारिश के बाद, 15 मई से पहले डालें। जून में मानसून तक pH ठीक हो जाएगा।',
    AppLang.en: 'Apply after the summer rains, before May 15, so pH is right when the monsoon starts in June.',
  },
};
