/// Problem-wise remedy guide for cardamom ("Farm Manager").
///
/// Content comes from an agri expert's handwritten notes (14-12-2026) that
/// Jinu shared. Blanks in those notes are left as [RemedyOption.partnersPending]
/// or empty [GuideProblem.remedies] until the expert's audio transcripts are
/// added. Many of these mixes have no CIB&RC label claim for cardamom, so the
/// app shows everything as a DRAFT for agronomist review. No doses yet.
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
class RemedyOption {
  const RemedyOption(
    this.main, {
    this.partners = const [],
    this.partnersPending = false,
    this.dose,
    this.doses = const {},
  });
  final String main;
  final List<String> partners;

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
  });
  final String id;
  final GuideCategory category;
  final Map<AppLang, String> name;

  /// Sub-heading inside a category, e.g. 'guide.grp.soil' for soil pests.
  final String? group;
  final List<RemedyOption> remedies;

  /// For nutrients: the elements or products in this group.
  final List<String> items;

  /// Nothing filled in yet beyond the name.
  bool get pending =>
      remedies.isEmpty && items.isEmpty ||
      remedies.any((r) => r.partnersPending);
}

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
  GuideProblem(
    id: 'thrips',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'ത്രിപ്സ് (ഇലപ്പേൻ)',
      AppLang.ta: 'த்ரிப்ஸ் (இலைப்பேன்)',
      AppLang.hi: 'थ्रिप्स',
      AppLang.en: 'Thrips',
    },
  ),
  GuideProblem(
    id: 'scales',
    category: GuideCategory.insect,
    name: {
      AppLang.ml: 'ശൽക്കകീടം (സ്കെയിൽ)',
      AppLang.ta: 'செதில் பூச்சி',
      AppLang.hi: 'स्केल कीट',
      AppLang.en: 'Scale insects',
    },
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
    name: {
      AppLang.ml: 'നീരൂറ്റുന്ന മറ്റു കീടങ്ങൾ',
      AppLang.ta: 'சாறு உறிஞ்சும் பிற பூச்சிகள்',
      AppLang.hi: 'अन्य रस चूसक कीट',
      AppLang.en: 'Other sucking pests',
    },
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
  ),
  GuideProblem(
    id: 'phytophthora',
    category: GuideCategory.fungus,
    name: {
      AppLang.ml: 'ഫൈറ്റോഫ്തോറ',
      AppLang.ta: 'பைட்டோப்தோரா',
      AppLang.hi: 'फाइटोफ्थोरा',
      AppLang.en: 'Phytophthora',
    },
  ),
  GuideProblem(
    id: 'pythium',
    category: GuideCategory.fungus,
    name: {
      AppLang.ml: 'പിത്തിയം',
      AppLang.ta: 'பித்தியம்',
      AppLang.hi: 'पिथियम',
      AppLang.en: 'Pythium',
    },
  ),
  GuideProblem(
    id: 'rhizoctonia',
    category: GuideCategory.fungus,
    name: {
      AppLang.ml: 'റൈസോക്ടോണിയ',
      AppLang.ta: 'ரைசோக்டோனியா',
      AppLang.hi: 'राइज़ोक्टोनिया',
      AppLang.en: 'Rhizoctonia',
    },
  ),
  // ---- Nutrients ----
  GuideProblem(
    id: 'primary',
    category: GuideCategory.nutrient,
    items: ['Nitrogen (N)', 'Phosphorus (P)', 'Potassium (K)'],
    name: {
      AppLang.ml: 'പ്രധാന മൂലകങ്ങൾ (NPK)',
      AppLang.ta: 'முதன்மை சத்துகள் (NPK)',
      AppLang.hi: 'मुख्य पोषक तत्व (NPK)',
      AppLang.en: 'Primary nutrients (NPK)',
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
  ),
  GuideProblem(
    id: 'micro',
    category: GuideCategory.nutrient,
    items: ['Zinc', 'Boron', 'Molybdenum', 'Copper'],
    name: {
      AppLang.ml: 'സൂക്ഷ്മ മൂലകങ്ങൾ',
      AppLang.ta: 'நுண்ணூட்டச் சத்துகள்',
      AppLang.hi: 'सूक्ष्म पोषक तत्व',
      AppLang.en: 'Micronutrients',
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
