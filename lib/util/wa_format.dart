/// One look for every WhatsApp message the app sends (Jinu, 2026-12-20):
/// a green leaf header with the title in bold, a line, the rows, a line and
/// the Ela-Care footer. WhatsApp shows *text* bold and _text_ italic.
const waRule = '━━━━━━━━━━━━━━';

/// Footer used under every shared message (no link, so it never looks
/// like spam to WhatsApp).
const waFooter = '$waRule\n_Ela-Care · Farm Manager_';

String waHeader(String title, [String? subtitle]) => [
  '🌿 *$title*',
  if (subtitle != null && subtitle.isNotEmpty) subtitle,
  waRule,
].join('\n');

/// A full message: header, rows (each "label: value" gets a bullet), an
/// optional bold total, and the footer.
String waCard({
  required String title,
  String? subtitle,
  required List<String> rows,
  String? total,
}) => [
  waHeader(title, subtitle),
  for (final r in rows) r.isEmpty ? '' : '▪️ $r',
  if (total != null) ...['', '*$total*'],
  waFooter,
].join('\n');
