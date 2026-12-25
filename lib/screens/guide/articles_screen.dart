import 'package:material_ui/material_ui.dart';

import '../common/voice_widgets.dart';

import '../../guide/articles.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

String _l(Map<AppLang, String> m, AppState app) =>
    m[app.lang] ?? m[AppLang.en] ?? '';

/// List of the expert's longer write-ups.
class ArticlesScreen extends StatelessWidget {
  const ArticlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('articles.title'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final a in expertArticles)
            Card(
              child: ListTile(
                key: Key('article-${a.id}'),
                leading: Icon(
                  Icons.article_outlined,
                  color: context.ink(_green),
                ),
                title: Text(_l(a.title, app)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ArticleScreen(article: a)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ArticleScreen extends StatelessWidget {
  const ArticleScreen({super.key, required this.article});
  final ExpertArticle article;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final rows = <Widget>[
      Card(
        color: context.tint(Color(0xFFFFF4E0)),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            app.t('guide.draftNote'),
            style: const TextStyle(fontSize: 12.5),
          ),
        ),
      ),
      const SizedBox(height: 8),
    ];
    for (final para in _l(article.body, app).split('\n\n')) {
      for (final line in para.split('\n')) {
        if (line.startsWith('## ')) {
          rows.add(
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(
                line.substring(3),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.ink(_green),
                ),
              ),
            ),
          );
        } else if (line.startsWith('• ')) {
          rows.add(
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(line.substring(2))),
                ],
              ),
            ),
          );
        } else {
          rows.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line),
            ),
          );
        }
      }
      rows.add(const SizedBox(height: 6));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_l(article.title, app)),
        actions: [
          SpeakButton(
            key: const Key('speak-article'),
            text: () =>
                speechOf('${_l(article.title, app)}\n${_l(article.body, app)}'),
          ),
        ],
      ),
      body: ListView(
        key: Key('article-body-${article.id}'),
        padding: const EdgeInsets.all(16),
        children: rows,
      ),
    );
  }
}
