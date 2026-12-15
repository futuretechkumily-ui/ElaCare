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

/// One way to treat a problem: a main active chemical, mixed with
/// [partners] (one of them when there are several).
class RemedyOption {
  const RemedyOption(
    this.main, {
    this.partners = const [],
    this.partnersPending = false,
    this.dose,
  });
  final String main;
  final List<String> partners;

  /// The expert left the partner list blank; to be filled in.
  final bool partnersPending;

  /// e.g. "100 ml / 200 L". Null until the expert confirms it.
  final String? dose;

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

List<GuideProblem> problemsIn(GuideCategory c) =>
    [for (final p in guideProblems) if (p.category == c) p];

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
    // Expert notes page 1: six options.
    remedies: [
      RemedyOption(
        'Chlorantraniliprole 18.5% SC',
        partners: ['Imidacloprid 70% WG', 'Thiamethoxam', 'Acetamiprid'],
      ),
      RemedyOption(
        'Cyclaniliprole 10%',
        partners: ['Imidacloprid', 'Acetamiprid', 'Thiamethoxam'],
      ),
      RemedyOption('Fipronil', partners: ['Chlorantraniliprole']),
      RemedyOption('Lambda-cyhalothrin', partnersPending: true),
      RemedyOption('Pyriproxyfen', partners: ['Bifenthrin']),
      RemedyOption('Cyantraniliprole', partnersPending: true),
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
