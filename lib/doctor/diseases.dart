/// Common cardamom and pepper problems for the visual guide and symptom checker.
///
/// DRAFT content based on general Spices Board / ICRI / KAU guidance.
/// Must be reviewed by a plant pathologist, and verified reference photos
/// added, before launch. No doses are given.
library;

import '../advisory/crop_calendar.dart';
import '../l10n/strings.dart';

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

const diseases = <Disease>[
  Disease(
    id: 'cd_capsule_rot',
    crop: Crop.cardamom,
    parts: {PlantPart.capsule, PlantPart.leaf},
    symptoms: {Symptom.rotting, Symptom.spots},
    urgent: true,
    chemicals: ['Bordeaux mixture 1%', 'Potassium Phosphonate', 'Trichoderma'],
    name: {
      AppLang.ml: 'അഴുകൽ (കായ് അഴുകൽ)',
      AppLang.ta: 'காய் அழுகல் (அழுகல்)',
      AppLang.hi: 'कैप्सूल सड़न (अज़ुकल)',
      AppLang.en: 'Capsule rot (Azhukal)',
    },
    signs: {
      AppLang.ml: 'കായകളിലും ഇലകളിലും വെള്ളം കെട്ടിയപോലുള്ള പാടുകൾ, പിന്നീട് അഴുകി കൊഴിയുന്നു.',
      AppLang.ta: 'காய்கள் மற்றும் இலைகளில் நீர் ஊறிய புள்ளிகள், பின்னர் அழுகி உதிரும்.',
      AppLang.hi:
          'कैप्सूल और पत्तों पर पानी भरे धब्बे, फिर सड़कर गिर जाते हैं।',
      AppLang.en:
          'Water-soaked patches on capsules and leaves that rot and drop.',
    },
    action: {
      AppLang.ml: 'രോഗം ബാധിച്ച ഭാഗങ്ങൾ മാറ്റി നശിപ്പിക്കുക. തണൽ കുറയ്ക്കുക. ഉടൻ കോപ്പർ മരുന്ന് തളിക്കുക.',
      AppLang.ta: 'பாதிக்கப்பட்ட பகுதிகளை அகற்றி அழிக்கவும். நிழலைக் குறைக்கவும். உடனே காப்பர் மருந்து தெளிக்கவும்.',
      AppLang.hi: 'संक्रमित हिस्से हटाकर नष्ट करें। छाया कम करें। तुरंत कॉपर दवा छिड़कें।',
      AppLang.en: 'Remove and destroy infected parts, thin the shade, and spray a copper fungicide right away.',
    },
  ),
  Disease(
    id: 'cd_rhizome_rot',
    crop: Crop.cardamom,
    parts: {PlantPart.stem, PlantPart.root},
    symptoms: {Symptom.rotting, Symptom.yellowing, Symptom.wilting},
    urgent: true,
    chemicals: ['Copper Oxychloride 50% WP', 'Trichoderma'],
    name: {
      AppLang.ml: 'കട ചീയൽ (റൈസോം അഴുകൽ)',
      AppLang.ta: 'கிழங்கு அழுகல்',
      AppLang.hi: 'प्रकंद सड़न',
      AppLang.en: 'Rhizome / clump rot',
    },
    signs: {
      AppLang.ml:
          'ഇലകൾ മഞ്ഞളിച്ച് വാടുന്നു. തണ്ട് ചുവട്ടിൽ ചീഞ്ഞ് എളുപ്പം ഒടിയുന്നു.',
      AppLang.ta:
          'இலைகள் மஞ்சளாகி வாடும். தண்டின் அடிப்பகுதி அழுகி எளிதில் உடையும்.',
      AppLang.hi: 'पत्ते पीले होकर मुरझाते हैं। तने का निचला हिस्सा सड़कर आसानी से टूटता है।',
      AppLang.en:
          'Leaves yellow and wilt; the stem base rots and breaks off easily.',
    },
    action: {
      AppLang.ml: 'വെള്ളക്കെട്ട് ഒഴിവാക്കുക. ചീഞ്ഞ കടകൾ മാറ്റുക. ചുവട്ടിൽ മരുന്ന് ഒഴിക്കുക.',
      AppLang.ta: 'நீர் தேங்குவதைத் தவிர்க்கவும். அழுகிய செடிகளை அகற்றவும். அடியில் மருந்து ஊற்றவும்.',
      AppLang.hi: 'पानी जमा न होने दें। सड़े पौधे हटाएँ। जड़ में दवा डालें।',
      AppLang.en:
          'Improve drainage, remove rotten clumps, and drench the base.',
    },
  ),
  Disease(
    id: 'cd_leaf_blight',
    crop: Crop.cardamom,
    parts: {PlantPart.leaf},
    symptoms: {Symptom.spots, Symptom.drying},
    chemicals: ['Carbendazim 12% + Mancozeb 63% WP'],
    name: {
      AppLang.ml: 'ചെന്തൽ (ഇല കരിച്ചിൽ)',
      AppLang.ta: 'இலைக் கருகல் (செந்தல்)',
      AppLang.hi: 'पत्ती झुलसा (चेंतल)',
      AppLang.en: 'Leaf blight (Chenthal)',
    },
    signs: {
      AppLang.ml: 'ഇലകളിൽ നീളമുള്ള ചുവന്ന-തവിട്ട് പാടുകൾ, ഇല ഉണങ്ങുന്നു.',
      AppLang.ta: 'இலைகளில் நீண்ட சிவப்பு-பழுப்பு புள்ளிகள், இலை காய்கிறது.',
      AppLang.hi: 'पत्तों पर लंबे लाल-भूरे धब्बे, पत्ते सूखते हैं।',
      AppLang.en: 'Long reddish-brown streaks on leaves that then dry up.',
    },
    action: {
      AppLang.ml: 'ഉണങ്ങിയ ഇലകൾ മുറിച്ചു മാറ്റുക. കൃഷി ഓഫീസറുടെ നിർദേശപ്രകാരം മരുന്ന് തളിക്കുക.',
      AppLang.ta: 'காய்ந்த இலைகளை வெட்டி அகற்றவும். வேளாண் அலுவலர் ஆலோசனைப்படி தெளிக்கவும்.',
      AppLang.hi:
          'सूखे पत्ते काटकर हटाएँ। कृषि अधिकारी की सलाह से छिड़काव करें।',
      AppLang.en:
          'Cut off dried leaves and spray as advised by the agri officer.',
    },
  ),
  Disease(
    id: 'cd_katte',
    crop: Crop.cardamom,
    parts: {PlantPart.leaf},
    symptoms: {Symptom.mosaic, Symptom.yellowing},
    name: {
      AppLang.ml: 'കട്ടെ രോഗം (മൊസൈക്)',
      AppLang.ta: 'கட்டே நோய் (மொசைக்)',
      AppLang.hi: 'कट्टे रोग (मोज़ेक)',
      AppLang.en: 'Katte (mosaic virus)',
    },
    signs: {
      AppLang.ml: 'ഇലകളിൽ പച്ചയും മഞ്ഞയും ഇടകലർന്ന വരകൾ. ചെടി മുരടിക്കുന്നു.',
      AppLang.ta:
          'இலைகளில் பச்சை-மஞ்சள் கலந்த கோடுகள். செடி வளர்ச்சி குன்றும்.',
      AppLang.hi: 'पत्तों पर हरी-पीली धारियाँ। पौधा बौना रह जाता है।',
      AppLang.en:
          'Pale green and yellow streaks on leaves; plants become stunted.',
    },
    action: {
      AppLang.ml: 'മരുന്ന് ഫലിക്കില്ല. രോഗമുള്ള ചെടി പിഴുതു നശിപ്പിക്കുക. രോഗമില്ലാത്ത തൈകൾ മാത്രം നടുക.',
      AppLang.ta: 'மருந்து பயனில்லை. நோயுள்ள செடியை பிடுங்கி அழிக்கவும். நோயற்ற நாற்றுகளை மட்டும் நடவும்.',
      AppLang.hi: 'दवा काम नहीं करती। रोगी पौधा उखाड़कर नष्ट करें। केवल स्वस्थ पौधे लगाएँ।',
      AppLang.en: 'No spray cures it. Uproot and destroy infected plants; plant only virus-free suckers.',
    },
  ),
  Disease(
    id: 'cd_thrips',
    crop: Crop.cardamom,
    parts: {PlantPart.capsule},
    symptoms: {Symptom.pestDamage},
    name: {
      AppLang.ml: 'ത്രിപ്സ് ആക്രമണം',
      AppLang.ta: 'த்ரிப்ஸ் தாக்குதல்',
      AppLang.hi: 'थ्रिप्स का हमला',
      AppLang.en: 'Thrips damage',
    },
    signs: {
      AppLang.ml: 'കായകളുടെ പുറംതൊലി ചൊറിപോലെ പരുക്കനാകുന്നു. വില കുറയുന്നു.',
      AppLang.ta: 'காய்களின் தோல் சொறி போல கரடுமுரடாகும். விலை குறையும்.',
      AppLang.hi: 'कैप्सूल का छिलका खुरदुरा, पपड़ीदार हो जाता है। दाम घटता है।',
      AppLang.en: 'Scabby, rough capsule skin that lowers the price.',
    },
    action: {
      AppLang.ml:
          'ഉണങ്ങിയ ഇലകളും ചവറും നീക്കുക. മരുന്നിന് കൃഷി ഓഫീസറെ സമീപിക്കുക.',
      AppLang.ta: 'காய்ந்த இலை, குப்பைகளை அகற்றவும். மருந்துக்கு வேளாண் அலுவலரை அணுகவும்.',
      AppLang.hi: 'सूखे पत्ते और कचरा हटाएँ। दवा के लिए कृषि अधिकारी से पूछें।',
      AppLang.en: 'Clear dry leaves and trash; ask the agri officer which spray to use.',
    },
  ),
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
