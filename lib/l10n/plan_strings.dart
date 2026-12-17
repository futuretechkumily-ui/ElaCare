import 'strings.dart';

/// Free trial, yearly plan, UPI payment and the admin's payment check.
const planStrings = <String, Map<AppLang, String>>{
  'plan.title': {
    AppLang.ml: 'എന്റെ പ്ലാൻ',
    AppLang.ta: 'என் திட்டம்',
    AppLang.hi: 'मेरा प्लान',
    AppLang.en: 'My plan',
  },
  'plan.trialLeft': {
    AppLang.ml: 'സൗജന്യ ട്രയൽ: {n} ദിവസം ബാക്കി',
    AppLang.ta: 'இலவச சோதனை: {n} நாள் மீதம்',
    AppLang.hi: 'मुफ़्त ट्रायल: {n} दिन बाकी',
    AppLang.en: 'Free trial: {n} days left',
  },
  'plan.see': {
    AppLang.ml: 'പ്ലാൻ',
    AppLang.ta: 'திட்டம்',
    AppLang.hi: 'प्लान',
    AppLang.en: 'Plan',
  },
  'plan.trialOver': {
    AppLang.ml: 'സൗജന്യ ട്രയൽ കഴിഞ്ഞു',
    AppLang.ta: 'இலவச சோதனை முடிந்தது',
    AppLang.hi: 'मुफ़्त ट्रायल खत्म हुआ',
    AppLang.en: 'Your free trial has ended',
  },
  'plan.trialOverBody': {
    AppLang.ml: 'ആപ്പ് തുടർന്നും ഉപയോഗിക്കാൻ വാർഷിക പ്ലാൻ എടുക്കുക. ലേല വില സൗജന്യമായി കാണാം.',
    AppLang.ta: 'செயலியைத் தொடர்ந்து பயன்படுத்த ஆண்டுத் திட்டம் எடுக்கவும். ஏல விலையை இலவசமாகப் பார்க்கலாம்.',
    AppLang.hi: 'ऐप चलाते रहने के लिए सालाना प्लान लें। नीलामी भाव मुफ़्त में देख सकते हैं।',
    AppLang.en:
        'Take the yearly plan to keep using the app. Auction prices stay free.',
  },
  'plan.yearly': {
    AppLang.ml: '₹{price} / വർഷം',
    AppLang.ta: '₹{price} / ஆண்டு',
    AppLang.hi: '₹{price} / साल',
    AppLang.en: '₹{price} / year',
  },
  'plan.perDay': {
    AppLang.ml: 'ദിവസം ഏകദേശം ₹{d}. എല്ലാ ഫീച്ചറുകളും ഉൾപ്പെടെ.',
    AppLang.ta: 'நாளுக்கு சுமார் ₹{d}. எல்லா வசதிகளும் அடங்கும்.',
    AppLang.hi: 'रोज़ लगभग ₹{d}। सारी सुविधाएँ शामिल।',
    AppLang.en: 'About ₹{d} a day. Every feature included.',
  },
  'plan.step1': {
    AppLang.ml: '1. GPay, PhonePe പോലുള്ള ഏതെങ്കിലും UPI ആപ്പിൽ പണം അടയ്ക്കുക.',
    AppLang.ta:
        '1. GPay, PhonePe போன்ற ஏதேனும் UPI செயலியில் பணம் செலுத்தவும்.',
    AppLang.hi: '1. GPay, PhonePe जैसे किसी भी UPI ऐप से भुगतान करें।',
    AppLang.en: '1. Pay with any UPI app, such as GPay or PhonePe.',
  },
  'plan.payUpi': {
    AppLang.ml: 'UPI വഴി ₹{price} അടയ്ക്കുക',
    AppLang.ta: 'UPI மூலம் ₹{price} செலுத்து',
    AppLang.hi: 'UPI से ₹{price} भरें',
    AppLang.en: 'Pay ₹{price} by UPI',
  },
  'plan.upiId': {
    AppLang.ml: 'UPI ID',
    AppLang.ta: 'UPI ID',
    AppLang.hi: 'UPI ID',
    AppLang.en: 'UPI ID',
  },
  'plan.copyUpi': {
    AppLang.ml: 'UPI ID കോപ്പി ചെയ്യുക',
    AppLang.ta: 'UPI ID நகலெடு',
    AppLang.hi: 'UPI ID कॉपी करें',
    AppLang.en: 'Copy UPI ID',
  },
  'plan.copied': {
    AppLang.ml:
        'UPI ID കോപ്പി ചെയ്തു. GPay / PhonePe തുറന്ന് paste ചെയ്ത് പണം അയക്കുക',
    AppLang.ta:
        'UPI ID நகலெடுக்கப்பட்டது. GPay / PhonePe-ல் ஒட்டி பணம் அனுப்பவும்',
    AppLang.hi: 'UPI ID कॉपी हो गया। GPay / PhonePe में पेस्ट करके भुगतान करें',
    AppLang.en: 'UPI ID copied. Paste it in GPay / PhonePe and pay',
  },
  'plan.qrHint': {
    AppLang.ml: 'Pay ബട്ടൺ പ്രവർത്തിച്ചില്ലെങ്കിൽ: ഈ QR മറ്റൊരു ഫോണിൽ സ്കാൻ ചെയ്യുക, അല്ലെങ്കിൽ screenshot എടുത്ത് GPay-യിൽ "gallery-ൽ നിന്ന് സ്കാൻ" ചെയ്യുക.',
    AppLang.ta: 'Pay பொத்தான் வேலை செய்யவில்லை என்றால்: இந்த QR-ஐ வேறு போனில் ஸ்கேன் செய்யவும், அல்லது screenshot எடுத்து GPay-ல் gallery-யிலிருந்து ஸ்கேன் செய்யவும்.',
    AppLang.hi: 'Pay बटन न चले तो: यह QR दूसरे फ़ोन से स्कैन करें, या स्क्रीनशॉट लेकर GPay में गैलरी से स्कैन करें।',
    AppLang.en: 'If the Pay button does not work: scan this QR from another phone, or take a screenshot and scan it from the gallery in GPay.',
  },
  'plan.noUpi': {
    AppLang.ml: 'UPI ID ഉടൻ ചേർക്കും. പണം അടയ്ക്കാൻ സഹായത്തിന് ഇമെയിൽ ചെയ്യുക.',
    AppLang.ta: 'UPI ID விரைவில் சேர்க்கப்படும். பணம் செலுத்த உதவிக்கு மின்னஞ்சல் அனுப்பவும்.',
    AppLang.hi: 'UPI ID जल्द जोड़ी जाएगी। भुगतान में मदद के लिए ईमेल करें।',
    AppLang.en: 'The UPI ID is coming soon. Email us for help with payment.',
  },
  'plan.noUpiApp': {
    AppLang.ml:
        'UPI ആപ്പ് തുറക്കാനായില്ല. മുകളിലെ UPI ID-ലേക്ക് നേരിട്ട് അടയ്ക്കുക.',
    AppLang.ta: 'UPI செயலியைத் திறக்க முடியவில்லை. மேலே உள்ள UPI ID-க்கு நேரடியாகச் செலுத்தவும்.',
    AppLang.hi: 'UPI ऐप नहीं खुला। ऊपर दी UPI ID पर सीधे भुगतान करें।',
    AppLang.en: 'Could not open a UPI app. Pay the UPI ID above directly.',
  },
  'plan.step2': {
    AppLang.ml: '2. UPI ആപ്പിൽ കാണുന്ന 12 അക്ക റഫറൻസ് നമ്പർ (UTR) ഇവിടെ നൽകുക.',
    AppLang.ta: '2. UPI செயலியில் காட்டும் 12 இலக்க குறிப்பு எண்ணை (UTR) இங்கே உள்ளிடவும்.',
    AppLang.hi:
        '2. UPI ऐप में दिखा 12 अंकों का रेफ़रेंस नंबर (UTR) यहाँ डालें।',
    AppLang.en:
        '2. Type the 12-digit reference number (UTR) your UPI app shows.',
  },
  'plan.ref': {
    AppLang.ml: 'UPI റഫറൻസ് നമ്പർ',
    AppLang.ta: 'UPI குறிப்பு எண்',
    AppLang.hi: 'UPI रेफ़रेंस नंबर',
    AppLang.en: 'UPI reference number',
  },
  'plan.send': {
    AppLang.ml: 'അയയ്ക്കുക',
    AppLang.ta: 'அனுப்பு',
    AppLang.hi: 'भेजें',
    AppLang.en: 'Send',
  },
  'plan.sent': {
    AppLang.ml:
        'ലഭിച്ചു. അഡ്മിൻ പരിശോധിക്കുന്നതുവരെയും ആപ്പ് മുഴുവനായി ഉപയോഗിക്കാം.',
    AppLang.ta: 'பெற்றோம். நிர்வாகி சரிபார்க்கும் வரை செயலியை முழுமையாகப் பயன்படுத்தலாம்.',
    AppLang.hi: 'मिल गया। एडमिन की जाँच तक पूरा ऐप चला सकते हैं।',
    AppLang.en:
        'Received. You can use the whole app while the admin checks it.',
  },
  'plan.pending': {
    AppLang.ml: 'പണം പരിശോധനയിലാണ്',
    AppLang.ta: 'பணம் சரிபார்ப்பில் உள்ளது',
    AppLang.hi: 'भुगतान जाँच में है',
    AppLang.en: 'Payment is being checked',
  },
  'plan.badRef': {
    AppLang.ml: 'റഫറൻസ് നമ്പർ ശരിയല്ല, അല്ലെങ്കിൽ മുമ്പ് ഉപയോഗിച്ചതാണ്',
    AppLang.ta: 'குறிப்பு எண் தவறு, அல்லது முன்பே பயன்படுத்தப்பட்டது',
    AppLang.hi: 'रेफ़रेंस नंबर गलत है या पहले इस्तेमाल हो चुका है',
    AppLang.en: 'Reference number is wrong or already used',
  },
  'plan.failed': {
    AppLang.ml: 'അയയ്ക്കാനായില്ല. വീണ്ടും ശ്രമിക്കുക.',
    AppLang.ta: 'அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.',
    AppLang.hi: 'नहीं भेज पाए। फिर से कोशिश करें।',
    AppLang.en: 'Could not send. Please try again.',
  },
  'plan.paidUntil': {
    AppLang.ml: 'പ്ലാൻ {date} വരെ',
    AppLang.ta: 'திட்டம் {date} வரை',
    AppLang.hi: 'प्लान {date} तक',
    AppLang.en: 'Plan active until {date}',
  },
  'plan.trialUntil': {
    AppLang.ml: 'സൗജന്യ ട്രയൽ {date} വരെ',
    AppLang.ta: 'இலவச சோதனை {date} வரை',
    AppLang.hi: 'मुफ़्त ट्रायल {date} तक',
    AppLang.en: 'Free trial until {date}',
  },
  'plan.free': {
    AppLang.ml: 'ഈ റോളിന് ആപ്പ് സൗജന്യമാണ്',
    AppLang.ta: 'இந்தப் பங்குக்கு செயலி இலவசம்',
    AppLang.hi: 'इस भूमिका के लिए ऐप मुफ़्त है',
    AppLang.en: 'The app is free for this role',
  },
  'plan.renew': {
    AppLang.ml: 'ഒരു വർഷം കൂടി എടുക്കാം; ഇപ്പോഴത്തെ കാലാവധി കഴിഞ്ഞാണ് പുതിയ വർഷം തുടങ്ങുക.',
    AppLang.ta: 'இன்னும் ஒரு ஆண்டு எடுக்கலாம்; தற்போதைய காலம் முடிந்ததும் புதிய ஆண்டு தொடங்கும்.',
    AppLang.hi: 'एक साल और ले सकते हैं; नया साल मौजूदा अवधि खत्म होने के बाद शुरू होगा।',
    AppLang.en: 'You can pay for another year now; it starts when the current period ends.',
  },
  'admin.payments': {
    AppLang.ml: 'പണം പരിശോധന',
    AppLang.ta: 'பணச் சரிபார்ப்பு',
    AppLang.hi: 'भुगतान जाँच',
    AppLang.en: 'Payment check',
  },
  'admin.paymentsSub': {
    AppLang.ml: 'UPI പണം ബാങ്കിൽ എത്തിയെന്ന് നോക്കി അംഗീകരിക്കുക',
    AppLang.ta: 'UPI பணம் வங்கியில் வந்ததா எனப் பார்த்து ஒப்புதல் தரவும்',
    AppLang.hi: 'बैंक में UPI पैसा आया है, देखकर मंज़ूर करें',
    AppLang.en: 'Check the UPI money reached the bank, then approve',
  },
  'pay.approve': {
    AppLang.ml: 'അംഗീകരിക്കുക',
    AppLang.ta: 'ஒப்புதல்',
    AppLang.hi: 'मंज़ूर',
    AppLang.en: 'Approve',
  },
  'pay.reject': {
    AppLang.ml: 'തള്ളുക',
    AppLang.ta: 'நிராகரி',
    AppLang.hi: 'अस्वीकार',
    AppLang.en: 'Reject',
  },
  'pay.empty': {
    AppLang.ml: 'പരിശോധിക്കാൻ പണമൊന്നുമില്ല',
    AppLang.ta: 'சரிபார்க்க பணம் இல்லை',
    AppLang.hi: 'जाँचने को कोई भुगतान नहीं',
    AppLang.en: 'No payments to check',
  },
  'pay.ref': {
    AppLang.ml: 'റഫ.',
    AppLang.ta: 'குறிப்பு',
    AppLang.hi: 'रेफ़.',
    AppLang.en: 'Ref.',
  },
  'n.payment_new': {
    AppLang.ml: 'പുതിയ പണം {amount}, റഫ. {ref}. ബാങ്കിൽ നോക്കി അംഗീകരിക്കുക.',
    AppLang.ta: 'புதிய பணம் {amount}, குறிப்பு {ref}. வங்கியில் பார்த்து ஒப்புதல் தரவும்.',
    AppLang.hi: 'नया भुगतान {amount}, रेफ़. {ref}। बैंक में देखकर मंज़ूर करें।',
    AppLang.en: 'New payment {amount}, ref. {ref}. Check the bank and approve.',
  },
  'n.payment_ok': {
    AppLang.ml: '{amount} ലഭിച്ചു. പ്ലാൻ ഒരു വർഷത്തേക്ക് നീട്ടി. നന്ദി!',
    AppLang.ta:
        '{amount} பெற்றோம். திட்டம் ஒரு ஆண்டுக்கு நீட்டிக்கப்பட்டது. நன்றி!',
    AppLang.hi: '{amount} मिल गए। प्लान एक साल बढ़ा दिया। धन्यवाद!',
    AppLang.en:
        '{amount} received. Your plan is extended by a year. Thank you!',
  },
  'n.payment_rejected': {
    AppLang.ml:
        'റഫ. {ref} ഉള്ള പണം ബാങ്കിൽ കണ്ടില്ല. ശരിയായ നമ്പർ വീണ്ടും നൽകുക.',
    AppLang.ta: 'குறிப்பு {ref} உள்ள பணம் வங்கியில் இல்லை. சரியான எண்ணை மீண்டும் உள்ளிடவும்.',
    AppLang.hi: 'रेफ़. {ref} का पैसा बैंक में नहीं मिला। सही नंबर फिर डालें।',
    AppLang.en: 'Payment with ref. {ref} was not found in the bank. Please enter the right number.',
  },
  'plan.payPlay': {
    AppLang.ml: 'Google Play വഴി {price}/വർഷം അടയ്ക്കുക',
    AppLang.ta: 'Google Play மூலம் {price}/ஆண்டு செலுத்து',
    AppLang.hi: 'Google Play से {price}/साल भरें',
    AppLang.en: 'Subscribe on Google Play, {price}/year',
  },
  'plan.playNote': {
    AppLang.ml: 'എല്ലാ വർഷവും തനിയെ പുതുക്കും. Play Store → Payments & subscriptions-ൽ എപ്പോൾ വേണമെങ്കിലും നിർത്താം.',
    AppLang.ta: 'ஒவ்வொரு ஆண்டும் தானாகப் புதுப்பிக்கப்படும். Play Store → Payments & subscriptions-இல் எப்போது வேண்டுமானாலும் நிறுத்தலாம்.',
    AppLang.hi: 'हर साल अपने-आप नवीनीकृत होगा। Play Store → Payments & subscriptions में कभी भी बंद करें।',
    AppLang.en: 'Renews every year. Cancel any time in Play Store → Payments & subscriptions.',
  },
  'plan.playPending': {
    AppLang.ml:
        'പേയ്‌മെൻ്റ് Google ഉറപ്പാക്കുന്നു. കഴിഞ്ഞാൽ പ്ലാൻ തനിയെ തുടങ്ങും.',
    AppLang.ta:
        'Google பணத்தை உறுதி செய்கிறது. முடிந்ததும் திட்டம் தானாகத் தொடங்கும்.',
    AppLang.hi:
        'Google भुगतान की पुष्टि कर रहा है। होते ही प्लान अपने-आप शुरू होगा।',
    AppLang.en: 'Google is confirming the payment. The plan starts by itself when done.',
  },
  'plan.playOk': {
    AppLang.ml: 'നന്ദി! വാർഷിക പ്ലാൻ ആരംഭിച്ചു.',
    AppLang.ta: 'நன்றி! ஆண்டுத் திட்டம் தொடங்கியது.',
    AppLang.hi: 'धन्यवाद! सालाना प्लान शुरू हो गया।',
    AppLang.en: 'Thank you! Your yearly plan has started.',
  },
  'plan.playFailed': {
    AppLang.ml: 'പേയ്‌മെൻ്റ് ഉറപ്പാക്കാനായില്ല. പണം പോയെങ്കിൽ ആപ്പ് വീണ്ടും തുറക്കുക, അല്ലെങ്കിൽ സഹായ ഇമെയിലിൽ അറിയിക്കുക.',
    AppLang.ta: 'பணத்தை உறுதி செய்ய முடியவில்லை. பணம் போயிருந்தால் ஆப்பை மீண்டும் திறக்கவும் அல்லது உதவி மின்னஞ்சலில் தெரிவிக்கவும்.',
    AppLang.hi: 'भुगतान की पुष्टि नहीं हुई। पैसा कटा हो तो ऐप फिर खोलें या सहायता ईमेल पर बताएँ।',
    AppLang.en: 'Could not confirm the payment. If money was taken, reopen the app or write to the support email.',
  },
  'plan.playMissing': {
    AppLang.ml: 'Google Play പ്ലാൻ ഇപ്പോൾ ലഭ്യമല്ല. കുറച്ച് കഴിഞ്ഞ് വീണ്ടും ശ്രമിക്കുക.',
    AppLang.ta: 'Google Play திட்டம் இப்போது கிடைக்கவில்லை. சிறிது நேரம் கழித்து முயற்சிக்கவும்.',
    AppLang.hi: 'Google Play प्लान अभी उपलब्ध नहीं। थोड़ी देर बाद कोशिश करें।',
    AppLang.en: 'The Google Play plan is not available right now. Please try again later.',
  },
};
