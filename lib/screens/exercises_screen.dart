import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';
import 'exercise_detail_screen.dart';
import 'library_screen.dart';

/// Bibliothèque d'exercices. En [pickMode], toucher un exercice l'ajoute à la séance.
class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key, this.pickMode = false});
  final bool pickMode;

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  MuscleGroup? _filter;
  String _query = '';

  static const _thumbs = [Peach.blush, Peach.sand, Color(0xFFFCE0F0)];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = exercises
        .where((e) => _filter == null || e.group == _filter)
        .where((e) => _query.isEmpty || e.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    final content = ListView(
      padding: EdgeInsets.fromLTRB(20, widget.pickMode ? 4 : 20, 20, 28),
      children: [
        if (!widget.pickMode) ...[
          Text('Exercices', style: PeachText.display(size: 30)),
          const SizedBox(height: 4),
          Text('Tout pour une pêche au top', style: PeachText.label(size: 15, color: Peach.brick)),
          const SizedBox(height: 16),
        ],
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Rechercher un exercice',
            prefixIcon: Icon(Icons.search_rounded, color: Peach.muted),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              PeachChip(label: 'Tous', selected: _filter == null, onTap: () => setState(() => _filter = null)),
              for (final g in MuscleGroup.values) ...[
                const SizedBox(width: 8),
                PeachChip(label: g.label, selected: _filter == g, onTap: () => setState(() => _filter = g)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (!widget.pickMode) ...[
          PeachCard(
            color: Peach.leafSoft,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LibraryScreen())),
            child: const Row(
              children: [
                Icon(Icons.play_circle_rounded, color: Peach.leafDark, size: 30),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Conseils, vidéos & recettes',
                    style: TextStyle(fontWeight: FontWeight.w800, color: Peach.leafDark),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Peach.leafDark),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Text('${list.length} exercice${list.length > 1 ? 's' : ''}', style: PeachText.label()),
        const SizedBox(height: 8),
        for (final (i, e) in list.indexed) ...[
          FadeSlideIn(
            delay: Duration(milliseconds: 40 * i),
            child: PeachCard(
              padding: const EdgeInsets.all(12),
              onTap: () {
                if (widget.pickMode) {
                  s.addExerciseToWorkout(e.id);
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exerciseId: e.id)));
                }
              },
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: _thumbs[i % 3], borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: PeachIcon(
                      PeachSvg.booty(
                        e.group == MuscleGroup.quadri || e.group == MuscleGroup.ischios ? Peach.apricot : Peach.peach,
                      ),
                      size: 38,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text('${e.muscle} · ${e.equipment}', style: const TextStyle(color: Peach.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                  Icon(
                    widget.pickMode
                        ? (s.isInWorkout(e.id) ? Icons.check_circle_rounded : Icons.add_circle_rounded)
                        : Icons.chevron_right_rounded,
                    color: widget.pickMode ? Peach.accent : Peach.muted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );

    if (!widget.pickMode) return content;
    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text('Ajouter un exercice', style: PeachText.display(size: 20)),
        ),
        body: content,
      ),
    );
  }
}
