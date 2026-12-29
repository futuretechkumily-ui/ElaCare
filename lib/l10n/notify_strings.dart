import 'strings.dart';

/// Notification templates. {placeholders} come from the notification data.
const Map<String, Map<AppLang, String>> notifyStrings = {
  'n.title': {
    AppLang.ml: 'അറിയിപ്പുകൾ',
    AppLang.ta: 'அறிவிப்புகள்',
    AppLang.hi: 'सूचनाएँ',
    AppLang.en: 'Notifications',
  },
  'n.empty': {
    AppLang.ml: 'പുതിയ അറിയിപ്പുകൾ ഇല്ല',
    AppLang.ta: 'புதிய அறிவிப்புகள் இல்லை',
    AppLang.hi: 'कोई नई सूचना नहीं',
    AppLang.en: 'No notifications',
  },
  'n.quote_new': {
    AppLang.ml: '{lot} ലോട്ടിന് പുതിയ വില: {buyer} കിലോയ്ക്ക് {price}',
    AppLang.ta: '{lot} லாட்டுக்கு புதிய விலை: {buyer} கிலோவுக்கு {price}',
    AppLang.hi: 'लॉट {lot} पर नया भाव: {buyer} ने {price}/किलो दिया',
    AppLang.en: 'New quote on {lot}: {buyer} offers {price}/kg',
  },
  'n.quote_accepted': {
    AppLang.ml: '{planter} നിങ്ങളുടെ {price} വില സ്വീകരിച്ചു ({lot})',
    AppLang.ta: '{planter} உங்கள் {price} விலையை ஏற்றார் ({lot})',
    AppLang.hi: '{planter} ने आपका {price} भाव मान लिया ({lot})',
    AppLang.en: '{planter} accepted your {price}/kg quote ({lot})',
  },
  'n.lot_new': {
    AppLang.ml: '{place}-ൽ പുതിയ ഏലക്ക ലോട്ട് {lot}',
    AppLang.ta: '{place}-ல் புதிய ஏலம் லாட் {lot}',
    AppLang.hi: '{place} में नया इलायची लॉट {lot}',
    AppLang.en: 'New cardamom lot {lot} at {place}',
  },
  'n.booking_new': {
    AppLang.ml: 'പുതിയ ബുക്കിംഗ്: {planter}, {product} × {qty}',
    AppLang.ta: 'புதிய முன்பதிவு: {planter}, {product} × {qty}',
    AppLang.hi: 'नई बुकिंग: {planter}, {product} × {qty}',
    AppLang.en: 'New booking: {planter}, {product} × {qty}',
  },
  'n.booking_closed': {
    AppLang.ml: '{store}: {product} വാങ്ങൽ പൂർത്തിയായി ({amount})',
    AppLang.ta: '{store}: {product} வாங்குதல் முடிந்தது ({amount})',
    AppLang.hi: '{store}: {product} की खरीद पूरी ({amount})',
    AppLang.en: '{store}: {product} purchase completed ({amount})',
  },
  'n.task_new': {
    AppLang.ml: '{name}: {message}',
    AppLang.ta: '{name}: {message}',
    AppLang.hi: '{name}: {message}',
    AppLang.en: '{name}: {message}',
  },
  'n.worker_reply': {
    AppLang.ml: '{name}: {message}',
    AppLang.ta: '{name}: {message}',
    AppLang.hi: '{name}: {message}',
    AppLang.en: '{name}: {message}',
  },
  'n.advisor_reply': {
    AppLang.ml: 'നിങ്ങളുടെ ചോദ്യത്തിന് advisor മറുപടി നൽകി',
    AppLang.ta: 'உங்கள் கேள்விக்கு ஆலோசகர் பதில் அளித்தார்',
    AppLang.hi: 'आपके सवाल का सलाहकार ने जवाब दिया',
    AppLang.en: 'An advisor answered your question',
  },
  'n.spray_alert': {
    AppLang.ml: 'ഇന്ന് ഉച്ചയ്ക്ക് ശേഷം മഴ സാധ്യത. മരുന്നടി രാവിലെ തീർക്കുക.',
    AppLang.ta:
        'இன்று மதியத்திற்குப் பிறகு மழை வாய்ப்பு. காலையிலேயே தெளிக்கவும்.',
    AppLang.hi: 'आज दोपहर बाद बारिश की संभावना। छिड़काव सुबह ही कर लें।',
    AppLang.en: 'Rain likely this afternoon. Finish spraying in the morning.',
  },
};
