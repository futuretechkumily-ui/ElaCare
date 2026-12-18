import 'strings.dart';

/// Texts added in batch 5 (19-12-2026): errors, retry, jobs, instructions,
/// lot auto close, daily sheet advances, dryer receipt card, simple home,
/// voice and family helper.
const Map<String, Map<AppLang, String>> batch5Strings = {
  'err.load': {
    AppLang.ml: 'ഇത് ലോഡ് ചെയ്യാൻ കഴിഞ്ഞില്ല',
    AppLang.ta: 'இதை ஏற்ற முடியவில்லை',
    AppLang.hi: 'यह लोड नहीं हो सका',
    AppLang.en: 'Could not load this',
  },
  'err.loadHint': {
    AppLang.ml: 'കുറച്ച് കഴിഞ്ഞ് വീണ്ടും ശ്രമിക്കുക. പ്രശ്നം തുടർന്നാൽ ഈ സ്ക്രീനിന്റെ ഫോട്ടോ സപ്പോർട്ടിന് അയയ്ക്കുക.',
    AppLang.ta: 'சிறிது நேரம் கழித்து மீண்டும் முயலவும். தொடர்ந்தால் இந்த திரையின் படத்தை உதவிக்கு அனுப்பவும்.',
    AppLang.hi: 'थोड़ी देर बाद फिर कोशिश करें। समस्या बनी रहे तो इस स्क्रीन की फ़ोटो सपोर्ट को भेजें।',
    AppLang.en: 'Try again in a moment. If it keeps happening, send a screenshot of this screen to support.',
  },
  'err.offline': {
    AppLang.ml: 'ഇന്റർനെറ്റ് ഇല്ല',
    AppLang.ta: 'இணையம் இல்லை',
    AppLang.hi: 'इंटरनेट नहीं है',
    AppLang.en: 'No internet',
  },
  'err.offlineHint': {
    AppLang.ml:
        'മൊബൈൽ ഡാറ്റയോ Wi-Fi-യോ ഓൺ ആണോ എന്ന് നോക്കി വീണ്ടും ശ്രമിക്കുക.',
    AppLang.ta: 'மொபைல் டேட்டா அல்லது Wi-Fi இயக்கத்தில் உள்ளதா என பார்த்து மீண்டும் முயலவும்.',
    AppLang.hi: 'मोबाइल डेटा या Wi-Fi चालू है या नहीं देखें और फिर कोशिश करें।',
    AppLang.en: 'Check that mobile data or Wi-Fi is on, then try again.',
  },
  'err.retry': {
    AppLang.ml: 'വീണ്ടും ശ്രമിക്കുക',
    AppLang.ta: 'மீண்டும் முயலவும்',
    AppLang.hi: 'फिर कोशिश करें',
    AppLang.en: 'Try again',
  },
  'admin.importNow': {
    AppLang.ml: 'ലേല വില ഇപ്പോൾ എടുക്കുക',
    AppLang.ta: 'ஏல விலையை இப்போது எடு',
    AppLang.hi: 'नीलामी भाव अभी लाएँ',
    AppLang.en: 'Fetch auction prices now',
  },
  'admin.importNowSub': {
    AppLang.ml: 'Spices Board സൈറ്റിൽ നിന്ന് ഇന്നത്തെ വില ഉടനെ എടുക്കും. സാധാരണ ദിവസം 3 തവണ തനിയെ എടുക്കും (വൈകുന്നേരം 7, രാത്രി 10, രാവിലെ 9).',
    AppLang.ta: 'Spices Board தளத்திலிருந்து இன்றைய விலையை இப்போதே எடுக்கும். வழக்கமாக நாளுக்கு 3 முறை தானாக எடுக்கும் (மாலை 7, இரவு 10, காலை 9).',
    AppLang.hi: 'Spices Board साइट से आज का भाव तुरंत लाएगा। आम तौर पर दिन में 3 बार अपने-आप आता है (शाम 7, रात 10, सुबह 9)।',
    AppLang.en: 'Gets today\'s prices from the Spices Board site right away. It also runs by itself 3 times a day (7 PM, 10 PM, 9 AM).',
  },
  'admin.importStarted': {
    AppLang.ml:
        'വില എടുക്കാൻ തുടങ്ങി. ഒരു മിനിറ്റ് കഴിഞ്ഞ് ലേല വില സ്ക്രീൻ നോക്കുക.',
    AppLang.ta: 'விலை எடுக்கத் தொடங்கியது. ஒரு நிமிடம் கழித்து ஏல விலை திரையைப் பார்க்கவும்.',
    AppLang.hi: 'भाव लाना शुरू हुआ। एक मिनट बाद नीलामी भाव स्क्रीन देखें।',
    AppLang.en: 'Import started. Check the auction screen in a minute.',
  },
  'admin.importOff': {
    AppLang.ml: 'തനിയെ വില എടുക്കുന്ന സംവിധാനം (cron) സെറ്റ് ചെയ്തിട്ടില്ല. വില താഴെ കൈകൊണ്ട് ചേർക്കാം.',
    AppLang.ta: 'தானியங்கி விலை இறக்குமதி அமைக்கப்படவில்லை. கீழே கைமுறையாக சேர்க்கலாம்.',
    AppLang.hi: 'अपने-आप भाव लाने की व्यवस्था (cron) सेट नहीं है। नीचे हाथ से भाव डालें।',
    AppLang.en:
        'Automatic import (cron) is not set up. Enter the price by hand below.',
  },
  'lab.customWork': {
    AppLang.ml: 'ജോലിയുടെ പേര്',
    AppLang.ta: 'வேலையின் பெயர்',
    AppLang.hi: 'काम का नाम',
    AppLang.en: 'Name of the work',
  },
  'lab.customWorkHint': {
    AppLang.ml: 'ഉദാ: വേലി കെട്ടൽ, ടാങ്ക് വൃത്തിയാക്കൽ',
    AppLang.ta: 'உ.தா: வேலி அமைத்தல், தொட்டி சுத்தம்',
    AppLang.hi: 'जैसे: बाड़ लगाना, टंकी की सफ़ाई',
    AppLang.en: 'e.g. Fencing, tank cleaning',
  },
  'lab.err.customWork': {
    AppLang.ml: 'ജോലിയുടെ പേര് ടൈപ്പ് ചെയ്യുക (2 മുതൽ 60 അക്ഷരം വരെ)',
    AppLang.ta: 'வேலையின் பெயரை தட்டச்சு செய்யவும் (2 முதல் 60 எழுத்துகள்)',
    AppLang.hi: 'काम का नाम लिखें (2 से 60 अक्षर)',
    AppLang.en: 'Type the name of the work (2 to 60 letters)',
  },
  'phrase.trash': {
    AppLang.ml: 'ചിമ്പ് വൃത്തിയാക്കൽ',
    AppLang.ta: 'தூர் சுத்தம்',
    AppLang.hi: 'पौधों की सफ़ाई',
    AppLang.en: 'Clean clumps',
  },
  'phrase.earth_up': {
    AppLang.ml: 'മണ്ണ് കയറ്റൽ',
    AppLang.ta: 'மண் அணைத்தல்',
    AppLang.hi: 'मिट्टी चढ़ाना',
    AppLang.en: 'Earth up',
  },
  'phrase.lime': {
    AppLang.ml: 'കുമ്മായം ഇടൽ',
    AppLang.ta: 'சுண்ணாம்பு இடுதல்',
    AppLang.hi: 'चूना डालना',
    AppLang.en: 'Lime / dolomite',
  },
  'phrase.plant': {
    AppLang.ml: 'തൈ നടീൽ',
    AppLang.ta: 'நடவு',
    AppLang.hi: 'पौध रोपाई',
    AppLang.en: 'Planting',
  },
  'phrase.pits': {
    AppLang.ml: 'കുഴി എടുക്കൽ',
    AppLang.ta: 'குழி தோண்டுதல்',
    AppLang.hi: 'गड्ढे खोदना',
    AppLang.en: 'Dig pits',
  },
  'phrase.carry': {
    AppLang.ml: 'ചാക്ക് ചുമക്കൽ',
    AppLang.ta: 'மூட்டை சுமத்தல்',
    AppLang.hi: 'बोरी ढोना',
    AppLang.en: 'Carry bags',
  },
  'phrase.wash': {
    AppLang.ml: 'ഏലക്ക കഴുകൽ',
    AppLang.ta: 'ஏலக்காய் கழுவுதல்',
    AppLang.hi: 'इलायची धोना',
    AppLang.en: 'Wash cardamom',
  },
  'phrase.grade': {
    AppLang.ml: 'തരം തിരിക്കൽ',
    AppLang.ta: 'தரம் பிரித்தல்',
    AppLang.hi: 'छँटाई',
    AppLang.en: 'Grading',
  },
  'phrase.sprinkler': {
    AppLang.ml: 'സ്പ്രിംഗ്ലർ നനയ്ക്കൽ',
    AppLang.ta: 'தெளிப்பான் நீர்',
    AppLang.hi: 'स्प्रिंकलर सिंचाई',
    AppLang.en: 'Sprinklers',
  },
  'phrase.drain': {
    AppLang.ml: 'ഓട വൃത്തിയാക്കൽ',
    AppLang.ta: 'வாய்க்கால் சுத்தம்',
    AppLang.hi: 'नाली सफ़ाई',
    AppLang.en: 'Clear drains',
  },
  'phrase.shed': {
    AppLang.ml: 'ഷെഡ് വൃത്തിയാക്കൽ',
    AppLang.ta: 'கொட்டகை சுத்தம்',
    AppLang.hi: 'शेड सफ़ाई',
    AppLang.en: 'Clean shed',
  },
  'phrase.machine': {
    AppLang.ml: 'മെഷീൻ / പമ്പ്',
    AppLang.ta: 'இயந்திரம் / பம்ப்',
    AppLang.hi: 'मशीन / पंप',
    AppLang.en: 'Machine / pump',
  },
  'phrase.fence': {
    AppLang.ml: 'വേലി നന്നാക്കൽ',
    AppLang.ta: 'வேலி பழுது',
    AppLang.hi: 'बाड़ मरम्मत',
    AppLang.en: 'Repair fence',
  },
  'phrase.count': {
    AppLang.ml: 'ചെടി എണ്ണൽ',
    AppLang.ta: 'செடி எண்ணுதல்',
    AppLang.hi: 'पौधे गिनना',
    AppLang.en: 'Count plants',
  },
  'phrase.come_office': {
    AppLang.ml: 'ഓഫീസിൽ വരിക',
    AppLang.ta: 'அலுவலகம் வா',
    AppLang.hi: 'ऑफ़िस आइए',
    AppLang.en: 'Come to office',
  },
  'phrase.stop_rain': {
    AppLang.ml: 'മഴ: ജോലി നിർത്തുക',
    AppLang.ta: 'மழை: வேலை நிறுத்து',
    AppLang.hi: 'बारिश: काम बंद',
    AppLang.en: 'Rain: stop work',
  },
  'phrase.safety': {
    AppLang.ml: 'മാസ്ക് + കയ്യുറ',
    AppLang.ta: 'முகக்கவசம் + கையுறை',
    AppLang.hi: 'मास्क + दस्ताने',
    AppLang.en: 'Mask + gloves',
  },
  'phrase.wash_hands': {
    AppLang.ml: 'കൈ കഴുകുക',
    AppLang.ta: 'கை கழுவுதல்',
    AppLang.hi: 'हाथ धोना',
    AppLang.en: 'Wash hands',
  },
  'phrase.no_eat': {
    AppLang.ml: 'തിന്നരുത് / വലിക്കരുത്',
    AppLang.ta: 'சாப்பிடாதே / புகைக்காதே',
    AppLang.hi: 'न खाएँ / न पिएँ',
    AppLang.en: 'No eating / smoking',
  },
  'phrase.children': {
    AppLang.ml: 'കുട്ടികളെ അകറ്റുക',
    AppLang.ta: 'குழந்தைகள் தூரம்',
    AppLang.hi: 'बच्चों को दूर रखें',
    AppLang.en: 'Keep children away',
  },
  'phrase.photo': {
    AppLang.ml: 'ഫോട്ടോ അയയ്ക്കുക',
    AppLang.ta: 'புகைப்படம் அனுப்பு',
    AppLang.hi: 'फ़ोटो भेजें',
    AppLang.en: 'Send photo',
  },
  'phrase.report': {
    AppLang.ml: 'കഴിഞ്ഞാൽ അറിയിക്കുക',
    AppLang.ta: 'முடிந்ததும் சொல்',
    AppLang.hi: 'पूरा होने पर बताएँ',
    AppLang.en: 'Report when done',
  },
  'phrase.careful': {
    AppLang.ml: 'ശ്രദ്ധിച്ച് ചെയ്യുക',
    AppLang.ta: 'கவனமாக',
    AppLang.hi: 'ध्यान से',
    AppLang.en: 'Work carefully',
  },
  'phrase.now': {
    AppLang.ml: 'ഇപ്പോൾ തന്നെ',
    AppLang.ta: 'இப்போதே',
    AppLang.hi: 'अभी',
    AppLang.en: 'Now',
  },
  'phrase.hour1': {
    AppLang.ml: '1 മണിക്കൂറിനുള്ളിൽ',
    AppLang.ta: '1 மணி நேரத்தில்',
    AppLang.hi: '1 घंटे में',
    AppLang.en: 'Within 1 hour',
  },
  'phrase.hour2': {
    AppLang.ml: '2 മണിക്കൂറിനുള്ളിൽ',
    AppLang.ta: '2 மணி நேரத்தில்',
    AppLang.hi: '2 घंटे में',
    AppLang.en: 'Within 2 hours',
  },
  'phrase.afternoon': {
    AppLang.ml: 'ഉച്ചയ്ക്ക് ശേഷം',
    AppLang.ta: 'மதியத்திற்குப் பிறகு',
    AppLang.hi: 'दोपहर बाद',
    AppLang.en: 'Afternoon',
  },
  'phrase.all_day': {
    AppLang.ml: 'ഇന്ന് മുഴുവൻ',
    AppLang.ta: 'இன்று முழுவதும்',
    AppLang.hi: 'पूरा दिन',
    AppLang.en: 'All day',
  },
  'phrase.tomorrow_morning': {
    AppLang.ml: 'നാളെ രാവിലെ',
    AppLang.ta: 'நாளை காலை',
    AppLang.hi: 'कल सुबह',
    AppLang.en: 'Tomorrow morning',
  },
  'phrase.two_days': {
    AppLang.ml: '2 ദിവസത്തിനുള്ളിൽ',
    AppLang.ta: '2 நாட்களில்',
    AppLang.hi: '2 दिन में',
    AppLang.en: 'Within 2 days',
  },
  'phrase.this_week': {
    AppLang.ml: 'ഈ ആഴ്ച',
    AppLang.ta: 'இந்த வாரம்',
    AppLang.hi: 'इस हफ़्ते',
    AppLang.en: 'This week',
  },
  'phrase.by_time': {
    AppLang.ml: 'സമയം തിരഞ്ഞെടുക്കുക',
    AppLang.ta: 'நேரம் தேர்வு',
    AppLang.hi: 'समय चुनें',
    AppLang.en: 'Pick a time',
  },
  'phrase.on_date': {
    AppLang.ml: 'തീയതി തിരഞ്ഞെടുക്കുക',
    AppLang.ta: 'தேதி தேர்வு',
    AppLang.hi: 'तारीख चुनें',
    AppLang.en: 'Pick a date',
  },
  'wf.extras': {
    AppLang.ml: 'കൂടെ പറയേണ്ടത് (ഒന്നിലധികം തിരഞ്ഞെടുക്കാം)',
    AppLang.ta: 'கூடுதல் குறிப்புகள் (பல தேர்வு செய்யலாம்)',
    AppLang.hi: 'साथ में कहें (कई चुन सकते हैं)',
    AppLang.en: 'Also tell them (pick any)',
  },
  'wf.when': {
    AppLang.ml: 'എപ്പോൾ',
    AppLang.ta: 'எப்போது',
    AppLang.hi: 'कब',
    AppLang.en: 'When',
  },
  'wf.playAloud': {
    AppLang.ml: 'ഉറക്കെ കേൾക്കാം',
    AppLang.ta: 'சத்தமாக கேட்கவும்',
    AppLang.hi: 'सुनें',
    AppLang.en: 'Play aloud',
  },
  'wf.listenHint': {
    AppLang.ml:
        'തൊഴിലാളികൾ അടുത്തുണ്ടെങ്കിൽ അവരുടെ ഭാഷയിൽ ഫോൺ വായിച്ചു കേൾപ്പിക്കും.',
    AppLang.ta: 'தொழிலாளர்கள் அருகில் இருந்தால் அவர்கள் மொழியில் போன் வாசித்துக் காட்டும்.',
    AppLang.hi: 'मज़दूर पास हों तो फ़ोन उनकी भाषा में पढ़कर सुनाएगा।',
    AppLang.en:
        'If the workers are near, the phone reads it out in their language.',
  },
  'wf.noVoice': {
    AppLang.ml: 'ഈ ഭാഷയുടെ ശബ്ദം ഫോണിൽ ഇല്ല. Settings → Text-to-speech-ൽ ഡൗൺലോഡ് ചെയ്യുക.',
    AppLang.ta: 'இந்த மொழியின் குரல் போனில் இல்லை. Settings → Text-to-speech-இல் பதிவிறக்கவும்.',
    AppLang.hi: 'इस भाषा की आवाज़ फ़ोन में नहीं है। Settings → Text-to-speech में डाउनलोड करें।',
    AppLang.en: 'This phone has no voice for that language. Download it in Settings → Text-to-speech.',
  },
  'lots.autoClosed': {
    AppLang.ml:
        '3 ദിവസമായി ഒരു activity-യും ഇല്ലാത്തതിനാൽ ഈ ലോട്ട് തനിയെ close ആയി.',
    AppLang.ta:
        '3 நாட்களாக எந்த செயல்பாடும் இல்லாததால் இந்த லாட் தானாக மூடப்பட்டது.',
    AppLang.hi:
        '3 दिन से कोई गतिविधि नहीं थी, इसलिए यह लॉट अपने-आप बंद हो गया।',
    AppLang.en: 'This lot closed by itself: no activity for 3 days.',
  },
  'lots.reopen': {
    AppLang.ml: 'വീണ്ടും തുറക്കുക',
    AppLang.ta: 'மீண்டும் திற',
    AppLang.hi: 'फिर से खोलें',
    AppLang.en: 'Open again',
  },
  'lots.closingSoon': {
    AppLang.ml:
        'ഒരു activity-യും ഇല്ല: ഈ ലോട്ട് {h} മണിക്കൂറിനുള്ളിൽ close ആകും.',
    AppLang.ta: 'செயல்பாடு இல்லை: இந்த லாட் {h} மணி நேரத்தில் மூடப்படும்.',
    AppLang.hi: 'कोई गतिविधि नहीं: यह लॉट {h} घंटे में बंद हो जाएगा।',
    AppLang.en: 'No activity: this lot closes in {h} hours.',
  },
  'lots.keepOpen': {
    AppLang.ml: 'തുറന്നുവെക്കുക (3 ദിവസം കൂടി)',
    AppLang.ta: 'திறந்து வை (இன்னும் 3 நாள்)',
    AppLang.hi: 'खुला रखें (3 दिन और)',
    AppLang.en: 'Keep open (3 more days)',
  },
  'lots.reopened': {
    AppLang.ml: 'ലോട്ട് 3 ദിവസത്തേക്ക് കൂടി തുറന്നു.',
    AppLang.ta: 'லாட் இன்னும் 3 நாட்களுக்கு திறக்கப்பட்டது.',
    AppLang.hi: 'लॉट 3 दिन के लिए फिर खुल गया।',
    AppLang.en: 'The lot is open for 3 more days.',
  },
  'n.lot_closing': {
    AppLang.ml: 'ലോട്ട് {lot}: 3 ദിവസമായി activity ഇല്ല, {hours} മണിക്കൂറിനുള്ളിൽ close ആകും. തുറന്നുവെക്കാൻ "എന്റെ ലോട്ടുകൾ" നോക്കുക.',
    AppLang.ta: 'லாட் {lot}: 3 நாட்களாக செயல்பாடு இல்லை, {hours} மணி நேரத்தில் மூடப்படும். திறந்து வைக்க "என் லாட்கள்" பார்க்கவும்.',
    AppLang.hi: 'लॉट {lot}: 3 दिन से कोई गतिविधि नहीं, {hours} घंटे में बंद होगा। खुला रखने के लिए "मेरे लॉट" देखें।',
    AppLang.en: 'Lot {lot}: no activity for 3 days, it closes in {hours} hours. Open "My lots" to keep it open.',
  },
  'n.lot_auto_closed': {
    AppLang.ml: 'ലോട്ട് {lot} 3 ദിവസമായി activity ഇല്ലാത്തതിനാൽ close ആയി. വീണ്ടും തുറക്കാൻ "എന്റെ ലോട്ടുകൾ" നോക്കുക.',
    AppLang.ta: 'லாட் {lot} 3 நாட்களாக செயல்பாடு இல்லாததால் மூடப்பட்டது. மீண்டும் திறக்க "என் லாட்கள்" பார்க்கவும்.',
    AppLang.hi: 'लॉट {lot} 3 दिन से कोई गतिविधि न होने से बंद हो गया। फिर खोलने के लिए "मेरे लॉट" देखें।',
    AppLang.en: 'Lot {lot} closed: no activity for 3 days. Open "My lots" to open it again.',
  },
};
