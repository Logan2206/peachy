import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import 'exercise_detail_screen.dart';

class ArticleScreen extends StatelessWidget {
  const ArticleScreen({super.key, required this.articleId});
  final String articleId;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final a = articles.firstWhere((x) => x.id == articleId);
    final fav = s.favorites.contains(a.id);
    return PeachPage(
      title: a.category.label,
      actions: [
        IconButton(
          tooltip: fav ? 'Retirer des favoris' : 'Ajouter aux favoris',
          onPressed: () => s.toggleFavorite(a.id),
          icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: Peach.pink),
        ),
      ],
      children: [
        MediaPlaceholder(label: a.kind == 'Vidéo' ? '[Vidéo]' : '[Image d’illustration]'),
        Text('${a.kind.toUpperCase()} · ${a.minutes} MIN', style: PeachText.overline()),
        Text(a.title, style: PeachText.display(size: 26)),
        Text(
          a.summary,
          style: const TextStyle(fontSize: 16, color: Peach.inkSoft, fontWeight: FontWeight.w600),
        ),
        for (final p in a.body) Text(p, style: const TextStyle(fontSize: 16, height: 1.5)),
        if (a.relatedExerciseIds.isNotEmpty) ...[
          const SectionTitle('Exercices liés'),
          for (final id in a.relatedExerciseIds)
            PeachCard(
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exerciseId: id))),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.watch<ExerciseLibrary>().get(id).name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Peach.muted),
                ],
              ),
            ),
        ],
        OutlinedButton.icon(
          onPressed: () => s.toggleFavorite(a.id),
          icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded),
          label: Text(fav ? 'Enregistré dans mes favoris' : 'Ajouter à mes favoris'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: fav ? Colors.white : Peach.ink,
            backgroundColor: fav ? Peach.ink : Colors.white,
            side: const BorderSide(color: Peach.ink, width: 1.5),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontFamily: 'NunitoSans', fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
