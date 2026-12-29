// Builds the generated parts of the website in docs/:
//  - ml/*.html          Malayalam copy of every two-language page
//  - cardamom-price.html, cardamom-price/YYYY-MM.html (and in ml/)
//  - search tags in the hand-written pages, sitemap.xml, robots.txt
// Edit docs/*.html, docs/assets/* or this file, then run:
//   node tool/site/build.mjs
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const DOCS = fileURLToPath(new URL('../../docs/', import.meta.url));
const PRICES = new URL('./prices.json', import.meta.url);
const SITE = 'https://elacare.in/';

// Malayalam title and description of each two-language page.
const PAGES = {
  'index.html': ['ഏല-കെയർ (Ela-Care) – ഇടുക്കിയിലെ ഏലം കർഷകർക്കുള്ള ആപ്പ്', 'ഏലം ലേല വില, ക്രോപ്പ് ഡോക്ടർ, ഏലക്ക വിൽപ്പന, പണിക്കാരുടെ ഹാജരും കൂലിയും, ചെലവ് ഡയറി: ഏലത്തോട്ടം മുഴുവൻ ഒരു ഫോണിൽ. ഉടൻ Google Play-ൽ.'],
  'features.html': ['ഏല-കെയർ കൊണ്ട് എനിക്ക് എന്ത് ഗുണം? | Ela-Care', 'വില, രോഗം, വിൽപ്പന, പണിക്കാർ, കൂലി, വളം, ഡ്രയർ, കണക്ക്: ഏലത്തോട്ടത്തിലെ ദിവസവുമുള്ള പ്രശ്നങ്ങളിൽ ഏല-കെയർ എങ്ങനെ സഹായിക്കും, ഉദാഹരണ സഹിതം.'],
  'roles.html': ['ഏല-കെയർ ആർക്കൊക്കെ: കർഷകൻ, ഡീലർ, കട, ഡ്രയർ, തൊഴിലാളി | Ela-Care', 'ഏലം കർഷകൻ, ഏലക്ക ഡീലർ, B2B വാങ്ങുന്നവർ, വളം/മരുന്ന് കട, ഡ്രയർ, തൊഴിലാളി: ഓരോരുത്തർക്കും ഏല-കെയറിൽ എന്തൊക്കെ ചെയ്യാം.'],
  'crop-doctor.html': ['ക്രോപ്പ് ഡോക്ടർ: ഏലത്തിന്റെ രോഗങ്ങളും കീടങ്ങളും | Ela-Care', 'അഴുകൽ, തണ്ടുതുരപ്പൻ, ചൊറിപ്പൻ (ത്രിപ്സ്) ഉൾപ്പെടെ ഏലത്തിന്റെ 25 പ്രശ്നങ്ങളും കുരുമുളകിന്റെ 5 പ്രശ്നങ്ങളും: ലക്ഷണങ്ങളും കൂടുതലായി കാണുന്ന മാസങ്ങളും.'],
  'history.html': ['ഏലം ഹിസ്റ്ററിയും എന്റെ അഡ്വൈസറും | Ela-Care', 'ഓരോ പ്ലോട്ടിന്റെയും ഫോട്ടോ, മരുന്ന്, വളം, നന എന്നിവ തീയതി അനുസരിച്ച് സൂക്ഷിക്കാം; അന്നും ഇന്നും താരതമ്യം ചെയ്യാം.'],
  'help.html': ['ഏല-കെയർ സഹായവും വീഡിയോകളും | Ela-Care', 'ഏല-കെയർ ആപ്പിലെ ഓരോ സ്ക്രീനും എങ്ങനെ ഉപയോഗിക്കാം: ഏലക്ക വിൽപ്പന, ക്രോപ്പ് ഡോക്ടർ, ദിവസ ഷീറ്റ്, വളം, ഡ്രയർ, കട, ഡീലർ, തൊഴിലാളി.'],
};
const ROOT_ONLY = ['privacy.html', 'terms.html', 'delete-account.html'];

const read = (p) => readFileSync(DOCS + p, 'utf8');
const write = (p, s) => writeFileSync(DOCS + p, s);
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
const url = (p) => SITE + p.replace(/(^|\/)index\.html$/, '$1');

/** Search and share tags; `alt` is false for pages in one language. */
function seo(path, lang, title, desc, alt = true) {
  const mine = lang === 'ml' ? 'ml/' + path : path;
  return [
    '<!-- seo: written by tool/site/build.mjs -->',
    `<link rel="canonical" href="${url(mine)}">`,
    ...(alt ? [
      `<link rel="alternate" hreflang="en" href="${url(path)}">`,
      `<link rel="alternate" hreflang="ml" href="${url('ml/' + path)}">`,
      `<link rel="alternate" hreflang="x-default" href="${url(path)}">`,
    ] : []),
    `<meta property="og:title" content="${esc(title)}">`,
    `<meta property="og:description" content="${esc(desc)}">`,
    `<meta property="og:url" content="${url(mine)}">`,
    `<meta property="og:image" content="${SITE}assets/feature.jpg">`,
    ...(path === 'index.html' ? [`<script type="application/ld+json">${JSON.stringify({
      '@context': 'https://schema.org', '@type': 'Organization', name: 'Ela-Care',
      alternateName: 'ഏല-കെയർ', url: SITE, logo: SITE + 'assets/logo.png',
      legalName: 'Future Pharma Group of Concerns India Private Limited', email: 'fpgcipvtltd@gmail.com',
    })}</script>`] : []),
    '<!-- /seo -->',
  ].join('\n');
}

function withSeo(html, block) {
  const clean = html
    .replace(/<!-- seo:[\s\S]*?<!-- \/seo -->\n/, '')
    .replace(/<meta property="og:[^>]*>\n/g, '');
  return clean.replace('<link rel="icon"', () => block + '\n<link rel="icon"');
}

/** Removes <span class="en">…</span> with everything nested in it. */
export function stripLang(html, cls) {
  const open = `<span class="${cls}">`;
  let out = '', i = 0;
  for (;;) {
    const a = html.indexOf(open, i);
    if (a < 0) return out + html.slice(i);
    out += html.slice(i, a);
    const re = /<(\/?)span\b[^>]*>/g;
    re.lastIndex = a;
    let depth = 0, m;
    while ((m = re.exec(html))) {
      depth += m[1] ? -1 : 1;
      if (depth === 0) break;
    }
    if (!m) throw new Error(`Unclosed <span class="${cls}"> near: ${html.slice(a, a + 80)}`);
    i = re.lastIndex;
  }
}

function malayalamPage(path, html) {
  const [title, desc] = PAGES[path];
  const [head, ...rest] = html.split('<script src="assets/site.js">');
  return withSeo(stripLang(head, 'en') + rest.map((r) => '<script src="assets/site.js">' + r).join(''),
    seo(path, 'ml', title, desc))
    .replace(/<html lang="en"[^>]*>/, '<html lang="ml" data-root="../">')
    .replace(/<title>[\s\S]*?<\/title>/, () => `<title>${esc(title)}</title>`)
    .replace(/(<meta name="description" content=")[^"]*/, (_, a) => a + esc(desc))
    .replace(/(["'])assets\//g, '$1../assets/')
    .replace(new RegExp(`href="(${ROOT_ONLY.join('|')})"`, 'g'), 'href="../$1"')
    .replace('<head>', '<head>\n<!-- Generated by tool/site/build.mjs from docs/' + path + '. Do not edit. -->');
}

// ---------------------------------------------------------------- prices

const MONTHS = {
  ml: ['ജനുവരി', 'ഫെബ്രുവരി', 'മാർച്ച്', 'ഏപ്രിൽ', 'മെയ്', 'ജൂൺ', 'ജൂലൈ', 'ഓഗസ്റ്റ്', 'സെപ്റ്റംബർ', 'ഒക്ടോബർ', 'നവംബർ', 'ഡിസംബർ'],
  en: ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
};
const T = {
  ml: {
    title: 'ഏലം വില ഇന്ന്, ഏലക്ക വില: സ്പൈസസ് ബോർഡ് ലേല വില, ചാർട്ട് | Ela-Care',
    desc: 'സ്പൈസസ് ബോർഡ് ഏലം ഇ-ലേലത്തിലെ ഏറ്റവും പുതിയ ഏലക്ക വില: ഓരോ ലേലക്കാരന്റെയും ശരാശരി, കൂടിയ, കുറഞ്ഞ വില, വിറ്റ അളവ്, പഴയ വിലയുടെ ചാർട്ട്.',
    h1: 'ഏലക്ക വില: ഏറ്റവും പുതിയ ലേലം',
    lead: 'സ്പൈസസ് ബോർഡിന്റെ ഏലം ഇ-ലേലത്തിലെ ഏലക്ക (ഏലക്കായ) വില, കിലോയ്ക്ക് രൂപയിൽ. ലോഗിൻ വേണ്ട, സൗജന്യം.',
    last: 'അവസാനം നടന്ന ലേലം', today: 'ഇന്നത്തെ ലേലം',
    wait: 'ഇന്നത്തെ ലേല ഫലം സ്പൈസസ് ബോർഡ് സൈറ്റിൽ വന്നിട്ടില്ല, അല്ലെങ്കിൽ ഇന്ന് ലേലമില്ല. താഴെയുള്ളത് അവസാനം നടന്ന ലേലത്തിലെ വിലയാണ്, ഇന്നത്തേതല്ല.',
    avg: 'ശരാശരി', avgNote: 'വിറ്റ കിലോ അനുസരിച്ചുള്ള ദിവസ ശരാശരി', max: 'കൂടിയ വില', min: 'കുറഞ്ഞ വില',
    sold: 'വിറ്റത് (കിലോ)', lots: 'ലോട്ട്', auctioneer: 'ലേലക്കാരൻ', date: 'തീയതി',
    prev: 'മുൻ ലേല ദിവസത്തേക്കാൾ', chart: 'പഴയ വിലയുടെ ചാർട്ട്', chartNote: 'ഓരോ ലേല ദിവസത്തെയും ശരാശരി വില, ₹/കിലോ',
    ranges: [['30', '1 മാസം'], ['91', '3 മാസം'], ['366', '1 വർഷം']],
    recent: 'കഴിഞ്ഞ ലേലങ്ങൾ', months: 'മാസം തിരിച്ചുള്ള വില', pepper: 'കുരുമുളക് വില', pepperNote: 'കൊച്ചി, അൺഗാർബിൾഡ്, ശരാശരി',
    source: 'ഉറവിടം', board: 'സ്പൈസസ് ബോർഡ്', disc: 'സ്പൈസസ് ബോർഡ് സൈറ്റിൽ നിന്ന് എടുത്ത വില. Ela-Care സ്പൈസസ് ബോർഡിന്റെയോ സർക്കാരിന്റെയോ സൈറ്റല്ല. ഗ്രേഡും ഈർപ്പവും അനുസരിച്ച് നിങ്ങൾക്ക് കിട്ടുന്ന വില മാറാം.',
    alertH: 'വില കൂടുമ്പോൾ ഫോണിൽ അറിയണോ?', alertP: 'നിങ്ങൾ പറയുന്ന വില കടന്നാൽ അറിയിക്കുന്ന വില അലേർട്ട് Ela-Care ആപ്പിലുണ്ട്. ആപ്പ് Google Play-ൽ ഉടൻ വരുന്നു.', alertB: 'ആപ്പിൽ എന്തൊക്കെ',
    mTitle: (m) => `${m} ഏലം ലേല വില | Ela-Care`, mH1: (m) => `ഏലം ലേല വില: ${m}`,
    mDesc: (m) => `${m} മാസത്തെ ഓരോ സ്പൈസസ് ബോർഡ് ഏലം ലേലത്തിലെയും ശരാശരി, കൂടിയ, കുറഞ്ഞ വിലയും വിറ്റ അളവും.`,
    mLead: (n, a, h) => `${n} ലേല ദിവസം. വിറ്റ കിലോ അനുസരിച്ചുള്ള മാസ ശരാശരി ₹${a}, ഏറ്റവും കൂടിയ വില ₹${h}.`, back: 'ഏറ്റവും പുതിയ വില',
  },
  en: {
    title: 'Cardamom price today (elakka vila): Spices Board auction rate and chart | Ela-Care',
    desc: 'Latest small cardamom price from the Spices Board e-auctions: average, highest and lowest price and quantity sold for every auctioneer, with a price history chart.',
    h1: 'Cardamom price: latest auction',
    lead: 'Small cardamom (elakka, ഏലക്ക) rates from the Spices Board e-auctions, in rupees a kilo. Free, no login.',
    last: 'Latest auction', today: "Today's auction",
    wait: "Today's result is not on the Spices Board site yet, or there is no auction today. The price below is from the latest auction, not today's.",
    avg: 'Average', avgNote: 'Day average weighted by kilos sold', max: 'Highest', min: 'Lowest',
    sold: 'Sold (kg)', lots: 'Lots', auctioneer: 'Auctioneer', date: 'Date',
    prev: 'from the previous auction day', chart: 'Price history', chartNote: 'Average price on each auction day, ₹/kg',
    ranges: [['30', '1 month'], ['91', '3 months'], ['366', '1 year']],
    recent: 'Recent auctions', months: 'Prices by month', pepper: 'Black pepper price', pepperNote: 'Kochi, ungarbled, average',
    source: 'Source', board: 'Spices Board', disc: 'Prices are taken from the Spices Board website. Ela-Care is not a Spices Board or government site. The price you get can differ with grade and moisture.',
    alertH: 'Want to know when the price goes up?', alertP: 'The Ela-Care app has price alerts: it tells you when the price crosses the level you set. Coming soon on Google Play.', alertB: 'What the app does',
    mTitle: (m) => `Cardamom auction price, ${m} | Ela-Care`, mH1: (m) => `Cardamom auction price: ${m}`,
    mDesc: (m) => `Average, highest and lowest price and quantity sold at every Spices Board small cardamom auction in ${m}.`,
    mLead: (n, a, h) => `${n} auction days. Month average weighted by kilos sold ₹${a}, highest price ₹${h}.`, back: 'Latest price',
  },
};
const inr = (n) => Math.round(n).toLocaleString('en-IN');
const longDate = (d, l) => `${+d.slice(8)} ${MONTHS[l][+d.slice(5, 7) - 1]} ${d.slice(0, 4)}`;
const monthName = (m, l) => `${MONTHS[l][+m.slice(5) - 1]} ${m.slice(0, 4)}`;
const SOURCE = 'https://indianspices.com/marketing/price/domestic/daily-price-small.html';

/** path is relative to the language folder; depth folders deep. */
function shell(l, path, title, desc, body, script = '') {
  const root = '../'.repeat(path.split('/').length - 1 + (l === 'ml' ? 1 : 0));
  return `<!DOCTYPE html>
<html lang="${l}" data-root="${root}">
<head>
<!-- Generated by tool/site/build.mjs. Do not edit. -->
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(title)}</title>
<meta name="description" content="${esc(desc)}">
${seo(path, l, title, desc)}
<link rel="icon" href="${root}assets/favicon.png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Noto+Sans+Malayalam:wght@400;600;800&family=Noto+Sans:wght@400;600;800&display=swap" rel="stylesheet">
<link rel="stylesheet" href="${root}assets/site.css">
</head>
<body data-page="price">
<header id="top"></header>
${body}
<footer id="foot"></footer>
<script src="${root}assets/site.js"></script>
${script}</body>
</html>
`;
}

function sessionsTable(days, l, caption) {
  const t = T[l];
  return `<div class="scroll"><table class="prices"><caption>${caption}</caption>
<thead><tr><th>${t.date}</th><th>${t.auctioneer}</th><th class="n">${t.avg} ₹</th><th class="n">${t.max} ₹</th><th class="n">${t.min} ₹</th><th class="n">${t.sold}</th></tr></thead>
<tbody>
${days.flatMap((d) => d.sessions.map((s, i) => `<tr${i ? '' : ' class="first"'}><td>${longDate(d.day, l)}</td><td>${esc(s.auctioneer)}</td><td class="n price">${inr(s.avg_price)}</td><td class="n">${inr(s.max_price)}</td><td class="n">${s.min_price == null ? '' : inr(s.min_price)}</td><td class="n">${inr(s.sold_kg)}</td></tr>`)).join('\n')}
</tbody></table></div>`;
}

const source = (l) => `<p class="small muted">${T[l].source}: <a href="${SOURCE}" rel="noopener">${T[l].board}</a>. ${T[l].disc}</p>`;

function pricePage(l, c, pepper, months) {
  const t = T[l], d = c[0], change = c[1] ? ((d.avg_price - c[1].avg_price) / c[1].avg_price) * 100 : null;
  const up = change >= 0;
  const p = pepper[0];
  const body = `
<div class="page-head"><div class="wrap"><h1>${t.h1}</h1><p>${t.lead}</p></div></div>
<section><div class="wrap">
  <p class="notice" id="old-price" hidden>${t.wait}</p>
  <div class="card latest" id="latest" data-day="${d.day}" data-today="${t.today}">
    <p class="when"><b id="when">${t.last}</b> · <time datetime="${d.day}">${longDate(d.day, l)}</time></p>
    <p class="big">₹${inr(d.avg_price)}</p>
    <p class="muted">${t.avgNote}</p>
    ${change == null ? '' : `<p>${up ? '▲' : '▼'} ${Math.abs(change).toFixed(1)}% <span class="muted">${t.prev} (${longDate(c[1].day, l)}, ₹${inr(c[1].avg_price)})</span></p>`}
    <p class="facts"><span>${t.max}: <b>₹${inr(d.max_price)}</b></span> <span>${t.sold}: <b>${inr(d.quantity_kg)}</b></span> <span>${t.lots}: <b>${d.lots_sold}</b></span></p>
  </div>
  ${sessionsTable([d], l, longDate(d.day, l))}
  ${source(l)}
</div></section>
<section class="alt"><div class="wrap">
  <h2>${t.chart}</h2>
  <p class="muted small">${t.chartNote}</p>
  <div class="filter" id="ranges">${t.ranges.map(([n, x]) => `<button class="pill${n === '91' ? ' on' : ''}" data-days="${n}">${x}</button>`).join('')}</div>
  <div id="chart" class="chart"></div>
  <h2 style="margin-top:40px">${t.recent}</h2>
  ${sessionsTable(c.slice(1, 8), l, t.recent)}
  <h2 style="margin-top:40px">${t.months}</h2>
  <p class="monthlinks">${months.map((m) => `<a class="pill" href="cardamom-price/${m}.html">${monthName(m, l)}</a>`).join(' ')}</p>
</div></section>
<section><div class="wrap">
  ${p ? `<div class="card latest" style="margin-bottom:28px"><h2>${t.pepper}</h2><p class="when"><time datetime="${p.day}">${longDate(p.day, l)}</time></p><p class="big">₹${inr(p.avg_price)}</p><p class="muted" style="margin:0">${t.pepperNote}. ${t.source}: ${t.board}</p></div>` : ''}
  <div class="band"><div><h2>${t.alertH}</h2><p style="margin:0;opacity:.92">${t.alertP}</p></div><a class="btn light" href="features.html">${t.alertB} →</a></div>
</div></section>`;
  const rows = c.map((x) => [x.day, Math.round(x.avg_price)]).reverse();
  const root = l === 'ml' ? '../' : '';
  return shell(l, 'cardamom-price.html', t.title, t.desc, body,
    `<script>window.PRICES=${JSON.stringify(rows)};window.MONTHS=${JSON.stringify(MONTHS[l])};</script>\n<script src="${root}assets/prices.js"></script>\n`);
}

function monthPage(l, m, days) {
  const t = T[l], name = monthName(m, l);
  const kg = days.reduce((a, d) => a + d.quantity_kg, 0);
  const avg = days.reduce((a, d) => a + d.avg_price * d.quantity_kg, 0) / kg;
  const body = `
<div class="page-head"><div class="wrap"><h1>${t.mH1(name)}</h1><p>${t.mLead(days.length, inr(avg), inr(Math.max(...days.map((d) => d.max_price))))}</p></div></div>
<section><div class="wrap">
  <p><a class="more" href="../cardamom-price.html">← ${t.back}</a></p>
  ${sessionsTable(days, l, name)}
  ${source(l)}
</div></section>`;
  return shell(l, `cardamom-price/${m}.html`, t.mTitle(name), t.mDesc(name), body);
}

export function build() {
  rmSync(DOCS + 'ml', { recursive: true, force: true });
  mkdirSync(DOCS + 'ml', { recursive: true });
  const map = []; // [path, lastmod, two languages]
  for (const path of Object.keys(PAGES)) {
    const html = read(path);
    const title = /<title>([\s\S]*?)<\/title>/.exec(html)[1].replace(/&amp;/g, '&');
    const desc = /<meta name="description" content="([^"]*)/.exec(html)[1].replace(/&amp;/g, '&');
    write(path, withSeo(html, seo(path, 'en', title, desc)));
    write('ml/' + path, malayalamPage(path, html));
    map.push([path, null, true]);
  }
  for (const path of ROOT_ONLY) map.push([path, null, false]);

  if (existsSync(PRICES)) {
    const { cardamom, pepper } = JSON.parse(readFileSync(PRICES, 'utf8'));
    const months = [...new Set(cardamom.map((d) => d.day.slice(0, 7)))];
    for (const l of ['en', 'ml']) {
      const dir = l === 'ml' ? 'ml/' : '';
      rmSync(DOCS + dir + 'cardamom-price', { recursive: true, force: true });
      mkdirSync(DOCS + dir + 'cardamom-price', { recursive: true });
      write(dir + 'cardamom-price.html', pricePage(l, cardamom, pepper, months));
      for (const m of months) {
        write(`${dir}cardamom-price/${m}.html`, monthPage(l, m, cardamom.filter((d) => d.day.startsWith(m))));
      }
    }
    map.push(['cardamom-price.html', cardamom[0].day, true]);
    for (const m of months) {
      map.push([`cardamom-price/${m}.html`, cardamom.find((d) => d.day.startsWith(m)).day, true]);
    }
  }
  const locs = map.flatMap(([p, mod, two]) => (two ? [p, 'ml/' + p] : [p]).map((x) =>
    `<url><loc>${url(x)}</loc>${mod ? `<lastmod>${mod}</lastmod>` : ''}</url>`));
  write('sitemap.xml', `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${locs.join('\n')}\n</urlset>\n`);
  write('robots.txt', `User-agent: *\nAllow: /\n\nSitemap: ${SITE}sitemap.xml\n`);
  return locs.length;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) console.log(build(), 'pages in the sitemap');
