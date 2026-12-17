import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/strings.dart';

/// A tutorial video link for one guide in one language.
class HelpVideo {
  const HelpVideo({required this.guide, required this.lang, required this.url});
  final String guide;
  final AppLang lang;
  final String url;
}

/// Guide id of the full walkthrough video for a role ('walkthrough.planter').
String walkthroughId(String roleDb) => 'walkthrough.$roleDb';

/// Best link for [guide] in [lang]: that language, its fallback, English,
/// Malayalam, then any language.
String? pickVideo(List<HelpVideo> all, String guide, AppLang lang) {
  final mine = [
    for (final v in all)
      if (v.guide == guide) v,
  ];
  if (mine.isEmpty) return null;
  for (final l in [lang, lang.fallback, AppLang.en, AppLang.ml]) {
    for (final v in mine) {
      if (v.lang == l) return v.url;
    }
  }
  return mine.first.url;
}

/// Accepts only https links (YouTube, Drive, etc.).
bool validVideoUrl(String s) {
  final u = Uri.tryParse(s.trim());
  return u != null && u.scheme == 'https' && u.host.contains('.');
}

abstract class HelpRepository {
  Future<List<HelpVideo>> videos();

  /// Admin: set (or with an empty [url], remove) a link.
  Future<void> saveVideo(String guide, AppLang lang, String url);
}

class DemoHelpRepository implements HelpRepository {
  final Map<(String, AppLang), String> _links = {};

  @override
  Future<List<HelpVideo>> videos() async => [
    for (final e in _links.entries)
      HelpVideo(guide: e.key.$1, lang: e.key.$2, url: e.value),
  ];

  @override
  Future<void> saveVideo(String guide, AppLang lang, String url) async {
    if (url.trim().isEmpty) {
      _links.remove((guide, lang));
    } else {
      _links[(guide, lang)] = url.trim();
    }
  }
}

class SupabaseHelpRepository implements HelpRepository {
  SupabaseHelpRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<HelpVideo>> videos() async {
    final rows = await _db.from('help_videos').select('guide, lang, url');
    return [
      for (final r in rows)
        if (AppLang.values.any((l) => l.name == r['lang']))
          HelpVideo(
            guide: r['guide'] as String,
            lang: AppLang.values.byName(r['lang'] as String),
            url: r['url'] as String,
          ),
    ];
  }

  @override
  Future<void> saveVideo(String guide, AppLang lang, String url) async {
    if (url.trim().isEmpty) {
      await _db
          .from('help_videos')
          .delete()
          .eq('guide', guide)
          .eq('lang', lang.name);
      return;
    }
    await _db.from('help_videos').upsert({
      'guide': guide,
      'lang': lang.name,
      'url': url.trim(),
      'updated_by': _db.auth.currentUser?.id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
