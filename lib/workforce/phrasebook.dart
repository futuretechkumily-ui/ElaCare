/// Ready-made farm instructions and worker replies in all four languages.
///
/// Using fixed, checked phrases instead of machine translation keeps the
/// meaning exact for safety-critical work like spraying. {block} is filled in.
library;

import '../l10n/strings.dart';

class Phrase {
  const Phrase(this.id, this.text, {this.icon = 'task'});
  final String id;
  final Map<AppLang, String> text;
  final String icon;

  String render(AppLang lang, {String block = ''}) =>
      (text[lang] ?? text[AppLang.en]!).replaceAll('{block}', block).trim();
}

const instructions = <Phrase>[
  Phrase('cut_rotten', {
    AppLang.ml: '{block}-ലെ അഴുകിയ തണ്ടുകൾ മുറിച്ചു മാറ്റുക.',
    AppLang.ta: '{block}-இல் அழுகிய தண்டுகளை வெட்டி அகற்றவும்.',
    AppLang.hi: '{block} में सड़े हुए तनों को काटकर हटाएँ।',
    AppLang.en: 'Cut and remove rotten stems in {block}.',
  }),
  Phrase('fertilize', {
    AppLang.ml: '{block}-ൽ വളം ഇടുക.',
    AppLang.ta: '{block}-இல் உரம் இடவும்.',
    AppLang.hi: '{block} में खाद डालें।',
    AppLang.en: 'Apply fertilizer in {block}.',
  }),
  Phrase('spray', {
    AppLang.ml: '{block}-ൽ മരുന്ന് തളിക്കുക. മാസ്കും കയ്യുറയും ധരിക്കുക.',
    AppLang.ta: '{block}-இல் மருந்து தெளிக்கவும். முகக்கவசம், கையுறை அணியவும்.',
    AppLang.hi: '{block} में दवा छिड़कें। मास्क और दस्ताने पहनें।',
    AppLang.en: 'Spray the medicine in {block}. Wear a mask and gloves.',
  }),
  Phrase('weed', {
    AppLang.ml: '{block}-ൽ ചെടികൾക്ക് ചുറ്റുമുള്ള കള പറിക്കുക.',
    AppLang.ta: '{block}-இல் செடிகளைச் சுற்றி களை எடுக்கவும்.',
    AppLang.hi: '{block} में पौधों के चारों ओर खरपतवार निकालें।',
    AppLang.en: 'Remove weeds around the plants in {block}.',
  }),
  Phrase('harvest', {
    AppLang.ml: '{block}-ൽ പഴുത്ത കായകൾ പറിക്കുക.',
    AppLang.ta: '{block}-இல் பழுத்த காய்களைப் பறிக்கவும்.',
    AppLang.hi: '{block} में पकी हुई फलियाँ तोड़ें।',
    AppLang.en: 'Harvest the ripe capsules in {block}.',
  }),
  Phrase('irrigate', {
    AppLang.ml: '{block}-ൽ ചെടികൾക്ക് വെള്ളം ഒഴിക്കുക.',
    AppLang.ta: '{block}-இல் செடிகளுக்கு நீர் பாய்ச்சவும்.',
    AppLang.hi: '{block} में पौधों को पानी दें।',
    AppLang.en: 'Water the plants in {block}.',
  }),
  Phrase('mulch', {
    AppLang.ml: '{block}-ൽ ചെടികൾക്ക് ചുറ്റും പുതയിടുക.',
    AppLang.ta: '{block}-இல் செடிகளைச் சுற்றி மூடாக்கு இடவும்.',
    AppLang.hi: '{block} में पौधों के चारों ओर मल्च बिछाएँ।',
    AppLang.en: 'Spread mulch around the plants in {block}.',
  }),
  Phrase('shade', {
    AppLang.ml: '{block}-ലെ തണൽമരങ്ങളുടെ ശിഖരങ്ങൾ മുറിക്കുക.',
    AppLang.ta: '{block}-இல் நிழல் மரக் கிளைகளை வெட்டவும்.',
    AppLang.hi: '{block} में छायादार पेड़ों की डालियाँ छाँटें।',
    AppLang.en: 'Trim the shade tree branches in {block}.',
  }),
  Phrase('dryer', {
    AppLang.ml: 'പറിച്ച ഏലം ഡ്രയറിൽ ഇടുക.',
    AppLang.ta: 'பறித்த ஏலக்காயை உலர்த்தியில் போடவும்.',
    AppLang.hi: 'तोड़ी हुई इलायची ड्रायर में डालें।',
    AppLang.en: 'Load the harvested cardamom into the dryer.',
  }),
];

const deadlines = <Phrase>[
  Phrase('noon', {
    AppLang.ml: 'ഉച്ചയ്ക്ക് മുമ്പ് തീർക്കണം.',
    AppLang.ta: 'மதியத்துக்கு முன் முடிக்கவும்.',
    AppLang.hi: 'दोपहर से पहले पूरा करें।',
    AppLang.en: 'Finish before noon.',
  }),
  Phrase('evening', {
    AppLang.ml: 'വൈകുന്നേരത്തിന് മുമ്പ് തീർക്കണം.',
    AppLang.ta: 'மாலைக்குள் முடிக்கவும்.',
    AppLang.hi: 'शाम तक पूरा करें।',
    AppLang.en: 'Finish by evening.',
  }),
  Phrase('tomorrow', {
    AppLang.ml: 'നാളെ ചെയ്യുക.',
    AppLang.ta: 'நாளை செய்யவும்.',
    AppLang.hi: 'कल करें।',
    AppLang.en: 'Do it tomorrow.',
  }),
];

const replies = <Phrase>[
  Phrase('done', {
    AppLang.ml: 'ജോലി കഴിഞ്ഞു.',
    AppLang.ta: 'வேலை முடிந்தது.',
    AppLang.hi: 'काम हो गया।',
    AppLang.en: 'Work is done.',
  }),
  Phrase('started', {
    AppLang.ml: 'ജോലി തുടങ്ങി.',
    AppLang.ta: 'வேலை தொடங்கியது.',
    AppLang.hi: 'काम शुरू कर दिया।',
    AppLang.en: 'Started the work.',
  }),
  Phrase('need_medicine', {
    AppLang.ml: 'മരുന്ന് വേണം.',
    AppLang.ta: 'மருந்து தேவை.',
    AppLang.hi: 'दवा चाहिए।',
    AppLang.en: 'Medicine is needed.',
  }),
  Phrase('need_tools', {
    AppLang.ml: 'പണിയായുധങ്ങൾ വേണം.',
    AppLang.ta: 'கருவிகள் தேவை.',
    AppLang.hi: 'औज़ार चाहिए।',
    AppLang.en: 'Tools are needed.',
  }),
  Phrase('late', {
    AppLang.ml: 'വൈകും, വൈകുന്നേരം തീർക്കാം.',
    AppLang.ta: 'தாமதமாகும், மாலைக்குள் முடிப்போம்.',
    AppLang.hi: 'देर होगी, शाम तक पूरा करेंगे।',
    AppLang.en: 'Will be late, will finish by evening.',
  }),
  Phrase('problem', {
    AppLang.ml: 'ഒരു പ്രശ്നമുണ്ട്, ദയവായി വരിക.',
    AppLang.ta: 'ஒரு பிரச்சனை உள்ளது, தயவுசெய்து வாருங்கள்.',
    AppLang.hi: 'एक समस्या है, कृपया आइए।',
    AppLang.en: 'There is a problem, please come.',
  }),
];

/// Builds the message in all four languages.
Map<AppLang, String> composeInstruction(
  Phrase instruction, {
  String block = '',
  Phrase? deadline,
}) => {
  for (final l in AppLang.values)
    l: [
      instruction.render(l, block: block),
      if (deadline != null) deadline.render(l),
    ].join(' '),
};

Map<AppLang, String> composeReply(Phrase reply) => {
  for (final l in AppLang.values) l: reply.render(l),
};
