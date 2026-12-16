import 'strings.dart';

/// Strings for the daily work sheet.
const Map<String, Map<AppLang, String>> worksheetStrings = {
  'sheet.title': {
    AppLang.ml: 'ദിവസ ഷീറ്റ്',
    AppLang.ta: 'தினசரி வேலைத்தாள்',
    AppLang.hi: 'दैनिक काम शीट',
    AppLang.en: 'Daily work sheet',
  },
  'sheet.private': {
    AppLang.ml: 'ഈ ഷീറ്റ് ആപ്പിൽ നിങ്ങൾക്ക് മാത്രമേ കാണാനാകൂ. പറിച്ച തൂക്കം എഴുതണമെന്ന് നിർബന്ധമില്ല.',
    AppLang.ta: 'இந்தத் தாளை செயலியில் நீங்கள் மட்டுமே பார்க்க முடியும். பறித்த எடையை எழுதுவது கட்டாயமில்லை.',
    AppLang.hi: 'यह शीट ऐप में सिर्फ़ आपको दिखती है। तुड़ाई का वज़न लिखना ज़रूरी नहीं है।',
    AppLang.en:
        'Only you can see this sheet in the app. Picking weight is optional.',
  },
  'sheet.add': {
    AppLang.ml: 'ജോലി ചേർക്കുക',
    AppLang.ta: 'வேலை சேர்',
    AppLang.hi: 'काम जोड़ें',
    AppLang.en: 'Add work',
  },
  'sheet.week': {
    AppLang.ml: 'ഈ ആഴ്ചയിലെ ഹാജർ',
    AppLang.ta: 'இந்த வார வருகை',
    AppLang.hi: 'इस हफ़्ते की हाज़िरी',
    AppLang.en: 'Attendance this week',
  },
  'sheet.days': {
    AppLang.ml: '{n} ദിവസം',
    AppLang.ta: '{n} நாள்',
    AppLang.hi: '{n} दिन',
    AppLang.en: '{n} days',
  },
  'sheet.weekWages': {
    AppLang.ml: 'ആഴ്ചയിലെ ആകെ കൂലി',
    AppLang.ta: 'வார மொத்த கூலி',
    AppLang.hi: 'हफ़्ते की कुल मज़दूरी',
    AppLang.en: 'Wages this week',
  },
  'sheet.noWeek': {
    AppLang.ml: 'ഈ ആഴ്ച ഇതുവരെ ഹാജർ ഇല്ല',
    AppLang.ta: 'இந்த வாரம் இன்னும் வருகை இல்லை',
    AppLang.hi: 'इस हफ़्ते अभी कोई हाज़िरी नहीं',
    AppLang.en: 'No attendance this week yet',
  },
  'sheet.reminders': {
    AppLang.ml: 'ഓർമ്മപ്പെടുത്തലുകൾ',
    AppLang.ta: 'நினைவூட்டல்கள்',
    AppLang.hi: 'याद दिलाना',
    AppLang.en: 'Reminders',
  },
  'sheet.dueIn': {
    AppLang.ml: '{n} ദിവസം കൂടി',
    AppLang.ta: 'இன்னும் {n} நாள்',
    AppLang.hi: '{n} दिन बाकी',
    AppLang.en: 'in {n} days',
  },
  'sheet.dueToday': {
    AppLang.ml: 'ഇന്ന്',
    AppLang.ta: 'இன்று',
    AppLang.hi: 'आज',
    AppLang.en: 'today',
  },
  'sheet.overdue': {
    AppLang.ml: '{n} ദിവസം വൈകി',
    AppLang.ta: '{n} நாள் தாமதம்',
    AppLang.hi: '{n} दिन देर',
    AppLang.en: '{n} days late',
  },
  'sheet.nextSpray': {
    AppLang.ml: 'അടുത്ത സ്പ്രേ',
    AppLang.ta: 'அடுத்த தெளிப்பு',
    AppLang.hi: 'अगला छिड़काव',
    AppLang.en: 'Next spray',
  },
  'sheet.nextSoil': {
    AppLang.ml: 'അടുത്ത മണ്ണുപണി',
    AppLang.ta: 'அடுத்த மண் வேலை',
    AppLang.hi: 'अगला मिट्टी का काम',
    AppLang.en: 'Next soil work',
  },
  'sheet.nextOther': {
    AppLang.ml: 'അടുത്ത ജോലി',
    AppLang.ta: 'அடுத்த வேலை',
    AppLang.hi: 'अगला काम',
    AppLang.en: 'Next work',
  },
  'sheet.lastDone': {
    AppLang.ml: 'കഴിഞ്ഞ തവണ',
    AppLang.ta: 'கடைசியாக',
    AppLang.hi: 'पिछली बार',
    AppLang.en: 'Last done',
  },
  'sheet.history': {
    AppLang.ml: 'ജോലികൾ',
    AppLang.ta: 'வேலைகள்',
    AppLang.hi: 'काम',
    AppLang.en: 'Work done',
  },
  'sheet.empty': {
    AppLang.ml: 'ഇതുവരെ ഒന്നും എഴുതിയിട്ടില്ല',
    AppLang.ta: 'இன்னும் எதுவும் எழுதவில்லை',
    AppLang.hi: 'अभी कुछ नहीं लिखा',
    AppLang.en: 'Nothing written yet',
  },
  'work.picking': {
    AppLang.ml: 'ഏലക്ക എടുക്കൽ',
    AppLang.ta: 'ஏலக்காய் பறிப்பு',
    AppLang.hi: 'इलायची तुड़ाई',
    AppLang.en: 'Cardamom picking',
  },
  'work.spraying': {
    AppLang.ml: 'മരുന്ന് അടി',
    AppLang.ta: 'மருந்து தெளிப்பு',
    AppLang.hi: 'दवा छिड़काव',
    AppLang.en: 'Spraying',
  },
  'work.soilWork': {
    AppLang.ml: 'മണ്ണുപണി',
    AppLang.ta: 'மண் வேலை',
    AppLang.hi: 'मिट्टी का काम',
    AppLang.en: 'Soil work',
  },
  'work.other': {
    AppLang.ml: 'മറ്റു ജോലി',
    AppLang.ta: 'மற்ற வேலை',
    AppLang.hi: 'दूसरा काम',
    AppLang.en: 'Other work',
  },
  'sheet.date': {
    AppLang.ml: 'തീയതി',
    AppLang.ta: 'தேதி',
    AppLang.hi: 'तारीख़',
    AppLang.en: 'Date',
  },
  'sheet.workers': {
    AppLang.ml: 'ഹാജരായ ജോലിക്കാർ',
    AppLang.ta: 'வந்த தொழிலாளர்கள்',
    AppLang.hi: 'आए हुए मज़दूर',
    AppLang.en: 'Workers present',
  },
  'sheet.addWorker': {
    AppLang.ml: 'പുതിയ ആളുടെ പേര്',
    AppLang.ta: 'புதிய ஆளின் பெயர்',
    AppLang.hi: 'नए व्यक्ति का नाम',
    AppLang.en: 'New worker\'s name',
  },
  'sheet.wage': {
    AppLang.ml: 'ഒരാൾക്ക് ദിവസക്കൂലി (₹)',
    AppLang.ta: 'ஒருவருக்கு நாள் கூலி (₹)',
    AppLang.hi: 'एक व्यक्ति की दिहाड़ी (₹)',
    AppLang.en: 'Daily wage per worker (₹)',
  },
  'sheet.labour': {
    AppLang.ml: 'കൂലി',
    AppLang.ta: 'கூலி',
    AppLang.hi: 'मज़दूरी',
    AppLang.en: 'Labour',
  },
  'sheet.greenKg': {
    AppLang.ml: 'ആകെ പച്ച ഏലക്ക (കിലോ)',
    AppLang.ta: 'மொத்த பச்சை ஏலம் (கிலோ)',
    AppLang.hi: 'कुल हरी इलायची (किलो)',
    AppLang.en: 'Total green cardamom (kg)',
  },
  'sheet.dryKg': {
    AppLang.ml: 'ഉണക്ക് (കിലോ, നിർബന്ധമില്ല)',
    AppLang.ta: 'உலர் (கிலோ, கட்டாயமில்லை)',
    AppLang.hi: 'सूखी (किलो, ज़रूरी नहीं)',
    AppLang.en: 'Dry (kg, optional)',
  },
  'sheet.avg': {
    AppLang.ml: 'ഒരാൾക്ക് ശരാശരി',
    AppLang.ta: 'ஒருவருக்கு சராசரி',
    AppLang.hi: 'प्रति व्यक्ति औसत',
    AppLang.en: 'Average per worker',
  },
  'sheet.bought': {
    AppLang.ml: 'അടുത്തിടെ ആപ്പിൽ വാങ്ങിയ മരുന്നുകൾ',
    AppLang.ta: 'சமீபத்தில் செயலியில் வாங்கிய மருந்துகள்',
    AppLang.hi: 'हाल में ऐप से खरीदी दवाएँ',
    AppLang.en: 'Medicines bought recently in the app',
  },
  'sheet.noBought': {
    AppLang.ml:
        'കഴിഞ്ഞ 30 ദിവസം ആപ്പിൽ ഒന്നും വാങ്ങിയിട്ടില്ല. പേര് താഴെ എഴുതാം.',
    AppLang.ta:
        'கடந்த 30 நாளில் செயலியில் எதுவும் வாங்கவில்லை. பெயரை கீழே எழுதலாம்.',
    AppLang.hi: 'पिछले 30 दिन में ऐप से कुछ नहीं खरीदा। नाम नीचे लिखें।',
    AppLang.en:
        'Nothing bought in the app in the last 30 days. Type the name below.',
  },
  'sheet.otherProduct': {
    AppLang.ml: 'മറ്റു മരുന്നിന്റെ പേര്',
    AppLang.ta: 'மற்ற மருந்தின் பெயர்',
    AppLang.hi: 'दूसरी दवा का नाम',
    AppLang.en: 'Other medicine name',
  },
  'sheet.remind': {
    AppLang.ml: 'എത്ര ദിവസം കഴിഞ്ഞ് ഓർമ്മിപ്പിക്കണം',
    AppLang.ta: 'எத்தனை நாள் கழித்து நினைவூட்ட வேண்டும்',
    AppLang.hi: 'कितने दिन बाद याद दिलाएँ',
    AppLang.en: 'Remind after how many days',
  },
  'sheet.remindNote': {
    AppLang.ml: 'തളിച്ച തീയതി മുതൽ എണ്ണും, വാങ്ങിയ തീയതി മുതലല്ല.',
    AppLang.ta:
        'தெளித்த தேதியிலிருந்து எண்ணப்படும், வாங்கிய தேதியிலிருந்து அல்ல.',
    AppLang.hi: 'छिड़काव की तारीख़ से गिना जाता है, खरीद की तारीख़ से नहीं।',
    AppLang.en: 'Counted from the spray date, not the purchase date.',
  },
  'sheet.note': {
    AppLang.ml: 'കുറിപ്പ്',
    AppLang.ta: 'குறிப்பு',
    AppLang.hi: 'नोट',
    AppLang.en: 'Note',
  },
  'sheet.save': {
    AppLang.ml: 'സേവ് ചെയ്യുക',
    AppLang.ta: 'சேமி',
    AppLang.hi: 'सेव करें',
    AppLang.en: 'Save',
  },
  'diary.private': {
    AppLang.ml: 'വരവും ചെലവും ആപ്പിൽ നിങ്ങൾക്ക് മാത്രമേ കാണാനാകൂ. വരവ് എഴുതണമെന്ന് നിർബന്ധമില്ല.',
    AppLang.ta: 'வரவு செலவை செயலியில் நீங்கள் மட்டுமே பார்க்க முடியும். வரவை எழுதுவது கட்டாயமில்லை.',
    AppLang.hi: 'आमदनी और खर्च ऐप में सिर्फ़ आपको दिखते हैं। आमदनी लिखना ज़रूरी नहीं है।',
    AppLang.en: 'Only you can see your income and expenses in the app. Income is optional.',
  },
};
