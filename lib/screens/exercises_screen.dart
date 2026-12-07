import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/text_utils.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_thumb.dart';
import '../widgets/exercise_video.dart';
import 'ai_exercise_screen.dart';
import 'content_screen.dart';
import 'exercise_detail_screen.dart';
import 'exercise_editor_screen.dart';
import 'library_screen.dart';

/// Filtre « Mes exercices » : créés ou modifiés à la main.
const _mine = 'mine';

/// Bibliothèque d'exercices. En [pickMode], toucher un exercice l'ajoute à la séance.
class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key, this.pickMode = false});
  final bool pickMode;

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  Object? _filter; // null = tous, ExerciseCategory, MuscleGroup ou _mine
  String _query = '';

  bool _matches(Exercise e, ExerciseLibrary lib) {
    final f = _filter;
    if (f is ExerciseCategory && e.category != f) return false;
    if (f is MuscleGroup && e.group != f) return false;
    if (f == _mine && e.source != ExerciseSource.custom && !lib.isEdited(e.id)) return false;
    if (_query.isEmpty) return true;
    final q = foldText(_query);
    return foldText(e.name).contains(q) || foldText(e.equipment).contains(q) || foldText(e.muscle).contains(q);
  }

  Future<void> _askClaude(BuildContext context, AppState s) async {
    final id = await AiExerciseScreen.open(context, pickMode: widget.pickMode, initialText: _query.trim());
    if (id != null && widget.pickMode) {
      s.addExerciseToWorkout(id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final lib = context.watch<ExerciseLibrary>();
    final list = lib.all.where((e) => _matches(e, lib)).toList();
    // Le bas du corps d'abord : c'est une appli booty.
    final order = ExerciseCategory.values;
    list.sort((a, b) => order.indexOf(a.category).compareTo(order.indexOf(b.category)));

    final header = <Widget>[
      if (!widget.pickMode) ...[
        Row(
          children: [
            Expanded(child: Text('Exercices', style: PeachText.display(size: 30))),
            IconButton.filled(
              tooltip: 'Créer avec Claude',
              onPressed: () => AiExerciseScreen.open(context, initialText: _query),
              icon: const Icon(Icons.auto_awesome_rounded),
              style: IconButton.styleFrom(backgroundColor: Peach.pink, foregroundColor: Colors.white),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              tooltip: 'Créer un exercice',
              onPressed: () => ExerciseEditorScreen.open(context),
              icon: const Icon(Icons.add_rounded),
              style: IconButton.styleFrom(backgroundColor: Peach.accent, foregroundColor: Peach.ink),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          lib.hasPack ? '${lib.all.length} exercices pour une pêche au top' : 'Tout pour une pêche au top',
          style: PeachText.label(size: 15, color: Peach.brick),
        ),
        const SizedBox(height: 16),
        if (!lib.hasPack && !lib.loading) ...[
          PeachCard(
            color: Peach.butter,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContentScreen())),
            child: const Row(
              children: [
                Icon(Icons.cloud_download_rounded, color: Peach.brick, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Récupère tes 787 exercices et leurs vidéos : touche ici et colle ton jeton GitHub.',
                    style: TextStyle(fontWeight: FontWeight.w800, height: 1.35),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Peach.muted),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
      TextField(
        onChanged: (v) => setState(() => _query = v),
        decoration: const InputDecoration(
          hintText: 'Rechercher (nom, matériel, muscle)',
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
            for (final c in ExerciseCategory.values)
              if (c != ExerciseCategory.fessiers && lib.all.any((e) => e.category == c)) ...[
                const SizedBox(width: 8),
                PeachChip(label: c.label, selected: _filter == c, onTap: () => setState(() => _filter = c)),
              ],
            const SizedBox(width: 8),
            PeachChip(
              label: '♥ Mes exercices',
              selected: _filter == _mine,
              onTap: () => setState(() => _filter = _mine),
            ),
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
      if (list.isEmpty)
        EmptyHint(
          _filter == _mine
              ? 'Tu n’as pas encore créé ou modifié d’exercice. Touche + pour en créer un.'
              : 'Aucun exercice trouvé. Tu peux le créer avec le bouton +, ou demander à Claude.',
        ),
      if (list.isEmpty && _query.trim().isNotEmpty) ...[
        const SizedBox(height: 10),
        PeachButton(
          label: 'Demander à Claude « ${_query.trim()} »',
          icon: Icons.auto_awesome_rounded,
          onPressed: () => _askClaude(context, s),
        ),
      ],
    ];

    // Sans recherche ni filtre : les exercices récents et les plus faits en haut.
    final quick = _query.trim().isEmpty && _filter == null;
    final recent = quick ? s.recentExercises() : const <String>[];
    final frequent = quick
        ? s.frequentExercises(limit: 16).where((id) => !recent.contains(id)).toList()
        : const <String>[];
    final rows = <Object>[
      ...header,
      if (recent.isNotEmpty) ...['Récemment faits', for (final id in recent) lib.get(id)],
      if (frequent.isNotEmpty) ...['Tes habituels', for (final id in frequent) lib.get(id)],
      if (recent.isNotEmpty || frequent.isNotEmpty) 'Tous les exercices',
      ...list,
    ];

    final content = ListView.builder(
      padding: EdgeInsets.fromLTRB(20, widget.pickMode ? 4 : 20, 20, 28),
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row is Widget) return row;
        if (row is String) {
          return Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text(row, style: PeachText.overline()),
          );
        }
        final e = row as Exercise;
        final idx = i;
        final done = s.timesDone(e.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: PeachCard(
            padding: const EdgeInsets.all(12),
            onTap: () {
              if (widget.pickMode) {
                s.addExerciseToWorkout(e.id);
                Navigator.of(context).pop();
              } else {
                ExerciseDetailScreen.open(context, e.id);
              }
            },
            child: Row(
              children: [
                GestureDetector(
                  onTap: lib.remoteVideo(e) == null && lib.videoFile(e) == null
                      ? null
                      : () => showVideoPreview(context, e),
                  child: ExerciseThumb(exercise: e, index: idx),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(
                        [e.muscle, e.equipment, if (done > 0) 'fait $done fois'].where((x) => x.isNotEmpty).join(' · '),
                        style: const TextStyle(color: Peach.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (lib.videoFile(e) != null)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Icon(Icons.play_circle_outline_rounded, color: Peach.pink, size: 20),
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
        );
      },
    );

    if (!widget.pickMode) return content;
    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text('Ajouter un exercice', style: PeachText.display(size: 20)),
          actions: [
            IconButton(
              tooltip: 'Créer avec Claude',
              onPressed: () => _askClaude(context, s),
              icon: const Icon(Icons.auto_awesome_rounded),
            ),
            IconButton(
              tooltip: 'Créer un exercice',
              onPressed: () async {
                final id = await ExerciseEditorScreen.open(context);
                if (id != null) s.addExerciseToWorkout(id);
                if (id != null && context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        body: content,
      ),
    );
  }
}
