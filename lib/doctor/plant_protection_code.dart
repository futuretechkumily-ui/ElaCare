/// Spices Board "Plant Protection Code for Small Cardamom" (Version 1.0, 2020,
/// compiled by ICRI Myladumpara): the approved product list (Annexures 1–2),
/// waiting periods before harvest (Table 5) and the main rules.
///
/// Jinu (2026-12-16): the app follows this Code until the advisor gives
/// updates. Doses are shown per litre, as the expert asked.
library;

import '../guide/farm_guide.dart' show Dose;
import '../l10n/strings.dart';
import 'guide_overrides.dart';

enum PpcKind { fungicide, insecticide, bio }

/// One product named in the Code.
class PpcProduct {
  const PpcProduct({
    required this.id,
    required this.name,
    required this.kind,
    required this.targets,
    this.dose,
    this.doseNote,
    this.waitDays,
    this.registered = false,
    this.bannedInKerala = false,
    this.aliases = const [],
    this.changedAt,
  });
  final String id;

  /// Catalog name, so the input search finds it.
  final String name;
  final PpcKind kind;

  /// What the Code says it is for.
  final Map<AppLang, String> targets;

  /// Per litre of water.
  final Dose? dose;

  /// Extra mixing note, e.g. Bordeaux recipe.
  final Map<AppLang, String>? doseNote;

  /// Days to wait between the last spray and picking (Code, Table 5).
  final int? waitDays;

  /// In the Code's approved list (CIB&RC label claim on cardamom).
  final bool registered;

  /// Monocrotophos: listed, but banned in Kerala.
  final bool bannedInKerala;
  final List<String> aliases;

  /// When an advisor last corrected the dose, waiting days or approval.
  final DateTime? changedAt;

  PpcProduct withOverride(ProductOverride? o) => o == null
      ? this
      : PpcProduct(
          id: id,
          name: name,
          kind: kind,
          targets: targets,
          dose: o.dose ?? dose,
          doseNote: doseNote,
          waitDays: o.waitDays ?? waitDays,
          registered: o.registered ?? registered,
          bannedInKerala: bannedInKerala,
          aliases: aliases,
          changedAt: o.at ?? DateTime.now(),
        );

  bool matches(String text) {
    final t = text.toLowerCase();
    for (final n in [name, ...aliases]) {
      if (t.contains(n.toLowerCase())) return true;
    }
    return false;
  }
}

/// Products as the app shows them, with advisor corrections.
List<PpcProduct> get ppcProducts => [
  for (final p in builtInPpcProducts)
    p.withOverride(activeOverrides.products[p.id]),
];

const builtInPpcProducts = <PpcProduct>[
  PpcProduct(
    id: 'coc',
    name: 'Copper Oxychloride 50% WP',
    aliases: ['Copper oxychloride', 'COC'],
    kind: PpcKind.fungicide,
    registered: true,
    dose: Dose.perLitre(2, 'g'),
    waitDays: 21,
    targets: {
      AppLang.ml:
          'അഴുകൽ, ഇല ചീയൽ, ഇലപ്പുള്ളി, തുരുമ്പ്, ബ്ലോച്ച്, തൈ ചീയൽ, കട ചീയൽ',
      AppLang.ta: 'காய் அழுகல், இலை அழுகல், இலைப்புள்ளி, துரு, திட்டு, நாற்று அழுகல், கிழங்கு அழுகல்',
      AppLang.hi:
          'कैप्सूल सड़न, पत्ती सड़न, धब्बे, रतुआ, ब्लॉच, पौध सड़न, प्रकंद सड़न',
      AppLang.en: 'Capsule rot, leaf rot, leaf spot, rust, blotch, damping off, clump rot',
    },
  ),
  PpcProduct(
    id: 'fosetyl',
    name: 'Fosetyl-Aluminium 80% WP',
    aliases: ['Fosetyl'],
    kind: PpcKind.fungicide,
    registered: true,
    dose: Dose.perLitre(2, 'g'),
    waitDays: 20,
    targets: {
      AppLang.ml: 'അഴുകൽ, ഇല ചീയൽ, ഇല കരിച്ചിൽ',
      AppLang.ta: 'காய் அழுகல், இலை அழுகல், இலைக் கருகல்',
      AppLang.hi: 'कैप्सूल सड़न, पत्ती सड़न, पत्ती झुलसा',
      AppLang.en: 'Capsule rot, leaf rot, leaf blight',
    },
  ),
  PpcProduct(
    id: 'diafenthiuron',
    name: 'Diafenthiuron 50% WP',
    aliases: ['Diafenthiuron'],
    kind: PpcKind.insecticide,
    registered: true,
    dose: Dose.perLitre(0.8, 'g'),
    waitDays: 7,
    targets: {
      AppLang.ml: 'ത്രിപ്സ്, കായ്/ശരം തുരപ്പൻ',
      AppLang.ta: 'த்ரிப்ஸ், காய் துளைப்பான்',
      AppLang.hi: 'थ्रिप्स, कैप्सूल छेदक',
      AppLang.en: 'Thrips and capsule borer',
    },
  ),
  PpcProduct(
    id: 'quinalphos',
    name: 'Quinalphos 25% EC',
    aliases: ['Quinalphos'],
    kind: PpcKind.insecticide,
    registered: true,
    dose: Dose.perLitre(1.2, 'ml'),
    waitDays: 30,
    targets: {
      AppLang.ml: 'ത്രിപ്സ്',
      AppLang.ta: 'த்ரிப்ஸ்',
      AppLang.hi: 'थ्रिप्स',
      AppLang.en: 'Thrips',
    },
  ),
  PpcProduct(
    id: 'monocrotophos',
    name: 'Monocrotophos 36% SL',
    aliases: ['Monocrotophos'],
    kind: PpcKind.insecticide,
    registered: true,
    bannedInKerala: true,
    dose: Dose.perLitre(1, 'ml'),
    waitDays: 50,
    targets: {
      AppLang.ml: 'ത്രിപ്സ് (കേരളത്തിൽ നിരോധിച്ചത്)',
      AppLang.ta: 'த்ரிப்ஸ் (கேரளாவில் தடை)',
      AppLang.hi: 'थ्रिप्स (केरल में प्रतिबंधित)',
      AppLang.en: 'Thrips (banned in Kerala)',
    },
  ),
  PpcProduct(
    id: 'bordeaux',
    name: 'Bordeaux mixture 1%',
    aliases: ['Bordeaux'],
    kind: PpcKind.fungicide,
    dose: Dose.perLitre(10, 'g'),
    doseNote: {
      AppLang.ml: '100 ലിറ്റർ വെള്ളത്തിൽ 1 കിലോ തുരിശും 1 കിലോ ചുണ്ണാമ്പും (വെവ്വേറെ കലക്കി ചേർക്കുക)',
      AppLang.ta: '100 லி நீரில் 1 கிலோ மயில் துத்தம் + 1 கிலோ சுண்ணாம்பு (தனித்தனியாகக் கரைத்துக் கலக்கவும்)',
      AppLang.hi: '100 ली पानी में 1 किलो नीला थोथा + 1 किलो चूना (अलग-अलग घोलकर मिलाएँ)',
      AppLang.en: '1 kg copper sulphate + 1 kg lime in 100 L water (dissolve separately, then mix)',
    },
    targets: {
      AppLang.ml: 'അഴുകൽ, ചെന്തൽ, ഇല രോഗങ്ങൾ, തുരുമ്പ്, കായ് അറ്റം ചീയൽ',
      AppLang.ta: 'காய் அழுகல், செந்தல், இலை நோய்கள், துரு, காய் நுனி அழுகல்',
      AppLang.hi: 'कैप्सूल सड़न, चेंतल, पत्ती रोग, रतुआ, कैप्सूल सिरा सड़न',
      AppLang.en: 'Capsule rot, chenthal, leaf diseases, rust, capsule tip rot',
    },
  ),
  PpcProduct(
    id: 'trichoderma',
    name: 'Trichoderma (bio-fungicide)',
    aliases: ['Trichoderma'],
    kind: PpcKind.bio,
    targets: {
      AppLang.ml: 'അഴുകൽ, കട ചീയൽ, ഫ്യൂസേറിയം (കമ്പോസ്റ്റിനൊപ്പം മണ്ണിൽ)',
      AppLang.ta: 'அழுகல், கிழங்கு அழுகல், ஃபுசேரியம் (உரத்துடன் மண்ணில்)',
      AppLang.hi: 'सड़न, प्रकंद सड़न, फ़्यूज़ेरियम (खाद के साथ मिट्टी में)',
      AppLang.en: 'Capsule rot, clump rot, Fusarium (in soil with compost)',
    },
  ),
  PpcProduct(
    id: 'pseudomonas',
    name: 'Pseudomonas fluorescens',
    aliases: ['Pseudomonas'],
    kind: PpcKind.bio,
    targets: {
      AppLang.ml: 'ഫ്യൂസേറിയം (മണ്ണിൽ 1–2%)',
      AppLang.ta: 'ஃபுசேரியம் (மண்ணில் 1–2%)',
      AppLang.hi: 'फ़्यूज़ेरियम (मिट्टी में 1–2%)',
      AppLang.en: 'Fusarium (soil, 1–2%)',
    },
  ),
  PpcProduct(
    id: 'beauveria',
    name: 'Beauveria bassiana',
    aliases: ['Beauveria', 'Metarhizium'],
    kind: PpcKind.bio,
    targets: {
      AppLang.ml: 'വേരുപുഴു (കമ്പോസ്റ്റിനൊപ്പം ചുവട്ടിൽ)',
      AppLang.ta: 'வேர்ப்புழு (உரத்துடன் அடியில்)',
      AppLang.hi: 'जड़ की सुंडी (खाद के साथ जड़ में)',
      AppLang.en: 'Root grub (with compost at the plant base)',
    },
  ),
];

PpcProduct? ppcProductFor(String text) {
  for (final p in ppcProducts) {
    if (p.matches(text)) return p;
  }
  return null;
}

/// Picking date that respects the Code's waiting period for every product
/// sprayed on [sprayDay]. Null when none of [products] has a waiting period.
DateTime? safeToPickFrom(DateTime sprayDay, Iterable<String> products) {
  int? wait;
  for (final t in products) {
    final w = ppcProductFor(t)?.waitDays;
    if (w != null && (wait == null || w > wait)) wait = w;
  }
  if (wait == null) return null;
  final d = DateTime(sprayDay.year, sprayDay.month, sprayDay.day);
  return d.add(Duration(days: wait));
}

/// The Code's main do's and don'ts, in short.
const ppcRules = <Map<AppLang, String>>[
  {
    AppLang.ml: 'ആവശ്യമെങ്കിൽ മാത്രം മരുന്നടിക്കുക. കലണ്ടർ നോക്കി മരുന്നടിക്കരുത്; ആദ്യം കീടം/രോഗം ഉറപ്പിക്കുക.',
    AppLang.ta: 'தேவைப்பட்டால் மட்டும் தெளிக்கவும். நாள்காட்டி பார்த்து தெளிக்க வேண்டாம்; முதலில் பூச்சி/நோயை உறுதி செய்யவும்.',
    AppLang.hi:
        'ज़रूरत हो तभी छिड़कें। कैलेंडर देखकर नहीं; पहले कीट/रोग पक्का करें।',
    AppLang.en: 'Spray only when needed, never by the calendar; first confirm the pest or disease.',
  },
  {
    AppLang.ml: 'ഉച്ചയ്ക്ക് ശേഷം മാത്രം മരുന്നടിക്കുക. തേനീച്ചകൾക്കായി രാവിലെ 7–11 മരുന്നടിക്കരുത്.',
    AppLang.ta: 'மதியத்திற்குப் பின் மட்டும் தெளிக்கவும். தேனீக்களுக்காக காலை 7–11 வேண்டாம்.',
    AppLang.hi: 'दोपहर बाद ही छिड़कें। मधुमक्खियों के लिए सुबह 7–11 नहीं।',
    AppLang.en: 'Spray in the afternoon only; not 7–11 am, to protect bees.',
  },
  {
    AppLang.ml:
        'ഇലയുടെ അടിവശത്തും നന്നായി മരുന്നടിക്കുക. പല മരുന്നുകൾ ടാങ്കിൽ കലർത്തരുത്.',
    AppLang.ta: 'இலையின் அடிப்பக்கமும் நன்றாகத் தெளிக்கவும். பல மருந்துகளைத் தொட்டியில் கலக்க வேண்டாம்.',
    AppLang.hi:
        'पत्ती के नीचे भी अच्छी तरह छिड़कें। कई दवाएँ टंकी में न मिलाएँ।',
    AppLang.en: 'Cover the underside of leaves too. Do not tank-mix different pesticides.',
  },
  {
    AppLang.ml: 'പറിക്കുന്നതിന് മുമ്പുള്ള കാത്തിരിപ്പ് ദിവസം പാലിക്കുക. വിളവെടുപ്പിന് 30 ദിവസം മുമ്പ് മുതൽ കീടനാശിനി വേണ്ട.',
    AppLang.ta: 'அறுவடைக்கு முன் காத்திருப்பு நாட்களைப் பின்பற்றவும். அறுவடைக்கு 30 நாள் முன்பிருந்து பூச்சிக்கொல்லி வேண்டாம்.',
    AppLang.hi: 'तुड़ाई से पहले प्रतीक्षा दिन मानें। कटाई से 30 दिन पहले से कीटनाशक नहीं।',
    AppLang.en: 'Keep the waiting period before picking; no pesticide in the 30 days before harvest.',
  },
  {
    AppLang.ml: 'കടുത്ത വെയിലിലും കാറ്റിലും മഴയ്ക്ക് തൊട്ടുമുമ്പും ശേഷവും മരുന്നടിക്കരുത്. ഇരപിടിയന്മാരെ വിട്ട് 7 ദിവസത്തേക്ക് രാസമരുന്ന് വേണ്ട.',
    AppLang.ta: 'கடும் வெயில், காற்று, மழைக்கு முன்/பின் தெளிக்க வேண்டாம். இரைவிழுங்கிகளை விட்ட 7 நாள் ரசாயனம் வேண்டாம்.',
    AppLang.hi: 'तेज़ धूप, हवा, बारिश से ठीक पहले/बाद न छिड़कें। शिकारी कीट छोड़ने के 7 दिन तक रसायन नहीं।',
    AppLang.en: 'Not in strong sun or wind, or just before or after rain. No chemicals for 7 days after releasing natural enemies.',
  },
  {
    AppLang.ml: 'ഓരോ മരുന്നടിയും രേഖപ്പെടുത്തുക (ദിവസ ഷീറ്റ്). കയ്യുറ, മാസ്ക്, തൊപ്പി ധരിക്കുക. ഒഴിഞ്ഞ കുപ്പികൾ ചതച്ച് ജലസ്രോതസ്സിൽ നിന്ന് അകലെ കുഴിച്ചിടുക.',
    AppLang.ta: 'ஒவ்வொரு தெளிப்பையும் பதிவு செய்யவும் (தினசரி தாள்). கையுறை, முகமூடி, தொப்பி அணியவும். காலி டப்பாக்களை நசுக்கி நீர்நிலையிலிருந்து தொலைவில் புதைக்கவும்.',
    AppLang.hi: 'हर छिड़काव दर्ज करें (दैनिक शीट)। दस्ताने, मास्क, टोपी पहनें। ख़ाली डिब्बे कुचलकर पानी से दूर गाड़ें।',
    AppLang.en: 'Record every spray (daily sheet). Wear gloves, mask and cap. Crush empty containers and bury them away from water.',
  },
];

/// Field expert's general advice (via Jinu, 2026-12-16). DRAFT.
const expertRules = <Map<AppLang, String>>[
  {
    AppLang.ml: 'സമയം പാലിക്കുക: മരുന്നടി, വളം, ട്രാഷിംഗ് എല്ലാം കൃത്യ സമയത്ത്. ഏലം പരിചരണത്തോട് വളരെ പ്രതികരിക്കുന്ന ചെടിയാണ്; ശരിയായ സമയത്ത് ചെയ്താൽ പലമടങ്ങ് ഫലം.',
    AppLang.ta: 'நேரத்தைக் கடைப்பிடிக்கவும்: தெளிப்பு, உரம், சுத்தம் அனைத்தும் சரியான நேரத்தில். ஏலம் பராமரிப்புக்கு அதிகம் பதிலளிக்கும் செடி; சரியான நேரத்தில் செய்தால் பல மடங்கு பலன்.',
    AppLang.hi: 'समय का पालन करें: छिड़काव, खाद, सफ़ाई सब सही समय पर। इलायची देखभाल का बहुत जवाब देती है; सही समय पर करने से कई गुना फ़ायदा।',
    AppLang.en: 'Keep to the timing: spraying, fertilizer and trashing all on time. Cardamom responds strongly to care; the same work done at the right time gives many times the result.',
  },
  {
    AppLang.ml: 'കുറവുള്ള മൂലകം നോക്കി വളം ചെയ്യുക (മണ്ണ് പരിശോധന). pH നിയന്ത്രണം, ഫംഗസിന് മുൻകരുതൽ, കീട നിയന്ത്രണം — ഒരു കമ്പനി പോലെ പ്രൊഫഷണലായി തോട്ടം നടത്തുക.',
    AppLang.ta: 'குறைவான சத்தைப் பார்த்து உரமிடவும் (மண் பரிசோதனை). pH கட்டுப்பாடு, பூஞ்சைக்கு முன்னெச்சரிக்கை, பூச்சிக் கட்டுப்பாடு — ஒரு நிறுவனம் போல தோட்டத்தை நடத்தவும்.',
    AppLang.hi: 'जिस पोषक की कमी हो उसी के हिसाब से खाद दें (मिट्टी जाँच)। pH नियंत्रण, फफूंद से पहले बचाव, कीट नियंत्रण — बागान को एक कंपनी की तरह चलाएँ।',
    AppLang.en: 'Fertilize for the nutrient that is short (soil test). Control pH, prevent fungus in advance, manage pests: run the estate like a company.',
  },
  {
    AppLang.ml: 'ഏകദേശം 50% തണൽ വേണം. കൂടുതൽ തണലായാൽ പുതിയ ചിമ്പ് കുറയും, കായയ്ക്ക് നിറം കുറയും, ഫംഗസ് കൂടും. എന്നാൽ തണൽ മുഴുവൻ വെട്ടരുത്: ചൂട് കൂടുമ്പോൾ വേനലിൽ ചെടി നശിക്കും.',
    AppLang.ta: 'சுமார் 50% நிழல் வேண்டும். அதிக நிழலில் புதிய தண்டு குறையும், காய் நிறம் குறையும், பூஞ்சை கூடும். ஆனால் நிழலை முழுதும் வெட்ட வேண்டாம்: வெப்பம் கூடும்போது கோடையில் செடி அழியும்.',
    AppLang.hi: 'लगभग 50% छाया चाहिए। ज़्यादा छाया में नए तने कम, कैप्सूल का रंग कम, फफूंद ज़्यादा। पर पूरी छाया न काटें: बढ़ती गर्मी में पौधा गर्मियों में नष्ट हो जाता है।',
    AppLang.en: 'Keep about 50% shade. Too much shade means fewer new tillers, poor capsule colour and more fungus. But never clear all shade: with rising heat the plants burn in summer.',
  },
  {
    AppLang.ml: 'കാലാവസ്ഥാ മാറ്റമാണ് ഏറ്റവും വലിയ വെല്ലുവിളി: കടുത്ത ചൂടും പെട്ടെന്നുള്ള കനത്ത മഴയും. ആപ്പിലെ കാലാവസ്ഥാ നിർദ്ദേശം നോക്കി ജോലി പ്ലാൻ ചെയ്യുക.',
    AppLang.ta: 'காலநிலை மாற்றமே பெரிய சவால்: கடும் வெப்பம், திடீர் கனமழை. செயலியின் வானிலை ஆலோசனையைப் பார்த்து வேலையைத் திட்டமிடவும்.',
    AppLang.hi: 'जलवायु परिवर्तन सबसे बड़ी चुनौती है: तेज़ गर्मी और अचानक भारी बारिश। ऐप की मौसम सलाह देखकर काम की योजना बनाएँ।',
    AppLang.en: 'Climate change is the biggest risk: extreme heat and sudden heavy rain. Plan the work with the weather advice in the app.',
  },
];
