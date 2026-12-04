import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import 'article_screen.dart';
import 'body_screen.dart';

/// Conseils et vidéos : la couche générique de la base de connaissance.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  ArticleCategory? _cat;
  bool _favOnly = false;

  static const _bgs = [Peach.peachLight, Peach.leafSoft, Peach.butter, Peach.peachPale];

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<AppState>().favorites;
    final list = articles
        .where((a) => _cat == null || a.category == _cat)
        .where((a) => !_favOnly || favs.contains(a.id))
        .toList();
    final featured = articles.first;

    return PeachPage(
      title: 'Conseils & vidéos',
      children: [
        PeachCard(
          gradient: Peach.heroGradient,
          shadow: true,
          onTap: () => _open(featured),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('À LA UNE · ${featured.kind.toUpperCase()}', style: PeachText.overline()),
              const SizedBox(height: 8),
              const MediaPlaceholder(label: '[Vignette vidéo]', height: 150, color: Color(0x66FFFFFF)),
              const SizedBox(height: 10),
              Text(featured.title, style: PeachText.display(size: 20)),
              Text(featured.summary, style: const TextStyle(color: Peach.inkSoft)),
            ],
          ),
        ),
        PeachCard(
          onTap: () => BodyScreen.open(context),
          child: Row(
            children: [
              const Icon(Icons.accessibility_new_rounded, color: Peach.accent, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Les muscles du corps', style: PeachText.display(size: 18)),
                    const Text(
                      'Touche un muscle sur le pantin pour savoir à quoi il sert et comment le travailler.',
                      style: TextStyle(color: Peach.muted, height: 1.35),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Peach.muted),
            ],
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              PeachChip(
                label: 'Tout',
                selected: _cat == null && !_favOnly,
                onTap: () => setState(() {
                  _cat = null;
                  _favOnly = false;
                }),
              ),
              for (final c in ArticleCategory.values) ...[
                const SizedBox(width: 8),
                PeachChip(
                  label: c.label,
                  selected: _cat == c,
                  onTap: () => setState(() {
                    _cat = c;
                    _favOnly = false;
                  }),
                ),
              ],
              const SizedBox(width: 8),
              PeachChip(
                label: '♥ Favoris',
                selected: _favOnly,
                onTap: () => setState(() {
                  _favOnly = !_favOnly;
                  _cat = null;
                }),
              ),
            ],
          ),
        ),
        if (list.isEmpty)
          const EmptyHint('Rien ici pour l’instant. Ajoute des favoris avec le cœur sur un article.')
        else
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.82,
            children: [
              for (final (i, a) in list.indexed)
                PeachCard(
                  padding: const EdgeInsets.all(10),
                  onTap: () => _open(a),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(color: _bgs[i % 4], borderRadius: BorderRadius.circular(16)),
                          alignment: Alignment.center,
                          child: Icon(
                            a.kind == 'Vidéo' ? Icons.play_circle_fill_rounded : Icons.article_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('${a.category.label} · ${a.kind}', style: PeachText.label(size: 11, color: Peach.brick)),
                      Text(
                        a.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  void _open(Article a) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleScreen(articleId: a.id)));
}
