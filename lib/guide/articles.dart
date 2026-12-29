/// Longer expert write-ups that Jinu shared (2026-12-19), shown in Crop
/// Doctor under "Expert articles". Malayalam is the expert's own text
/// (lightly edited); English is a translation. Tamil and Hindi fall back to
/// English until translated. DRAFT: for agronomist review.
///
/// Body format: paragraphs split by a blank line; a line starting with "## "
/// is a heading and one starting with "• " is a bullet.
library;

import '../l10n/strings.dart';

class ExpertArticle {
  const ExpertArticle({
    required this.id,
    required this.title,
    required this.body,
  });
  final String id;
  final Map<AppLang, String> title;
  final Map<AppLang, String> body;
}

const expertArticles = <ExpertArticle>[
  ExpertArticle(
    id: 'rain_rot',
    title: {
      AppLang.ml: 'മഴക്കാലത്ത് അഴുകലും തട്ടമറിച്ചിലും',
      AppLang.ta: 'மழைக்காலத்தில் அழுகல் மற்றும் கொத்து அழுகல்',
      AppLang.hi: 'बारिश में सड़न और गुच्छा सड़न',
      AppLang.en: 'Rot and clump rot in the rainy season',
    },
    body: {
      AppLang.ml: '''ആദ്യമായി എല്ലാ തോട്ടങ്ങളിലും ഡോളമൈറ്റ് അല്ലെങ്കിൽ കുമ്മായം ഇട്ടുകൊടുക്കാൻ ശ്രദ്ധിക്കണം.

## മഴ കാരണം മരുന്നടിക്കാൻ പറ്റാത്തപ്പോൾ (തൂളാൻ)
• നീറ്റിയ കുമ്മായം 10 കിലോ + COC 1 കിലോ + മെറ്റാലാക്സിൽ 200 ഗ്രാം
• അല്ലെങ്കിൽ: നീറ്റിയ കുമ്മായം 10 കിലോ + COC 1 കിലോ + മെറ്റാലാക്സിൽ 100 ഗ്രാം
മൂന്നും നന്നായി തിരുമ്മി യോജിപ്പിക്കുക. ചെടിയുടെ ഉള്ളിലും ചുറ്റിനും നിശ്ചിത അകലത്തിൽ നന്നായി തൂളിക്കൊടുക്കുക.

## മരുന്നടിക്കാൻ അവസരം കിട്ടുന്നവർക്ക് (200 ലിറ്റർ)
• COC 300 ഗ്രാം + മോൺസെറിൻ (പെൻസിക്യുറോൺ) 300 ml + ഒരു പശ. ചെറിയ തെളിവ് നോക്കി സെമി ഡ്രഞ്ച് ചെയ്യുക.
• അല്ലെങ്കിൽ: COC 300 ഗ്രാം + മാങ്കോസെബ് 250 ഗ്രാം + സൈമോക്സാനിൽ 100 ഗ്രാം. മരുന്നടിക്കുകയും ചുവട്ടിൽ ഒഴിക്കുകയും ചെയ്യുക.

## കൊത്തഴുകൽ ഉള്ളിടത്ത് (മരുന്നടിക്കുകയും ഒഴിക്കുകയും വേണം)
• തൈഫ്ലൂസാമൈഡ് 150 ml + സൈമോക്സാനിൽ 100 ഗ്രാം / 200 ലിറ്റർ
• അല്ലെങ്കിൽ: കോസൈഡ് 2000 (കോപ്പർ ഹൈഡ്രോക്സൈഡ്) 300 ഗ്രാം + മെറ്റാലാക്സിൽ 100 ഗ്രാം / 200 ലിറ്റർ, ചുവട് ഉൾപ്പെടെ നന്നായി മരുന്നടിക്കുക. (കോസൈഡിന് 2000, 5000 എന്ന് രണ്ട് ഗ്രേഡ് ഉണ്ട്.)

## ഓർമിക്കുക
കുമിൾ മരുന്നിനൊപ്പം ഇടവിട്ട് ബാക്ടീരിയ മരുന്നും നൽകാൻ പ്രത്യേകം ശ്രമിക്കുക. ബാക്ടീരിയകൾ കുമിളിന്റെ വാഹകരാണ്; അവയെ നിയന്ത്രിച്ച് നിർത്തുക.''',
      AppLang.en: '''First, make sure every farm gets dolomite or lime.

## When rain stops spraying (dusting)
• Slaked lime 10 kg + COC 1 kg + metalaxyl 200 g
• Or: slaked lime 10 kg + COC 1 kg + metalaxyl 100 g
Rub all three together until evenly mixed. Dust well inside each clump and around it.

## If you get a dry spell to spray (per 200 L)
• COC 300 g + Monceren (pencycuron) 300 ml + a sticker. Pick a short dry spell and semi-drench.
• Or: COC 300 g + mancozeb 250 g + cymoxanil 100 g. Spray and pour at the base.

## Where clumps are rotting (spray and drench, both)
• Thifluzamide 150 ml + cymoxanil 100 g / 200 L
• Or: Kocide 2000 (copper hydroxide) 300 g + metalaxyl 100 g / 200 L, sprayed well including the base. (Kocide comes in two grades, 2000 and 5000.)

## Remember
Alternate a bactericide with the fungicide rounds. Bacteria carry the fungus, so keep them under control.''',
    },
  ),
  ExpertArticle(
    id: 'fungicide_types',
    title: {
      AppLang.ml: 'കുമിൾനാശിനികൾ: തരങ്ങളും പ്രവർത്തന രീതിയും',
      AppLang.ta: 'பூஞ்சைக் கொல்லிகள்: வகைகள்',
      AppLang.hi: 'फफूंदनाशक: प्रकार और काम करने का तरीका',
      AppLang.en: 'Fungicides: types and how they work',
    },
    body: {
      AppLang.ml: '''ഫ്യൂസേറിയം വന്നാൽ തട്ട മഞ്ഞ നിറമാകും, ഇലപ്പോളകൾ പൊളിയും, ചിമ്പ് ഒടിഞ്ഞ് തട്ട മറിയും. പല കുമിൾനാശിനികളും ഫലപ്രദമാണെങ്കിലും പലർക്കും ഫലം കിട്ടാത്തത് ഓരോന്നിന്റെയും ഉപയോഗ രീതി വേറെയായതുകൊണ്ടാണ്.

## ചെടിയിൽ എങ്ങനെ എത്തുന്നു
• കോൺടാക്ട്: ചെടിയുടെ പുറത്ത് ഒരു ആവരണമായി നിന്ന് കുമിൾ ബീജങ്ങൾ മുളയ്ക്കുന്നതും ഉള്ളിൽ കടക്കുന്നതും തടയുന്നു. ഉദാ: മാങ്കോസെബ്, ചെമ്പ് സംയുക്തങ്ങൾ, സൾഫർ, ക്ലോറോത്തലോണിൽ.
• സിസ്റ്റമിക്: വേര്, തണ്ട്, ഇല വഴി ഉള്ളിലേക്ക് വലിച്ചെടുത്ത് ചെടിയുടെ ഉള്ളിലൂടെ പുതിയ വളർച്ചയിൽ വരെ എത്തുന്നു. ഉദാ: പ്രൊപികോണസോൾ, ടെബുകോണസോൾ, മെറ്റാലാക്സിൽ, അസോക്സിസ്ട്രോബിൻ.
• ട്രാൻസ്‌ലാമിനാർ: ഇലയ്ക്കുള്ളിൽ കടന്ന് മരുന്നടിച്ച വശത്തുനിന്ന് മറുവശത്തേക്ക് എത്തുന്നു, ചെടി മുഴുവൻ നീങ്ങില്ല. ഉദാ: ട്രൈഫ്ലോക്സിസ്ട്രോബിൻ, ഫ്ലൂട്രിയാഫോൾ.

## എപ്പോൾ ഉപയോഗിക്കുന്നു
• പ്രതിരോധം (Preventive): അണുബാധ വരുന്നതിന് മുമ്പ്, ബീജങ്ങൾ പടരുന്നത് തടയാൻ.
• രോഗശമനം (Curative): കുമിൾ ചെടിക്കുള്ളിൽ കടന്ന ഉടൻ.
• നിർമാർജനം (Eradicant): ഉള്ള അണുബാധ ഇല്ലാതാക്കാൻ അല്ലെങ്കിൽ ബീജ ഉത്പാദനം നിർത്താൻ. (ചിലത് കുമിളിനെ കൊല്ലാതെ വളർച്ച താൽക്കാലികമായി നിർത്തുക മാത്രം ചെയ്യും.)

## FRAC ഗ്രൂപ്പുകൾ (പ്രവർത്തന രീതി)
• ഗ്രൂപ്പ് M (മൾട്ടി-സൈറ്റ്): ഒരേ സമയം പല എൻസൈമുകളെ ബാധിക്കുന്നു. ഉദാ: മാങ്കോസെബ്. പ്രതിരോധശേഷി വരാനുള്ള സാധ്യത കുറവ്.
• ഗ്രൂപ്പ് 7 (SDHI), ഗ്രൂപ്പ് 11 (QoI): കുമിളിന്റെ ഊർജ്ജ ഉത്പാദനം തടയുന്നു. ഉദാ: ബോസ്കാലിഡ്, അസോക്സിസ്ട്രോബിൻ.
• ഗ്രൂപ്പ് 3 (DMI): കുമിളിന്റെ കോശസ്തരം ഉണ്ടാകുന്നത് തടയുന്നു. ഉദാ: ടെബുകോണസോൾ, പ്രൊപികോണസോൾ, ഡൈഫെനോകോണസോൾ.
• ഗ്രൂപ്പ് 1: കോശവിഭജനം തടയുന്നു. ഉദാ: തയോഫാനേറ്റ്-മീഥൈൽ, തയാബെൻഡാസോൾ.
• ഗ്രൂപ്പ് 4: ഫൈറ്റോഫ്തോറ പോലുള്ളവയ്ക്കെതിരെ. ഉദാ: മെറ്റാലാക്സിൽ / മെഫെനോക്സാം.
• ഗ്രൂപ്പ് 2, 9: ഉദാ: ഐപ്രോഡിയോൺ, സൈപ്രോഡിനിൽ.

## പ്രധാനം
ഒരേ ഗ്രൂപ്പ് ആവർത്തിക്കാതെ വ്യത്യസ്ത FRAC ഗ്രൂപ്പുകൾ മാറി മാറി ഉപയോഗിക്കുക. അപ്പോൾ മരുന്നിനെ ചെറുക്കുന്ന കുമിൾ ഉണ്ടാകില്ല. കുമിൾനാശിനി വാങ്ങുമ്പോൾ എന്തിനുള്ളതാണെന്ന് മനസ്സിലാക്കി വാങ്ങുക.''',
      AppLang.en: '''With Fusarium the clumps turn yellow, leaf sheaths peel, tillers break and clumps fall over. Many fungicides work, yet many farmers see no result, because each fungicide has to be used in its own way.

## How it reaches the plant
• Contact: stays on the surface as a coating and stops spores from germinating or entering. E.g. mancozeb, copper compounds, sulphur, chlorothalonil.
• Systemic: taken up by roots, stems or leaves and carried inside the plant, sometimes up to new growth. E.g. propiconazole, tebuconazole, metalaxyl, azoxystrobin.
• Translaminar: enters the leaf and moves from the sprayed side to the other side, but not through the whole plant. E.g. trifloxystrobin, flutriafol.

## When it is used
• Preventive: before infection, to stop spores spreading.
• Curative: right after the fungus has entered the plant.
• Eradicant: to clear an existing infection or stop spore production. (Some only pause growth instead of killing the fungus.)

## FRAC groups (mode of action)
• Group M (multi-site): hits many enzymes at once. E.g. mancozeb. Low risk of resistance.
• Group 7 (SDHI) and 11 (QoI): block the fungus's energy production. E.g. boscalid, azoxystrobin.
• Group 3 (DMI): block the building of the fungal cell membrane. E.g. tebuconazole, propiconazole, difenoconazole.
• Group 1: block cell division. E.g. thiophanate-methyl, thiabendazole.
• Group 4: against Phytophthora-type water moulds. E.g. metalaxyl / mefenoxam.
• Groups 2 and 9: e.g. iprodione, cyprodinil.

## Key point
Rotate between FRAC groups instead of repeating one, so the fungus does not become resistant. Know what a fungicide is for before you buy it.''',
    },
  ),
  ExpertArticle(
    id: 'planting_to_harvest',
    title: {
      AppLang.ml: 'നടീൽ മുതൽ ഏലക്ക പറിക്കൽ വരെ: 8 ഘട്ടങ്ങൾ',
      AppLang.ta: 'நடவு முதல் அறுவடை வரை: 8 நிலைகள்',
      AppLang.hi: 'रोपाई से तुड़ाई तक: 8 चरण',
      AppLang.en: 'From planting to harvest: 8 stages',
    },
    body: {
      AppLang.ml: '''## ഘട്ടം 1: തൈ തിരഞ്ഞെടുക്കൽ
രോഗമില്ലാത്ത, ആരോഗ്യമുള്ള ചെടിയിൽ നിന്ന് വേർതിരിച്ച തട്ട മാത്രം നടുക. ഞള്ളാനി, ഗ്രീൻ ഗോൾഡ്, തിരുതാളി, നൈൻ ബോൾഡ്, കണിപ്പറമ്പൻ തുടങ്ങി പല ഇനങ്ങളുണ്ട്; നിങ്ങളുടെ പ്രദേശത്തിന് ചേർന്നതും നല്ല വിളവുള്ളതും തിരഞ്ഞെടുക്കുക. ഒരു തട്ടയ്ക്ക് 2 ചെറിയ ചിമ്പും നല്ല വേരും ഉണ്ടെന്ന് ഉറപ്പാക്കുക.

## ഘട്ടം 2: സ്ഥലം ഒരുക്കൽ (മെയ്)
തണുപ്പ്, ഈർപ്പം, നല്ല മണ്ണ്. നേരിട്ട് വെയിലടിക്കാത്ത, ഏകദേശം 50% തണലുള്ള സ്ഥലം. വെള്ളം കെട്ടിനിൽക്കരുത്.

## ഘട്ടം 3: കുഴിയെടുത്ത് നടീൽ (ജൂൺ, മഴയുടെ തുടക്കം)
• 1.5 അടി താഴ്ച × 1.5 അടി വീതി × 1.5 അടി നീളം. വണ്ടിയെത്തുന്നിടത്ത് JCB കൊണ്ട് കിളച്ചിടുന്നത് നല്ലതാണ്.
• മേൽമണ്ണ് തറനിരപ്പിൽ കൂനയായി (ഇഡ്ഡലി ആകൃതിയിൽ) കൂട്ടുക.
• തൈയുടെ മുട്ട് (റൈസോം) മണ്ണിന് മുകളിൽ കാണുന്ന വിധം നടുക. ആഴത്തിൽ മൂടിയാൽ ചെടി വളരില്ല.
• കരിയില കൊണ്ട് പുതയിടുക, ഒരു കമ്പ് താങ്ങ് കൊടുക്കുക.

## ഘട്ടം 4: ആദ്യ 6 മാസം
• മഴയില്ലെങ്കിൽ ഇടയ്ക്ക് നേരിയ നന. വെള്ളം കെട്ടരുത്.
• ആദ്യ ഒരു മാസം വളം കൊടുക്കരുത്; വേര് പിടിച്ചശേഷം വളം.
• കള പിഴുതു മാറ്റുക, പക്ഷേ ചുവട് ഇളക്കരുത്.

## ഘട്ടം 5: 2 മുതൽ 12 മാസം വരെ (ചിമ്പ് അടിപ്പിക്കൽ)
• 10 മാസം വരെ വരുന്ന ശരം ചെത്തിക്കളയുന്നത് നല്ലത്.
• ഓരോ 2 മാസത്തിലും: ചാണകപ്പൊടി + വേപ്പിൻപിണ്ണാക്ക് + എല്ലുപൊടി + NPK വളം ചുവട്ടിൽ ഇടുക, അല്ലെങ്കിൽ കലക്കി ഒഴിക്കുക.
• ഉണങ്ങിയതും രോഗം വന്നതുമായ ഇലകളും പഴയ തട്ടയും മുറിച്ചു മാറ്റുക. വേനലിൽ നന മുടക്കരുത്.
• 3 മുതൽ 5 മാസത്തിനുള്ളിൽ ചുവട് ചേർക്കാതെ നന്നായി കിളയ്ക്കുക.

## ഘട്ടം 6: 10-ാം മാസം മുതൽ (ശരം ചെത്തരുത്)
• പൂവിടാൻ ഫോളിയാർ വളങ്ങൾ അടിക്കാം.
• ചുവട് തുറക്കൽ: ചെടിക്കുള്ളിലെ ചപ്പും പുതയും മാറ്റി ശരങ്ങൾക്ക് വെളിച്ചം കിട്ടണം; അപ്പോഴാണ് പൂവിടുന്നത്.
• തണൽ നിയന്ത്രണം: അധിക കൊമ്പുകൾ വെട്ടി ഏകദേശം 50% വെളിച്ചം.
• കുമ്മായം / ഡോളമൈറ്റ്: വർഷത്തിൽ ഒരിക്കൽ ഒരു ചെടിക്ക് 250–350 ഗ്രാം (മണ്ണിന്റെ പുളി മാറും).

## ഘട്ടം 7: പൂവും കായും
• തേനീച്ചയെ കൊല്ലരുത്; പരാഗണം നടന്നില്ലെങ്കിൽ കായ് കൊഴിയും.
• വെള്ളം കൃത്യമായി കൊടുക്കുക. പൂവിട്ടശേഷം ചുവട്ടിൽ മണ്ണിടരുത്.
• കായ് പിടിക്കാനുള്ള വളങ്ങൾ ഈ സമയത്ത് കൊടുക്കാം.

## ഘട്ടം 8: ഏലക്ക പറിക്കൽ (18 മാസം മുതൽ)
• പൂവിട്ട് 3–4 മാസം കൊണ്ട് കായ് പാകമാകും.
• ഇളംപച്ച മാറി കടുംപച്ചയാകുമ്പോൾ പറിക്കുക. മഞ്ഞിച്ച് പഴുക്കാൻ വിടരുത്, പൊട്ടിപ്പോകും.
• ഡ്രയറിൽ ഉണക്കിയ ഏലക്ക തണുപ്പടിക്കാതെ പ്ലാസ്റ്റിക് കവറിട്ട ചാക്കുകളിൽ സൂക്ഷിക്കുക.
ഒരു ഏക്കറിൽ നിന്ന് ശരാശരി 400 കിലോ മുതൽ ഉണക്ക ഏലക്ക കിട്ടാം; കാലാവസ്ഥയും പ്രദേശവും അനുസരിച്ച് മാറും.''',
      AppLang.en: '''## Stage 1: Choosing planting material
Plant only clumps split from healthy, disease-free plants. There are many varieties (Njallani, Green Gold, Thiruthali, Nine Bold, Kanipparamban and more); pick one that suits your area and yields well. Each clump should have 2 small tillers and good roots.

## Stage 2: Preparing the land (May)
Cool, moist, good soil. A spot with no direct sun and about 50% shade. No standing water.

## Stage 3: Pits and planting (June, start of rain)
• Pits 1.5 ft deep × 1.5 ft wide × 1.5 ft long. Where a vehicle can reach, digging with a JCB works well.
• Heap the topsoil at ground level in a mound (idli shape).
• Plant so the rhizome stays visible above the soil. Buried deep, the plant will not grow.
• Mulch with dry leaves and give a stick for support.

## Stage 4: First 6 months
• Light watering now and then if there is no rain. No standing water.
• No fertilizer in the first month; feed once roots have taken.
• Pull weeds, but do not disturb the base.

## Stage 5: Months 2 to 12 (building tillers)
• Cut off panicles that come before month 10.
• Every 2 months: cow dung powder + neem cake + bone meal + NPK at the base, or dissolved and poured.
• Remove dry and diseased leaves and old tillers. Do not stop watering in summer.
• Between months 3 and 5, dig the soil well without touching the base.

## Stage 6: From month 10 (do not cut panicles)
• Foliar feeds can be sprayed for flowering.
• Open the base: clear litter and mulch inside the clump so panicles get light; that is when they flower.
• Shade control: cut extra branches to get about 50% light.
• Lime or dolomite once a year, 250–350 g per plant, to correct soil acidity.

## Stage 7: Flowers and capsules
• Do not kill bees: without pollination capsules drop.
• Water regularly. After flowering, do not heap soil at the base.
• Feeds for capsule set can be given now.

## Stage 8: Harvest (from month 18)
• Capsules mature 3–4 months after flowering.
• Pick when the light green turns dark green. Do not let them turn yellow and ripe; they split.
• Store dried cardamom in sacks lined with plastic, away from cold and damp.
An acre gives on average 400 kg or more of dry cardamom, varying with weather and area.''',
    },
  ),
  ExpertArticle(
    id: 'pseudomonas',
    title: {
      AppLang.ml: 'സ്യൂഡോമോണസ്: ഏല കർഷകർക്ക് ഒരു ഗൈഡ്',
      AppLang.ta: 'சூடோமோனாஸ்: ஏல விவசாயிகளுக்கான வழிகாட்டி',
      AppLang.hi: 'स्यूडोमोनास: इलायची किसानों के लिए गाइड',
      AppLang.en: 'Pseudomonas: a guide for cardamom growers',
    },
    body: {
      AppLang.ml: '''സ്യൂഡോമോണസ് ഫ്ലൂറസെൻസ് മണ്ണിലും വേരുപടലത്തിലും സ്വാഭാവികമായി ജീവിക്കുന്ന ഒരു മിത്ര ബാക്ടീരിയയാണ് (PGPR). ചെടിയുടെ വളർച്ച കൂട്ടുകയും വേരിനെ നശിപ്പിക്കുന്ന കുമിളുകളെയും ബാക്ടീരിയകളെയും ജൈവികമായി ചെറുക്കുകയും ചെയ്യുന്നു.

## ഏലത്തിൽ ഗുണങ്ങൾ
• അഴുകൽ (ഫൈറ്റോഫ്തോറ), വേരുചീയൽ/തട്ടചീയൽ (പിത്തിയം, റൈസോക്ടോണിയ), ഫ്യൂസേറിയം എന്നിവ തടയാൻ സഹായിക്കുന്നു.
• മണ്ണിലെ ഇരുമ്പ് പിടിച്ചെടുത്ത് (സിഡറോഫോർ) രോഗകാരി കുമിളുകളെ പട്ടിണിയിലാക്കുന്നു.
• വളർച്ചാ ഹോർമോണുകൾ ഉണ്ടാക്കി വേരിന്റെ എണ്ണവും നീളവും കൂട്ടുന്നു; ചിനപ്പുകൾ കരുത്തോടെ വരും.
• മണ്ണിൽ കട്ടപിടിച്ച ഫോസ്ഫറസ് ചെടിക്ക് കിട്ടുന്ന രൂപത്തിലാക്കുന്നു.
• ചെടിയുടെ സ്വാഭാവിക പ്രതിരോധ ശേഷി (ISR) കൂട്ടുന്നു.

## തോട്ടത്തിൽ ഉണ്ടാക്കുമ്പോൾ
ഡ്രമ്മിൽ ഉണ്ടാക്കുമ്പോൾ മറ്റു കുമിളുകൾ കയറാൻ സാധ്യത കൂടുതലാണ്. അത് തടയാൻ:
• ശർക്കര ലായനിക്കും കടലമാവ്/കഞ്ഞിവെള്ളത്തിനും ഉപയോഗിക്കുന്ന വെള്ളം തിളപ്പിച്ച് ആറ്റിയതാകണം.
• ഡ്രം ബ്ലീച്ചിംഗ് പൗഡർ ലായനിയിൽ കഴുകി വെയിലത്ത് ഉണക്കുക.
• അക്വേറിയം എയറേറ്റർ കൊണ്ട് വായു കടത്തിവിടുക; അടച്ചുവെച്ചാൽ വിഷ ബാക്ടീരിയ വളരും.
• ഡ്രമ്മിന്റെ വായ വൃത്തിയുള്ള കോട്ടൺ തുണി പലമടക്കാക്കി കെട്ടുക (പ്ലാസ്റ്റിക് കൊണ്ട് അടയ്ക്കരുത്).
കറുപ്പോ പച്ചയോ പൂപ്പലോ ചീഞ്ഞ ദുർഗന്ധമോ വന്നാൽ കൾച്ചർ നശിച്ചു. നല്ല കൾച്ചറിന് നേരിയ പുളിമണവും ഇളം മഞ്ഞ-പച്ച നിറവുമാണ്.

## രാസമരുന്നുമായി ചേർക്കരുത്
• COC, ബോർഡോ മിശ്രിതം തുടങ്ങിയ ചെമ്പ് മരുന്നുകൾ സ്യൂഡോമോണസിനെ ഉടനെ കൊല്ലും. സാഫ്, കാർബെൻഡാസിം പോലുള്ള സിസ്റ്റമിക് കുമിൾനാശിനികളും ദോഷം ചെയ്യും.
• കോൺഫിഡോർ, പ്രൊഫെനോഫോസ് പോലുള്ള കീടനാശിനികളും ബാക്ടീരിയയെ നിർവീര്യമാക്കും.
• സുവർണ്ണ നിയമം: സ്യൂഡോമോണസ് എപ്പോഴും തനിയെ. രാസപ്രയോഗത്തിന് ശേഷം കുറഞ്ഞത് 15 ദിവസം കഴിഞ്ഞേ ഒഴിക്കാവൂ; തിരിച്ചും.
• ട്രൈക്കോഡെർമയുമായി ഒരേ ലായനിയിൽ കലർത്തരുത്; ഒരാഴ്ച ഇടവിട്ട് വെവ്വേറെ.

## അളവും രീതിയും
• ചുവട്ടിൽ ഒഴിക്കാൻ: ലിറ്ററിന് 20 ഗ്രാം (പൊടി) അല്ലെങ്കിൽ 10 ml (ദ്രാവകം). ചുവട്ടിലെ ഉണങ്ങിയ ഇല മാറ്റി മണ്ണിലേക്ക് ഒഴിക്കുക.
• ഇലയിൽ അടിക്കാൻ: ലിറ്ററിന് 10 ഗ്രാം അല്ലെങ്കിൽ 5 ml. തുണിയിൽ അരിച്ച് ഇലയുടെ ഇരുവശത്തും.
• പുതിയ തൈ നടുംമുമ്പ്: ലിറ്ററിന് 20 ഗ്രാം ലായനിയിൽ വേര് 20 മിനിറ്റ് മുക്കിവെക്കുക.

## ശ്രദ്ധിക്കുക
• മണ്ണിൽ നല്ല നനവുള്ളപ്പോൾ മാത്രം (കാലവർഷാരംഭം, തുലാവർഷം). ഉണങ്ങിയ മണ്ണിൽ ബാക്ടീരിയ ചാകും.
• കടുത്ത വെയിലത്ത് വേണ്ട; വൈകുന്നേരം 4 മണിക്ക് ശേഷമോ മൂടിക്കെട്ടിയ സമയത്തോ.
• ചാണകപ്പൊടി, കമ്പോസ്റ്റ്, വേപ്പിൻപിണ്ണാക്ക് എന്നിവയിൽ ചേർത്ത് തണലിൽ ഒരാഴ്ച ഈർപ്പത്തോടെ വെച്ച് പെരുക്കി ചുവട്ടിലിടുന്നത് ഏറ്റവും നല്ലത്.
• മരുന്നടിക്കുമ്പോൾ N95 മാസ്കും കയ്യുറയും ധരിക്കുക. ആസ്ത്മയോ അലർജിയോ ഉള്ളവർ പ്രത്യേകം ശ്രദ്ധിക്കുക.''',
      AppLang.en: '''Pseudomonas fluorescens is a friendly bacterium (PGPR) that lives naturally in soil and around roots. It speeds up plant growth and fights root-rotting fungi and harmful bacteria biologically.

## Benefits in cardamom
• Helps prevent capsule rot (Phytophthora), root and clump rot (Pythium, Rhizoctonia) and Fusarium.
• Grabs iron in the soil (siderophores), starving disease fungi.
• Makes growth hormones that increase root number and length, so tillers come up strong.
• Turns locked-up soil phosphorus into a form the plant can take up.
• Raises the plant's own resistance (ISR).

## Making it on the estate
In drums, other fungi get in easily. To avoid that:
• Boil and cool the water used for the jaggery solution and the gram flour or rice water.
• Wash the drum with bleaching powder solution and dry it in the sun.
• Bubble air through it with an aquarium aerator; closed drums grow harmful bacteria.
• Tie several layers of clean cotton cloth over the mouth (never plastic).
A culture with black or green mould or a rotten smell is spoiled. A good culture smells slightly sour and is pale yellow-green.

## Do not mix with chemicals
• Copper fungicides like COC and Bordeaux kill Pseudomonas at once. Systemic fungicides such as Saaf and carbendazim also harm it.
• Insecticides like Confidor and profenofos also inactivate it.
• Golden rule: always apply Pseudomonas alone. Wait at least 15 days after a chemical round before applying it, and the same the other way.
• Do not mix with Trichoderma in one solution; apply them a week apart.

## Doses and methods
• Soil drench: 20 g (powder) or 10 ml (liquid) per litre. Clear dry leaves at the base and pour into the soil.
• Foliar spray: 10 g or 5 ml per litre. Strain through cloth and spray both sides of the leaves.
• Before planting: dip roots for 20 minutes in 20 g per litre.

## Take care
• Apply only when the soil is moist (start of the monsoon, northeast monsoon). Dry soil kills the bacteria.
• Avoid strong sun: after 4 pm or on cloudy days.
• Best result: mix with cow dung, compost or neem cake, keep moist in shade for a week to multiply, then apply at the base.
• Wear an N95 mask and gloves when spraying. People with asthma or allergies should take extra care.''',
    },
  ),
];
