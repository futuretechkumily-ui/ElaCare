/// Common cardamom and pepper problems for the visual guide and symptom checker.
///
/// Cardamom entries follow the Spices Board Plant Protection Code (2020) and
/// the agri expert's notes (see cardamom_diseases.dart). Pepper entries are
/// general KAU / IISR guidance. All DRAFT until the advisor reviews them.
library;

import '../advisory/crop_calendar.dart';
import '../l10n/strings.dart';
import 'guide_overrides.dart';

part 'cardamom_diseases.dart';

/// Where the advice comes from.
enum DiseaseSource {
  /// Spices Board Plant Protection Code for Small Cardamom (2020).
  code,

  /// The agri expert's notes and photos.
  expert,

  /// Both: the Code's measures plus the expert's notes.
  both,

  /// General published guidance (pepper).
  general,
}

enum PlantPart { leaf, capsule, stem, root }

enum Symptom { spots, yellowing, wilting, rotting, mosaic, drying, pestDamage }

class Disease {
  const Disease({
    required this.id,
    required this.crop,
    required this.parts,
    required this.symptoms,
    required this.name,
    required this.signs,
    required this.action,
    this.chemicals = const [],
    this.urgent = false,
    this.months = const [],
    this.source = DiseaseSource.general,
    this.photos = 0,
    this.checkedAt,
  });
  final String id;
  final Crop crop;
  final Set<PlantPart> parts;
  final Set<Symptom> symptoms;
  final Map<AppLang, String> name;
  final Map<AppLang, String> signs;
  final Map<AppLang, String> action;

  /// Active chemicals to look up in the input search.
  final List<String> chemicals;

  /// Spreads fast: act within days.
  final bool urgent;

  /// Months (1–12) when it is most common; empty = any time.
  final List<int> months;

  final DiseaseSource source;

  /// Number of reference photos in assets/images/diseases/`<id>-N.jpg`.
  final int photos;

  /// When an advisor confirmed this entry in the app (null = not yet).
  final DateTime? checkedAt;

  /// This entry with an advisor's corrections applied. A language the
  /// advisor did not write shows their text in another language rather than
  /// the old advice.
  Disease withOverride(DiseaseOverride? o) {
    if (o == null) return this;
    Map<AppLang, String> text(
      Map<AppLang, String> base,
      Map<AppLang, String>? ov,
    ) {
      if (ov == null) return base;
      final fallback = ov[AppLang.en] ?? ov[AppLang.ml] ?? ov.values.first;
      return {for (final l in AppLang.values) l: ov[l] ?? fallback};
    }

    return Disease(
      id: id,
      crop: crop,
      parts: parts,
      symptoms: symptoms,
      name: name,
      signs: text(signs, o.signs),
      action: text(action, o.action),
      chemicals: o.chemicals ?? chemicals,
      urgent: urgent,
      months: o.months ?? months,
      source: source,
      photos: photos,
      checkedAt: o.checked ? (o.at ?? DateTime.now()) : null,
    );
  }

  List<String> get photoAssets => [
    for (var i = 1; i <= photos; i++) 'assets/images/diseases/$id-$i.jpg',
  ];

  /// Common in [month] (1–12)?
  bool inSeason(int month) => months.contains(month);

  /// How well this disease fits what the planter saw (0 = no match).
  int score(Crop c, PlantPart? part, Set<Symptom> seen) {
    if (c != crop) return 0;
    if (part != null && !parts.contains(part)) return 0;
    if (seen.isEmpty) return 1;
    return symptoms.intersection(seen).length * 2;
  }
}

/// Diseases matching [crop], [part] and [seen] symptoms, best match first.
List<Disease> checkSymptoms(Crop crop, PlantPart? part, Set<Symptom> seen) {
  final scored = [
    for (final d in diseases)
      if (d.score(crop, part, seen) > 0) (d, d.score(crop, part, seen)),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  return [for (final s in scored) s.$1];
}

/// The guide as the app shows it: built-in content plus advisor corrections.
List<Disease> get diseases => [
  for (final d in builtInDiseases)
    d.withOverride(activeOverrides.diseases[d.id]),
];

/// Content shipped with the app (Plant Protection Code + expert notes).
const builtInDiseases = <Disease>[
  ...cardamomDiseases,
  Disease(
    id: 'pp_quick_wilt',
    crop: Crop.pepper,
    parts: {PlantPart.stem, PlantPart.root, PlantPart.leaf},
    symptoms: {
      Symptom.wilting,
      Symptom.rotting,
      Symptom.yellowing,
      Symptom.spots,
    },
    urgent: true,
    chemicals: [
      'Bordeaux mixture 1%',
      'Copper Oxychloride 50% WP',
      'Potassium Phosphonate',
      'Trichoderma',
    ],
    name: {
      AppLang.ml: 'ദ്രുതവാട്ടം',
      AppLang.ta: 'விரைவு வாடல் (அடி அழுகல்)',
      AppLang.hi: 'त्वरित मुरझान (जड़ सड़न)',
      AppLang.en: 'Quick wilt (foot rot)',
    },
    signs: {
      AppLang.ml: 'കൊടി പെട്ടെന്ന് വാടുന്നു. ചുവട്ടിൽ കറുത്ത് ചീയുന്നു. ഇലയിൽ കറുത്ത പാടുകൾ.',
      AppLang.ta: 'கொடி திடீரென வாடும். அடிப்பகுதி கருத்து அழுகும். இலையில் கரும்புள்ளிகள்.',
      AppLang.hi:
          'बेल अचानक मुरझाती है। जड़ के पास काला सड़न। पत्तों पर काले धब्बे।',
      AppLang.en:
          'Vine wilts suddenly; dark rot at the collar; black spots on leaves.',
    },
    action: {
      AppLang.ml: 'ചത്ത കൊടി പിഴുതു കത്തിക്കുക. തടത്തിൽ വെള്ളം കെട്ടരുത്. ചുറ്റുമുള്ള കൊടികൾക്ക് ഉടൻ മരുന്ന് ഒഴിക്കുക.',
      AppLang.ta: 'இறந்த கொடியைப் பிடுங்கி எரிக்கவும். நீர் தேங்க விடாதீர்கள். சுற்றியுள்ள கொடிகளுக்கு உடனே மருந்து ஊற்றவும்.',
      AppLang.hi: 'मरी बेल उखाड़कर जलाएँ। पानी जमा न होने दें। आस-पास की बेलों में तुरंत दवा डालें।',
      AppLang.en: 'Uproot and burn dead vines, stop waterlogging, and drench nearby vines at once.',
    },
  ),
  Disease(
    id: 'pp_slow_decline',
    crop: Crop.pepper,
    parts: {PlantPart.root, PlantPart.leaf},
    symptoms: {Symptom.yellowing, Symptom.wilting, Symptom.drying},
    chemicals: ['Trichoderma', 'Pseudomonas fluorescens'],
    name: {
      AppLang.ml: 'സാവധാന വാട്ടം',
      AppLang.ta: 'மெதுவான வாடல்',
      AppLang.hi: 'धीमा मुरझान',
      AppLang.en: 'Slow decline',
    },
    signs: {
      AppLang.ml: 'ഇലകൾ പതുക്കെ മഞ്ഞളിച്ച് കൊഴിയുന്നു. വേരുകളിൽ മുഴകൾ.',
      AppLang.ta: 'இலைகள் மெதுவாக மஞ்சளாகி உதிரும். வேர்களில் முடிச்சுகள்.',
      AppLang.hi: 'पत्ते धीरे-धीरे पीले होकर गिरते हैं। जड़ों पर गांठें।',
      AppLang.en: 'Leaves slowly yellow and drop; knots (galls) on roots.',
    },
    action: {
      AppLang.ml: 'ജൈവവളവും ജീവാണു മരുന്നുകളും ചേർക്കുക. നിമാവിര പരിശോധനയ്ക്ക് കൃഷി ഓഫീസറെ സമീപിക്കുക.',
      AppLang.ta: 'இயற்கை உரம், உயிர் மருந்துகள் இடவும். நூற்புழு சோதனைக்கு வேளாண் அலுவலரை அணுகவும்.',
      AppLang.hi: 'जैविक खाद और जैव-दवाएँ डालें। सूत्रकृमि जांच के लिए कृषि अधिकारी से मिलें।',
      AppLang.en: 'Add organic manure and bio-agents; ask the agri officer to check for nematodes.',
    },
  ),
  Disease(
    id: 'pp_anthracnose',
    crop: Crop.pepper,
    parts: {PlantPart.capsule, PlantPart.leaf},
    symptoms: {Symptom.spots, Symptom.drying},
    chemicals: ['Bordeaux mixture 1%'],
    name: {
      AppLang.ml: 'പൊള്ളു രോഗം (ആന്ത്രാക്നോസ്)',
      AppLang.ta: 'ஆந்த்ராக்னோஸ் (பொல்லு)',
      AppLang.hi: 'एन्थ्रेक्नोज़ (पोल्लू रोग)',
      AppLang.en: 'Anthracnose (pollu disease)',
    },
    signs: {
      AppLang.ml:
          'മണികളിൽ തവിട്ടു പാടുകൾ, പിന്നെ കറുത്ത് പൊള്ളയായി പൊട്ടുന്നു.',
      AppLang.ta: 'மணிகளில் பழுப்புப் புள்ளிகள், பின் கருத்து உடைகிறது.',
      AppLang.hi: 'दानों पर भूरे धब्बे, फिर काले होकर फट जाते हैं।',
      AppLang.en: 'Brown spots on berries that turn black and crack.',
    },
    action: {
      AppLang.ml: 'രോഗം ബാധിച്ച തിരികൾ നീക്കുക. ബോർഡോ മിശ്രിതം തളിക്കുക.',
      AppLang.ta: 'பாதித்த கதிர்களை அகற்றவும். போர்டோ கலவை தெளிக்கவும்.',
      AppLang.hi: 'संक्रमित बालियाँ हटाएँ। बोर्डो मिश्रण छिड़कें।',
      AppLang.en: 'Remove infected spikes and spray Bordeaux mixture.',
    },
  ),
  Disease(
    id: 'pp_pollu_beetle',
    crop: Crop.pepper,
    parts: {PlantPart.capsule},
    symptoms: {Symptom.pestDamage, Symptom.drying},
    name: {
      AppLang.ml: 'പൊള്ളു വണ്ട്',
      AppLang.ta: 'பொல்லு வண்டு',
      AppLang.hi: 'पोल्लू भृंग',
      AppLang.en: 'Pollu beetle',
    },
    signs: {
      AppLang.ml: 'മണികൾ ഉള്ളു പൊള്ളയായി കറുക്കുന്നു. ഞെക്കിയാൽ പൊടിയുന്നു.',
      AppLang.ta: 'மணிகள் உள்ளே வெறுமையாகி கருக்கும். அழுத்தினால் நொறுங்கும்.',
      AppLang.hi:
          'दाने अंदर से खोखले और काले हो जाते हैं। दबाने पर चूर हो जाते हैं।',
      AppLang.en: 'Berries become hollow and black, and crumble when pressed.',
    },
    action: {
      AppLang.ml: 'തണൽ നിയന്ത്രിക്കുക. മരുന്നിന് കൃഷി ഓഫീസറെ സമീപിക്കുക.',
      AppLang.ta:
          'நிழலைக் கட்டுப்படுத்தவும். மருந்துக்கு வேளாண் அலுவலரை அணுகவும்.',
      AppLang.hi: 'छाया नियंत्रित करें। दवा के लिए कृषि अधिकारी से पूछें।',
      AppLang.en: 'Regulate shade; ask the agri officer which spray to use.',
    },
  ),
  Disease(
    id: 'pp_stunted',
    crop: Crop.pepper,
    parts: {PlantPart.leaf},
    symptoms: {Symptom.mosaic, Symptom.yellowing},
    name: {
      AppLang.ml: 'കുറ്റിരോഗം (വൈറസ്)',
      AppLang.ta: 'வளர்ச்சி குன்றல் (வைரஸ்)',
      AppLang.hi: 'बौनापन (वायरस)',
      AppLang.en: 'Stunted disease (virus)',
    },
    signs: {
      AppLang.ml: 'ഇലകൾ ചെറുതായി ചുരുണ്ട് മഞ്ഞ പാടുകൾ. കൊടി മുരടിക്കുന്നു.',
      AppLang.ta: 'இலைகள் சிறியதாகி சுருண்டு மஞ்சள் புள்ளிகள். கொடி குன்றும்.',
      AppLang.hi: 'पत्ते छोटे, मुड़े हुए, पीले धब्बे। बेल बौनी रहती है।',
      AppLang.en:
          'Small, crinkled leaves with yellow mottling; the vine is stunted.',
    },
    action: {
      AppLang.ml: 'മരുന്ന് ഫലിക്കില്ല. രോഗമുള്ള കൊടി നീക്കുക. രോഗമില്ലാത്ത തൈകൾ ഉപയോഗിക്കുക.',
      AppLang.ta: 'மருந்து பயனில்லை. நோயுள்ள கொடியை அகற்றவும். நோயற்ற நாற்றுகளைப் பயன்படுத்தவும்.',
      AppLang.hi: 'दवा काम नहीं करती। रोगी बेल हटाएँ। स्वस्थ पौध लगाएँ।',
      AppLang.en: 'No spray cures it. Remove infected vines; use virus-free planting material.',
    },
  ),
];
