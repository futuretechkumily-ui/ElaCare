import 'strings.dart';

/// Strings for group ordering.
const Map<String, Map<AppLang, String>> groupStrings = {
  'grp.title': {
    AppLang.ml: 'ഗ്രൂപ്പ് ഓർഡർ',
    AppLang.ta: 'குழு ஆர்டர்',
    AppLang.hi: 'ग्रुप ऑर्डर',
    AppLang.en: 'Group orders',
  },
  'grp.hint': {
    AppLang.ml: 'അയൽക്കാരുമായി ഒന്നിച്ച് വാങ്ങിയാൽ കിഴിവ്: 10+ എണ്ണം 5%, 25+ 8%, 50+ 10%',
    AppLang.ta: 'அண்டை வீட்டாருடன் சேர்ந்து வாங்கினால் தள்ளுபடி: 10+ 5%, 25+ 8%, 50+ 10%',
    AppLang.hi: 'पड़ोसियों के साथ मिलकर खरीदें, छूट पाएँ: 10+ पर 5%, 25+ पर 8%, 50+ पर 10%',
    AppLang.en: 'Buy together with neighbours for a discount: 10+ units 5%, 25+ 8%, 50+ 10%',
  },
  'grp.start': {
    AppLang.ml: 'ഗ്രൂപ്പ് ഓർഡർ തുടങ്ങുക',
    AppLang.ta: 'குழு ஆர்டர் தொடங்கு',
    AppLang.hi: 'ग्रुप ऑर्डर शुरू करें',
    AppLang.en: 'Start group order',
  },
  'grp.join': {
    AppLang.ml: 'ചേരുക',
    AppLang.ta: 'சேர்',
    AppLang.hi: 'जुड़ें',
    AppLang.en: 'Join',
  },
  'grp.change': {
    AppLang.ml: 'എണ്ണം മാറ്റുക',
    AppLang.ta: 'அளவை மாற்று',
    AppLang.hi: 'मात्रा बदलें',
    AppLang.en: 'Change quantity',
  },
  'grp.place': {
    AppLang.ml: 'ഓർഡർ കടയിലേക്ക് അയയ്ക്കുക',
    AppLang.ta: 'கடைக்கு ஆர்டர் அனுப்பு',
    AppLang.hi: 'दुकान को ऑर्डर भेजें',
    AppLang.en: 'Send order to store',
  },
  'grp.qty': {
    AppLang.ml: 'നിങ്ങൾക്ക് എത്ര എണ്ണം വേണം?',
    AppLang.ta: 'உங்களுக்கு எத்தனை வேண்டும்?',
    AppLang.hi: 'आपको कितने चाहिए?',
    AppLang.en: 'How many do you need?',
  },
  'grp.ok': {
    AppLang.ml: 'ശരി',
    AppLang.ta: 'சரி',
    AppLang.hi: 'ठीक है',
    AppLang.en: 'OK',
  },
  'grp.units': {
    AppLang.ml: '{n} എണ്ണം · {m} പേർ',
    AppLang.ta: '{n} அலகு · {m} பேர்',
    AppLang.hi: '{n} यूनिट · {m} लोग',
    AppLang.en: '{n} units · {m} planters',
  },
  'grp.off': {
    AppLang.ml: '{pct}% കിഴിവ്',
    AppLang.ta: '{pct}% தள்ளுபடி',
    AppLang.hi: '{pct}% छूट',
    AppLang.en: '{pct}% off',
  },
  'grp.more': {
    AppLang.ml: '{n} എണ്ണം കൂടി ചേർന്നാൽ {pct}% കിഴിവ്',
    AppLang.ta: 'இன்னும் {n} சேர்ந்தால் {pct}% தள்ளுபடி',
    AppLang.hi: '{n} और जुड़ें तो {pct}% छूट',
    AppLang.en: '{n} more units for {pct}% off',
  },
  'grp.top': {
    AppLang.ml: 'ഏറ്റവും കൂടിയ കിഴിവ് ലഭിച്ചു',
    AppLang.ta: 'அதிகபட்ச தள்ளுபடி கிடைத்தது',
    AppLang.hi: 'सबसे बड़ी छूट मिल गई',
    AppLang.en: 'Top discount reached',
  },
  'grp.by': {
    AppLang.ml: 'തുടങ്ങിയത്: {name} · {date} വരെ',
    AppLang.ta: 'தொடங்கியவர்: {name} · {date} வரை',
    AppLang.hi: 'शुरू किया: {name} · {date} तक',
    AppLang.en: 'Started by {name} · until {date}',
  },
  'grp.mine': {
    AppLang.ml: 'നിങ്ങൾ: {n} എണ്ണം',
    AppLang.ta: 'நீங்கள்: {n}',
    AppLang.hi: 'आप: {n}',
    AppLang.en: 'You: {n}',
  },
  'grp.unitPrice': {
    AppLang.ml: 'ഒന്നിന് {price}',
    AppLang.ta: 'ஒன்றுக்கு {price}',
    AppLang.hi: 'प्रति यूनिट {price}',
    AppLang.en: '{price} each',
  },
  'grp.empty': {
    AppLang.ml: 'അടുത്ത് ഗ്രൂപ്പ് ഓർഡറുകൾ ഇല്ല. വളം/മരുന്ന് തിരയലിൽ നിന്ന് ഒന്ന് തുടങ്ങാം.',
    AppLang.ta:
        'அருகில் குழு ஆர்டர் இல்லை. உள்ளீடு தேடலில் இருந்து தொடங்கலாம்.',
    AppLang.hi: 'पास में कोई ग्रुप ऑर्डर नहीं। खाद/दवा खोज से शुरू करें।',
    AppLang.en: 'No group orders nearby. Start one from the input search.',
  },
  'grp.status.open': {
    AppLang.ml: 'ചേരാം',
    AppLang.ta: 'திறந்துள்ளது',
    AppLang.hi: 'खुला',
    AppLang.en: 'Open',
  },
  'grp.status.placed': {
    AppLang.ml: 'കടയിലേക്ക് അയച്ചു',
    AppLang.ta: 'கடைக்கு அனுப்பப்பட்டது',
    AppLang.hi: 'दुकान को भेजा',
    AppLang.en: 'Sent to store',
  },
  'grp.status.ready': {
    AppLang.ml: 'എടുക്കാൻ തയ്യാർ',
    AppLang.ta: 'எடுக்கத் தயார்',
    AppLang.hi: 'लेने के लिए तैयार',
    AppLang.en: 'Ready for pickup',
  },
  'grp.status.cancelled': {
    AppLang.ml: 'റദ്ദാക്കി',
    AppLang.ta: 'ரத்து',
    AppLang.hi: 'रद्द',
    AppLang.en: 'Cancelled',
  },
  'grp.storeTitle': {
    AppLang.ml: 'ഗ്രൂപ്പ് ഓർഡറുകൾ',
    AppLang.ta: 'குழு ஆர்டர்கள்',
    AppLang.hi: 'ग्रुप ऑर्डर',
    AppLang.en: 'Group orders',
  },
  'grp.markReady': {
    AppLang.ml: 'തയ്യാർ എന്ന് അറിയിക്കുക',
    AppLang.ta: 'தயார் எனக் குறி',
    AppLang.hi: 'तैयार बताएं',
    AppLang.en: 'Mark ready',
  },
  'n.group_placed': {
    AppLang.ml: 'പുതിയ ഗ്രൂപ്പ് ഓർഡർ: {product} × {qty}',
    AppLang.ta: 'புதிய குழு ஆர்டர்: {product} × {qty}',
    AppLang.hi: 'नया ग्रुप ऑर्डर: {product} × {qty}',
    AppLang.en: 'New group order: {product} × {qty}',
  },
  'n.group_ready': {
    AppLang.ml: 'ഗ്രൂപ്പ് ഓർഡർ ({product}) എടുക്കാൻ തയ്യാർ',
    AppLang.ta: 'குழு ஆர்டர் ({product}) எடுக்கத் தயார்',
    AppLang.hi: 'ग्रुप ऑर्डर ({product}) लेने के लिए तैयार',
    AppLang.en: 'Group order ({product}) is ready for pickup',
  },
};
