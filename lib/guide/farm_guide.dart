/// Problem-wise remedy guide for cardamom ("Farm Manager").
///
/// Content comes from an agri expert's handwritten notes (14-12-2026) that
/// Jinu shared. Blanks in those notes are left as [RemedyOption.partnersPending]
/// or empty [GuideProblem.remedies] until the expert's audio transcripts are
/// added. Many of these mixes have no CIB&RC label claim for cardamom, so the
/// app shows everything as a DRAFT for agronomist review. Doses per 200 L
/// drum came from the expert's diary pages (2026-12-19).
library;

import '../l10n/strings.dart';

enum GuideCategory { insect, fungus, nutrient }

/// A spray dose, always per volume of water and never per acre: cardamom
/// estates spray 400 to 1000 L an acre depending on plant size, so a
/// per-acre figure (as used on the plains) confuses planters.
class Dose {
  const Dose.perLitre(this.amount, this.unit) : litres = 1;
  const Dose.per100L(this.amount, this.unit) : litres = 100;
  const Dose.per200L(this.amount, this.unit) : litres = 200;
  final double amount;

  /// 'ml' or 'g'.
  final String unit;
  final int litres;

  /// Amount for a sprayer [tankLitres] big, e.g. a 200 L drum.
  double forTank(double tankLitres) => amount * tankLitres / litres;

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  /// "2 ml / 1 L", "100 ml / 200 L".
  String get label => '${_n(amount)} $unit / $litres L';

  /// Amount per one 200 L drum, the usual estate measure.
  String get perDrum => '${_n(forTank(200))} $unit / 200 L';
}

/// One way to treat a problem: a main active chemical, mixed with
/// [partners] (one of them when there are several).
const _neemNote = {
  AppLang.ml: 'വേപ്പെണ്ണ ppm അനുസരിച്ച്, 200 ലിറ്റർ ഡ്രമ്മിന്: 300 ppm – 400 ml, 1500 ppm – 300 ml, 10000 ppm – 100 ml. വേനലിൽ തണ്ടുതുരപ്പൻ, ചൊറി (thrips), വെള്ളീച്ച മരുന്നിന്റെ കൂടെ ചേർക്കാം. (വിദഗ്ധൻ, 20-12-2026; ഉറപ്പാക്കുന്നു)',
  AppLang.ta: 'வேப்ப எண்ணெய் ppm படி, 200 லிட்டர் டிரம்முக்கு: 300 ppm – 400 ml, 1500 ppm – 300 ml, 10000 ppm – 100 ml. கோடையில் தண்டு துளைப்பான், த்ரிப்ஸ், வெள்ளை ஈ மருந்துடன் சேர்க்கலாம்.',
  AppLang.hi: 'नीम तेल ppm के अनुसार, 200 लीटर ड्रम के लिए: 300 ppm – 400 ml, 1500 ppm – 300 ml, 10000 ppm – 100 ml। गर्मी में तना छेदक, थ्रिप्स, सफ़ेद मक्खी की दवा के साथ मिलाएँ।',
  AppLang.en: 'Neem oil by strength, per 200 L drum: 300 ppm – 400 ml, 1500 ppm – 300 ml, 10000 ppm – 100 ml. In summer it can be added to the stem borer, thrips and whitefly sprays. (Expert, 20-12-2026; being confirmed)',
};

class RemedyOption {
  const RemedyOption(
    this.main, {
    this.partners = const [],
    this.partnersPending = false,
    this.dose,
    this.doses = const {},
    this.together = false,
    this.note = const {},
  });
  final String main;
  final List<String> partners;

  /// Mix [main] with ALL [partners] (otherwise with one of them).
  final bool together;

  /// How to apply, e.g. "drench 10–15 L at the root zone".
  final Map<AppLang, String> note;

  /// The expert left the partner list blank; to be filled in.
  final bool partnersPending;

  /// Null until the expert confirms it.
  final Dose? dose;

  /// Dose of each chemical in the mix, by name (expert notes page 2).
  final Map<String, Dose> doses;

  /// Every chemical named in this option, for store search.
  List<String> get chemicals => [main, ...partners];
}

class GuideProblem {
  const GuideProblem({
    required this.id,
    required this.category,
    required this.name,
    this.group,
    this.remedies = const [],
    this.items = const [],
    this.notes = const {},
    this.sameAs,
  });
  final String id;
  final GuideCategory category;
  final Map<AppLang, String> name;

  /// Expert notes shown above the options (timing, how to apply).
  final Map<AppLang, String> notes;

  /// The expert said "same as" another problem: its options are shown.
  final String? sameAs;

  /// Sub-heading inside a category, e.g. 'guide.grp.soil' for soil pests.
  final String? group;
  final List<RemedyOption> remedies;

  /// For nutrients: the elements or products in this group.
  final List<String> items;

  /// Options to show: own, or those of [sameAs].
  List<RemedyOption> get options => remedies.isNotEmpty || sameAs == null
      ? remedies
      : guideProblems.firstWhere((p) => p.id == sameAs).remedies;

  /// Nothing filled in yet beyond the name.
  bool get pending =>
      options.isEmpty && items.isEmpty && notes.isEmpty ||
      options.any((r) => r.partnersPending);
}

const _bioDrench = {
  AppLang.ml: 'ജൈവം: 200–300 ml / 200 ലിറ്റർ. ഓരോ ചെടിയുടെ വേരുഭാഗത്തും 10–15 ലിറ്റർ ഒഴിക്കുക. രാസമരുന്നുമായി ചേർക്കരുത്.',
  AppLang.en: 'Biological: 200–300 ml / 200 L. Drench 10–15 L at the root zone of each plant. Do not mix with chemicals.',
};

const _thripsOptions = <RemedyOption>[
  RemedyOption('Fluxametamide 10% EC', dose: Dose.per200L(40, 'ml')),
  RemedyOption('Spinetoram 11.7% SC', dose: Dose.per200L(60, 'ml')),
  RemedyOption('Broflanilide 20% SC', dose: Dose.per200L(20, 'ml')),
  RemedyOption('Imidacloprid 17.8% SL', dose: Dose.per200L(35, 'ml')),
  RemedyOption('Thiamethoxam 25% WG', dose: Dose.per200L(100, 'g')),
  RemedyOption('Acetamiprid 20% SP', dose: Dose.per200L(100, 'g')),
  RemedyOption('Quinalphos 25% EC', dose: Dose.per200L(400, 'ml')),
  RemedyOption('Phenthoate 50% EC', dose: Dose.per200L(400, 'ml')),
];

const _rotNotes = {
  AppLang.ml: 'ഫൈറ്റോഫ്തോറ, പിത്തിയം, റൈസോക്ടോണിയ: ഒരേ മരുന്നുകൾ. ആദ്യം കുമ്മായം/ഡോളമൈറ്റ്. മഴ കാരണം മരുന്നടിക്കാൻ പറ്റാത്തപ്പോൾ: നീറ്റിയ കുമ്മായം 10 കിലോ + COC 1 കിലോ + മെറ്റാലാക്സിൽ 100–200 ഗ്രാം നന്നായി തിരുമ്മി യോജിപ്പിച്ച് ചെടിക്കുള്ളിലും ചുറ്റിനും തൂളുക. കൊത്തഴുകലിന് മരുന്നടിക്കുകയും ചുവട്ടിൽ ഒഴിക്കുകയും വേണം. കുമിൾ മരുന്നിനൊപ്പം ഇടവിട്ട് ബാക്ടീരിയ മരുന്നും നൽകുക: ബാക്ടീരിയകൾ കുമിളിനെ പരത്തും.',
  AppLang.en: 'Phytophthora, Pythium and Rhizoctonia take the same products. Lime or dolomite first. When rain stops spraying: rub 10 kg slaked lime + 1 kg COC + 100–200 g metalaxyl together well and dust it inside and around each clump. Clump rot needs both spraying and drenching. Alternate a bactericide with the fungicide rounds: bacteria carry the fungus.',
};

const _semiDrench = {
  AppLang.ml: 'മരുന്നടിക്കുകയും ചുവട്ടിൽ ഒഴിക്കുകയും (സെമി ഡ്രഞ്ച്) ചെയ്യുക. ഒരു പശ (sticker) ചേർക്കുക.',
  AppLang.en: 'Spray and pour at the base (semi-drench). Add a sticker.',
};

const _rotOptions = <RemedyOption>[
  RemedyOption(
    'Bordeaux mixture 1%',
    partners: ['Copper sulphate', 'Lime powder'],
    together: true,
    doses: {
      'Copper sulphate': Dose.per100L(1000, 'g'),
      'Lime powder': Dose.per100L(1000, 'g'),
    },
  ),
  RemedyOption(
    'Copper Oxychloride 50% WP',
    doses: {'Copper Oxychloride 50% WP': Dose.per200L(400, 'g')},
  ),
  RemedyOption(
    'Copper Oxychloride 50% WP',
    partners: ['Metalaxyl'],
    together: true,
    doses: {
      'Copper Oxychloride 50% WP': Dose.per200L(300, 'g'),
      'Metalaxyl': Dose.per200L(100, 'g'),
    },
  ),
  RemedyOption(
    'Metalaxyl + Mancozeb',
    doses: {'Metalaxyl + Mancozeb': Dose.per200L(200, 'g')},
  ),
  RemedyOption('Dimethomorph', doses: {'Dimethomorph': Dose.per200L(200, 'g')}),
  RemedyOption(
    'Copper Oxychloride 50% WP',
    partners: ['Pencycuron'],
    together: true,
    doses: {
      'Copper Oxychloride 50% WP': Dose.per200L(300, 'g'),
      'Pencycuron': Dose.per200L(300, 'ml'),
    },
    note: _semiDrench,
  ),
  RemedyOption(
    'Copper Oxychloride 50% WP',
    partners: ['Mancozeb 75% WP', 'Cymoxanil'],
    together: true,
    doses: {
      'Copper Oxychloride 50% WP': Dose.per200L(300, 'g'),
      'Mancozeb 75% WP': Dose.per200L(250, 'g'),
      'Cymoxanil': Dose.per200L(100, 'g'),
    },
    note: _semiDrench,
  ),
  RemedyOption(
    'Thifluzamide',
    partners: ['Cymoxanil'],
    together: true,
    doses: {
      'Thifluzamide': Dose.per200L(150, 'ml'),
      'Cymoxanil': Dose.per200L(100, 'g'),
    },
    note: _semiDrench,
  ),
  RemedyOption(
    'Copper hydroxide (Kocide 2000)',
    partners: ['Metalaxyl'],
    together: true,
    doses: {
      'Copper hydroxide (Kocide 2000)': Dose.per200L(300, 'g'),
      'Metalaxyl': Dose.per200L(100, 'g'),
    },
    note: {
      AppLang.ml: 'ചുവട് ഉൾപ്പെടെ നന്നായി മരുന്നടിക്കുക. Kocide 2000, 5000 എന്ന് രണ്ട് ഗ്രേഡ് ഉണ്ട്.',
      AppLang.en: 'Spray well, including the base. Kocide comes in two grades, 2000 and 5000.',
    },
  ),
];

List<GuideProblem> problemsIn(GuideCategory c) => [
  for (final p in guideProblems)
    if (p.category == c) p,
];

const guideProblems = <GuideProblem>[
  // ---- Insects (expert notes page 2) ----
  GuideProblem(
    id: 'stem_borer',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'തണ്ടുതുരപ്പൻ',
      AppLang.ta: 'தண்டு துளைப்பான்',
      AppLang.hi: 'तना छेदक',
      AppLang.en: 'Stem borer',
    },
    // Expert notes page 1: six options; page 2 added doses per 200 L drum
    // and emamectin benzoate.
    remedies: [
      RemedyOption(
        'Chlorantraniliprole 18.5% SC',
        partners: [
          'Imidacloprid 17.8% SL',
          'Thiamethoxam 30% FS',
          'Acetamiprid 20% SP',
          'Imidacloprid 70% WG',
        ],
        doses: {
          'Chlorantraniliprole 18.5% SC': Dose.per200L(30, 'ml'),
          'Imidacloprid 17.8% SL': Dose.per200L(70, 'ml'),
          'Thiamethoxam 30% FS': Dose.per200L(100, 'ml'),
          'Acetamiprid 20% SP': Dose.per200L(100, 'g'),
          'Imidacloprid 70% WG': Dose.per200L(30, 'g'),
        },
      ),
      RemedyOption(
        'Cyclaniliprole 10% DC',
        partners: ['Imidacloprid', 'Acetamiprid', 'Thiamethoxam'],
        doses: {'Cyclaniliprole 10% DC': Dose.per200L(80, 'ml')},
      ),
      RemedyOption(
        'Fipronil 15% + Chlorantraniliprole',
        dose: Dose.per200L(100, 'ml'),
      ),
      RemedyOption('Lambda-cyhalothrin', partnersPending: true),
      RemedyOption('Pyriproxyfen', partners: ['Bifenthrin']),
      RemedyOption('Cyantraniliprole', partnersPending: true),
      RemedyOption('Emamectin benzoate 5%', partnersPending: true),
    ],
  ),
  // Expert diary pages (Jinu, 2026-12-19): doses per 200 L drum.
  GuideProblem(
    id: 'thrips',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'ത്രിപ്സ് (ഇലപ്പേൻ)',
      AppLang.ta: 'த்ரிப்ஸ் (இலைப்பேன்)',
      AppLang.hi: 'थ्रिप्स',
      AppLang.en: 'Thrips',
    },
    notes: {
      AppLang.ml: 'ഒരു തവണ ഒരു മരുന്ന് മാത്രം. അടുത്ത റൗണ്ടിൽ വേറെ ഗ്രൂപ്പിലെ മരുന്ന് മാറ്റി ഉപയോഗിക്കുക.',
      AppLang.en:
          'Use one product per round and switch to a different one next round.',
    },
    remedies: _thripsOptions,
  ),
  GuideProblem(
    id: 'scales',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'ശൽക്കകീടം (സ്കെയിൽ, ഊറൻ)',
      AppLang.ta: 'செதில் பூச்சி',
      AppLang.hi: 'स्केल कीट',
      AppLang.en: 'Scale insects',
    },
    remedies: [
      RemedyOption(
        'Dinotefuran 20% SG',
        doses: {'Dinotefuran 20% SG': Dose.per200L(100, 'g')},
      ),
      RemedyOption(
        'Acephate 75% SP',
        partners: ['Dimethoate 30% EC'],
        together: true,
        doses: {
          'Acephate 75% SP': Dose.per200L(200, 'g'),
          'Dimethoate 30% EC': Dose.per200L(200, 'ml'),
        },
      ),
      RemedyOption(
        'Fipronil 40% + Imidacloprid 40% WG',
        doses: {'Fipronil 40% + Imidacloprid 40% WG': Dose.per200L(40, 'g')},
      ),
      RemedyOption(
        'Abamectin 1.9% EC',
        doses: {'Abamectin 1.9% EC': Dose.per200L(200, 'ml')},
      ),
      RemedyOption(
        'Acephate 95% SG',
        doses: {'Acephate 95% SG': Dose.per200L(150, 'g')},
      ),
      RemedyOption(
        'Dinotefuran 15% + Pymetrozine 45% WG',
        doses: {'Dinotefuran 15% + Pymetrozine 45% WG': Dose.per200L(100, 'g')},
      ),
    ],
  ),
  GuideProblem(
    id: 'mites',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'മണ്ഡരി (മൈറ്റ്)',
      AppLang.ta: 'சிலந்திப் பேன்',
      AppLang.hi: 'माइट (कुटकी)',
      AppLang.en: 'Mites',
    },
  ),
  GuideProblem(
    id: 'sucking_pests',
    category: GuideCategory.insect,
    sameAs: 'thrips',
    name: {
      AppLang.ml: 'നീരൂറ്റുന്ന മറ്റു കീടങ്ങൾ',
      AppLang.ta: 'சாறு உறிஞ்சும் பிற பூச்சிகள்',
      AppLang.hi: 'अन्य रस चूसक कीट',
      AppLang.en: 'Other sucking pests',
    },
    notes: {
      AppLang.ml: 'എക്സ്പെർട്ട്: ത്രിപ്സിന് ഉള്ള അതേ മരുന്നുകളും അളവുകളും.',
      AppLang.en: 'Expert: the same products and doses as for thrips.',
    },
  ),
  GuideProblem(
    id: 'early_capsule_borer',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'കായ്തുരപ്പൻ (ആദ്യഘട്ടം)',
      AppLang.ta: 'காய் துளைப்பான் (ஆரம்ப நிலை)',
      AppLang.hi: 'कैप्सूल छेदक (शुरुआती)',
      AppLang.en: 'Early capsule borer',
    },
    notes: {
      AppLang.ml: 'എക്സ്പെർട്ട്: തണ്ടുതുരപ്പന് ഉള്ള മിക്സുകളും ഉപയോഗിക്കാം.',
      AppLang.en: 'Expert: the stem borer mixes can also be used.',
    },
    remedies: [
      RemedyOption(
        'Spinetoram 11.7% SC',
        doses: {'Spinetoram 11.7% SC': Dose.per200L(60, 'ml')},
      ),
      RemedyOption(
        'Chlorantraniliprole 18.5% SC',
        partners: ['Thiamethoxam 30% FS'],
        together: true,
        doses: {'Chlorantraniliprole 18.5% SC': Dose.per200L(30, 'ml')},
      ),
    ],
  ),
  GuideProblem(
    id: 'aphid',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'മുഞ്ഞ (ഏഫിഡ്)',
      AppLang.ta: 'அசுவினி',
      AppLang.hi: 'माहू (एफिड)',
      AppLang.en: 'Aphids',
    },
    remedies: [
      RemedyOption(
        'Lambda-cyhalothrin + Thiamethoxam',
        partners: ['Neem oil'],
        together: true,
        doses: {'Lambda-cyhalothrin + Thiamethoxam': Dose.per200L(50, 'ml')},
        note: _neemNote,
      ),
    ],
  ),
  GuideProblem(
    id: 'whitefly',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'വെള്ളീച്ച',
      AppLang.ta: 'வெள்ளை ஈ',
      AppLang.hi: 'सफ़ेद मक्खी',
      AppLang.en: 'Whitefly',
    },
    remedies: [
      RemedyOption(
        'Imidacloprid 17.8% SL',
        partners: ['Neem oil'],
        together: true,
        doses: {'Imidacloprid 17.8% SL': Dose.per200L(30, 'ml')},
        note: _neemNote,
      ),
      RemedyOption(
        'Acetamiprid 20% SP',
        doses: {'Acetamiprid 20% SP': Dose.per200L(100, 'g')},
      ),
      RemedyOption(
        'Abamectin 1.9% EC',
        doses: {'Abamectin 1.9% EC': Dose.per200L(200, 'ml')},
      ),
    ],
  ),
  GuideProblem(
    id: 'nematodes',
    category: GuideCategory.insect,
    group: 'guide.grp.soil',
    name: {
      AppLang.ml: 'നിമാവിരകൾ',
      AppLang.ta: 'நூற்புழுக்கள்',
      AppLang.hi: 'सूत्रकृमि (निमेटोड)',
      AppLang.en: 'Nematodes',
    },
    notes: {
      AppLang.ml: 'ജൈവ നിയന്ത്രണം: 200 ലിറ്ററിൽ കലക്കി ഓരോ ചെടിയുടെയും വേരുഭാഗത്ത് 10–15 ലിറ്റർ ഒഴിക്കുക (drench). ജൈവ മരുന്നും രാസമരുന്നും ഒരേ സമയം ചേർക്കരുത്.',
      AppLang.en: 'Biological control: mix in 200 L and drench 10–15 L at the root zone of each plant. Do not apply biologicals together with chemicals.',
    },
    remedies: [
      RemedyOption('Fluopyram'),
      RemedyOption(
        'Cartap hydrochloride 50% SP',
        partners: [
          'Cypermethrin 10% EC',
          'Dimethoate 30% EC',
          'Abamectin 1.9% EC',
        ],
        doses: {
          'Cartap hydrochloride 50% SP': Dose.per200L(200, 'g'),
          'Cypermethrin 10% EC': Dose.per200L(200, 'ml'),
          'Dimethoate 30% EC': Dose.per200L(200, 'ml'),
          'Abamectin 1.9% EC': Dose.per200L(150, 'ml'),
        },
      ),
      RemedyOption(
        'Fipronil 40% + Imidacloprid 40% WG',
        doses: {'Fipronil 40% + Imidacloprid 40% WG': Dose.per200L(40, 'g')},
      ),
      RemedyOption(
        'Imidacloprid 17.8% SL',
        partners: ['Thiamethoxam 25% WG'],
        together: true,
        doses: {
          'Imidacloprid 17.8% SL': Dose.per200L(35, 'ml'),
          'Thiamethoxam 25% WG': Dose.per200L(100, 'g'),
        },
      ),
      RemedyOption(
        'Paecilomyces lilacinus',
        dose: Dose.per200L(300, 'ml'),
        note: _bioDrench,
      ),
      RemedyOption(
        'Pochonia chlamydosporia',
        dose: Dose.per200L(300, 'ml'),
        note: _bioDrench,
      ),
    ],
  ),
  GuideProblem(
    id: 'root_grubs',
    category: GuideCategory.insect,
    group: 'guide.grp.soil',
    name: {
      AppLang.ml: 'വേരുതീനിപ്പുഴു',
      AppLang.ta: 'வேர்ப் புழு',
      AppLang.hi: 'जड़ की सूंडी',
      AppLang.en: 'Root grubs',
    },
    remedies: [
      RemedyOption(
        'Metarhizium anisopliae',
        dose: Dose.per200L(300, 'ml'),
        note: _bioDrench,
      ),
      RemedyOption(
        'Entomopathogenic nematodes (EPN)',
        note: {
          AppLang.ml: 'ഓരോ ചെടിയുടെ വേരുഭാഗത്തും 3–4 എണ്ണം.',
          AppLang.en: '3–4 per plant at the root zone.',
        },
      ),
      RemedyOption(
        'Chlorpyrifos 20% EC',
        doses: {'Chlorpyrifos 20% EC': Dose.per200L(600, 'ml')},
      ),
      RemedyOption(
        'Chlorpyrifos 50% EC',
        doses: {'Chlorpyrifos 50% EC': Dose.per200L(300, 'ml')},
      ),
    ],
  ),
  // ---- Fungal diseases ----
  GuideProblem(
    id: 'fusarium',
    category: GuideCategory.fungus,
    name: {
      AppLang.ml: 'ഫ്യൂസേറിയം',
      AppLang.ta: 'ஃபியூசேரியம்',
      AppLang.hi: 'फ्यूजेरियम',
      AppLang.en: 'Fusarium',
    },
    notes: {
      AppLang.ml: 'തട്ട മഞ്ഞളിക്കും, ഇലപ്പോള പൊളിയും, ചിമ്പ് ഒടിഞ്ഞ് തട്ട മറിയും. ഓരോ കുമിൾനാശിനിക്കും ഓരോ പ്രവർത്തന രീതിയാണ്; ഒരേ ഗ്രൂപ്പ് ആവർത്തിക്കാതെ മാറി മാറി ഉപയോഗിക്കുക ("കുമിൾനാശിനികൾ: തരങ്ങൾ" ലേഖനം വായിക്കുക). സീസൺ അനുസരിച്ച് 3–4 പ്രതിരോധ റൗണ്ട്.',
      AppLang.en: 'Clumps yellow, leaf sheaths peel, tillers break and clumps fall. Each fungicide works in its own way: rotate groups instead of repeating one (read the article "Fungicides: types"). Give 3–4 preventive rounds by season.',
    },
    remedies: [
      RemedyOption(
        'Azoxystrobin + Tebuconazole',
        dose: Dose.per200L(150, 'ml'),
      ),
      RemedyOption('Propiconazole 25% EC', dose: Dose.per200L(200, 'ml')),
      RemedyOption(
        'Tebuconazole 50% + Trifloxystrobin 25% WG',
        dose: Dose.per200L(100, 'g'),
      ),
      RemedyOption('Carbendazim + Mancozeb', dose: Dose.per200L(400, 'g')),
      RemedyOption(
        'Azoxystrobin + Myclobutanil',
        dose: Dose.per200L(100, 'ml'),
      ),
      RemedyOption('Thiophanate-methyl 70% WP', dose: Dose.per200L(400, 'g')),
    ],
  ),
  GuideProblem(
    id: 'phytophthora',
    category: GuideCategory.fungus,
    name: {
      AppLang.ml: 'ഫൈറ്റോഫ്തോറ (അഴുകൽ, തട്ടമറിച്ചിൽ)',
      AppLang.ta: 'பைட்டோப்தோரா',
      AppLang.hi: 'फाइटोफ्थोरा',
      AppLang.en: 'Phytophthora (rot)',
    },
    notes: _rotNotes,
    remedies: _rotOptions,
  ),
  GuideProblem(
    id: 'pythium',
    category: GuideCategory.fungus,
    sameAs: 'phytophthora',
    name: {
      AppLang.ml: 'പിത്തിയം',
      AppLang.ta: 'பித்தியம்',
      AppLang.hi: 'पिथियम',
      AppLang.en: 'Pythium',
    },
    notes: _rotNotes,
  ),
  GuideProblem(
    id: 'rhizoctonia',
    category: GuideCategory.fungus,
    sameAs: 'phytophthora',
    name: {
      AppLang.ml: 'റൈസോക്ടോണിയ',
      AppLang.ta: 'ரைசோக்டோனியா',
      AppLang.hi: 'राइज़ोक्टोनिया',
      AppLang.en: 'Rhizoctonia',
    },
    notes: _rotNotes,
  ),
  // ---- Nutrients ----
  GuideProblem(
    id: 'ph',
    category: GuideCategory.nutrient,
    items: ['Lime powder', 'Dolomite'],
    name: {
      AppLang.ml: 'മണ്ണിന്റെ pH (കുമ്മായം / ഡോളമൈറ്റ്)',
      AppLang.ta: 'மண் pH (சுண்ணாம்பு / டோலமைட்)',
      AppLang.hi: 'मिट्टी का pH (चूना / डोलोमाइट)',
      AppLang.en: 'Soil pH (lime / dolomite)',
    },
    notes: {
      AppLang.ml: 'ആദ്യം എല്ലാ തോട്ടത്തിലും കുമ്മായമോ ഡോളമൈറ്റോ ഇടുക. മണ്ണ് പരിശോധിച്ച ശേഷം ഏപ്രിൽ–മെയ് മാസങ്ങളിൽ തോട്ടത്തിൽ മുഴുവൻ വിതറുക (ഉദാ. pH 5 ആണെങ്കിൽ ഒരു ചെടിക്ക് 150 ഗ്രാം). ജൂൺ–ജൂലൈയിലെ കനത്ത മഴ കഴിഞ്ഞ് ഓഗസ്റ്റിലോ സെപ്റ്റംബറിലോ pH വീണ്ടും നോക്കുക.',
      AppLang.en: 'First, give lime or dolomite in every farm. After a soil test, broadcast it over the whole field in April–May (e.g. pH 5: 150 g per plant). After the heavy June–July rain, check the pH again in August or September.',
    },
  ),
  GuideProblem(
    id: 'primary',
    category: GuideCategory.nutrient,
    items: [
      '20-20-0-13',
      '16-16-16',
      '15-15-15',
      '18-9-18',
      'DAP',
      '10-26-26',
      'MOP (Potash)',
      'Neem cake',
    ],
    name: {
      AppLang.ml: 'പ്രധാന മൂലകങ്ങൾ (NPK)',
      AppLang.ta: 'முதன்மை சத்துகள் (NPK)',
      AppLang.hi: 'मुख्य पोषक तत्व (NPK)',
      AppLang.en: 'Primary nutrients (NPK)',
    },
    notes: {
      AppLang.ml: 'ഒന്നാം വളം ജൂണിൽ, ഒരു ചെടിക്ക്: 20-20-0-13 200 ഗ്രാം + MOP 100 ഗ്രാം; അല്ലെങ്കിൽ 16-16-16 / 15-15-15 / 18-9-18 / 10-26-26 200 ഗ്രാം; അല്ലെങ്കിൽ DAP 200 ഗ്രാം + MOP 100 ഗ്രാം. ഇതിനൊപ്പം സൂക്ഷ്മ മൂലക മിശ്രിതം 50–100 ഗ്രാമും വേപ്പിൻപിണ്ണാക്ക് 250–500 ഗ്രാമും. സെപ്റ്റംബർ–ഒക്ടോബറിൽ വീണ്ടും.',
      AppLang.en: 'First dose in June, per plant: 20-20-0-13 200 g + MOP 100 g; or 16-16-16 / 15-15-15 / 18-9-18 / 10-26-26 200 g; or DAP 200 g + MOP 100 g. With it, micronutrient mix 50–100 g and neem cake 250–500 g. Repeat in September–October.',
    },
  ),
  GuideProblem(
    id: 'secondary',
    category: GuideCategory.nutrient,
    items: ['Calcium', 'Magnesium sulphate (MgSO4)', 'Sulphur'],
    name: {
      AppLang.ml: 'രണ്ടാംനിര മൂലകങ്ങൾ',
      AppLang.ta: 'இரண்டாம் நிலை சத்துகள்',
      AppLang.hi: 'द्वितीयक पोषक तत्व',
      AppLang.en: 'Secondary nutrients',
    },
    notes: {
      AppLang.ml: 'കാൽസ്യം, മഗ്നീഷ്യം സൾഫേറ്റ്, സൾഫർ: മൺസൂണിന് മുമ്പും മൺസൂണിന് ശേഷവും തോട്ടത്തിൽ വിതറുക.',
      AppLang.en: 'Calcium, magnesium sulphate and sulphur: broadcast in the field before and after the monsoon.',
    },
  ),
  GuideProblem(
    id: 'micro',
    category: GuideCategory.nutrient,
    items: ['Zinc', 'Boron', 'Molybdenum', 'Copper', 'Iron', 'Manganese'],
    name: {
      AppLang.ml: 'സൂക്ഷ്മ മൂലകങ്ങൾ',
      AppLang.ta: 'நுண்ணூட்டச் சத்துகள்',
      AppLang.hi: 'सूक्ष्म पोषक तत्व',
      AppLang.en: 'Micronutrients',
    },
    notes: {
      AppLang.ml:
          'മണ്ണ് പരിശോധനയ്ക്ക് ശേഷം മാത്രം. വളത്തിനൊപ്പമോ തനിയെയോ ഉപയോഗിക്കാം.',
      AppLang.en:
          'Only after a soil test. Use with the fertilizer or on its own.',
    },
  ),
];

/// What the planter applied before, asked before showing remedies so the
/// advice fits what was already done.
class TreatmentHistory {
  const TreatmentHistory({
    this.applied = const {},
    this.lastSpray,
    this.drumsPerRound,
  });

  static const options = [
    'nothing',
    'insecticide',
    'fungicide',
    'bordeaux',
    'fertilizer',
    'lime',
  ];
  static const sprayAges = ['under7', 'under20', 'over20'];

  final Set<String> applied;

  /// One of [sprayAges], or null when unknown or never.
  final String? lastSpray;
  final int? drumsPerRound;

  /// A plant-protection spray within the last 20 days.
  bool get sprayedRecently =>
      (lastSpray == 'under7' || lastSpray == 'under20') &&
      applied.any(
        (a) => a == 'insecticide' || a == 'fungicide' || a == 'bordeaux',
      );
}
