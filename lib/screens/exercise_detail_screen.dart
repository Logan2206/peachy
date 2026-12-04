import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_thumb.dart';
import '../widgets/exercise_video.dart';
import '../widgets/peach_icons.dart';
import 'body_screen.dart';
import 'exercise_editor_screen.dart';
import 'workout_screen.dart';

/// Fiche exercice : vidéo, zone ciblée, description, étapes, conseils, erreurs, stats.
class ExerciseDetailScreen extends StatelessWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});
  final String exerciseId;

  static Future<void> open(BuildContext context, String id) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exerciseId: id)));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final lib = context.watch<ExerciseLibrary>();
    final ex = lib.get(exerciseId);
    final h = s.history(ex.id);
    final inWorkout = s.isInWorkout(ex.id);
    final last8 = h.length > 8 ? h.sublist(h.length - 8) : h;
    final alternatives = [for (final id in ex.alternatives) ?lib.find(id)];

    return PeachPage(
      title: ex.name,
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Options',
          onSelected: (v) => _menu(context, v, ex, lib),
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Modifier')),
            const PopupMenuItem(value: 'copy', child: Text('Dupliquer')),
            if (lib.isEdited(ex.id)) const PopupMenuItem(value: 'reset', child: Text('Annuler mes modifications')),
            const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
          ],
        ),
      ],
      bottom: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: PeachButton(
            label: inWorkout ? 'Voir ma séance' : 'Ajouter à ma séance',
            icon: inWorkout ? Icons.fitness_center_rounded : Icons.add_rounded,
            onPressed: () {
              if (!inWorkout) s.addExerciseToWorkout(ex.id);
              WorkoutScreen.open(context);
            },
          ),
        ),
      ),
      children: [
        LibraryVideo(exercise: ex),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Tag(ex.category.label),
            if (ex.equipment.isNotEmpty) _Tag(ex.equipment),
            if (ex.level != null) _Tag(ex.level!.label),
            if (ex.source == ExerciseSource.custom) const _Tag('Mon exercice'),
            if (lib.isEdited(ex.id)) const _Tag('Modifié'),
          ],
        ),
        if (ex.group != null)
          PeachCard(
            child: Row(
              children: [
                PeachIcon(
                  PeachSvg.bootyMap(
                    main: ex.group == MuscleGroup.grand ? Peach.pink : Peach.peachLight,
                    side: ex.group == MuscleGroup.moyen ? Peach.pink : Colors.transparent,
                    legs: ex.group == MuscleGroup.ischios || ex.group == MuscleGroup.quadri
                        ? Peach.pinkSoft
                        : Peach.sand,
                  ),
                  size: 96,
                  semanticLabel: 'Zone ciblée : ${ex.group!.label}',
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Zone ciblée', style: PeachText.label(size: 12, color: const Color(0xFFA3304F))),
                      Text(ex.group!.label, style: PeachText.display(size: 20)),
                      if (ex.muscle.isNotEmpty && ex.muscle != ex.group!.label) ...[
                        const SizedBox(height: 4),
                        Text(ex.muscle, style: const TextStyle(color: Peach.muted)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        WorkedMuscles(exercise: ex),
        if (ex.description != null && ex.description!.isNotEmpty)
          PeachCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('En bref'),
                const SizedBox(height: 8),
                Text(ex.description!, style: const TextStyle(height: 1.45)),
              ],
            ),
          ),
        PeachCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Mes stats'),
              const SizedBox(height: 10),
              if (h.isEmpty)
                const Text('Pas encore de données : fais ta première série !', style: TextStyle(color: Peach.muted))
              else ...[
                Row(
                  children: [
                    _Mini('Record', '${formatKg(s.bestKg(ex.id)!)} kg'),
                    _Mini('Dernière', '${formatKg(h.last.kg)} kg'),
                    _Mini('Progrès', '${h.last.kg - h.first.kg >= 0 ? '+' : ''}${formatKg(h.last.kg - h.first.kg)} kg'),
                  ],
                ),
                const SizedBox(height: 12),
                PeachBarChart(
                  values: last8.map((x) => x.kg).toList(),
                  labels: last8.map((x) => DateFormat('d/M').format(x.date)).toList(),
                  height: 100,
                ),
              ],
              if (s.coachFor(ex.id) case final tip?) ...[
                const SizedBox(height: 10),
                Text(
                  'Prochaine fois : ${tip.kg > 0 ? '${formatKg(tip.kg)} kg × ' : ''}${tip.reps}. ${tip.why}',
                  style: const TextStyle(color: Peach.leafDark, fontWeight: FontWeight.w700),
                ),
              ],
              const Divider(color: Peach.lineSoft, height: 24),
              InkWell(
                onTap: () => editMachineSetting(context, ex.id, ex.name),
                child: Row(
                  children: [
                    const Icon(Icons.tune_rounded, color: Peach.brick, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.machineSettings[ex.id] == null
                            ? 'Noter mes réglages de machine'
                            : 'Réglages : ${s.machineSettings[ex.id]}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Peach.brick),
                      ),
                    ),
                    const Icon(Icons.edit_rounded, size: 18, color: Peach.muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (ex.steps.isNotEmpty) _ListCard(title: 'Comment faire', items: ex.steps, numbered: true),
        if (ex.tips.isNotEmpty)
          _ListCard(title: 'Conseils de pro', items: ex.tips, icon: Icons.favorite_rounded, color: Peach.pink),
        if (ex.errors.isNotEmpty)
          _ListCard(title: 'Attention', items: ex.errors, icon: Icons.priority_high_rounded, color: Peach.brick),
        if (alternatives.isNotEmpty) ...[
          const SectionTitle('Alternatives'),
          for (final (i, a) in alternatives.indexed)
            PeachCard(
              padding: const EdgeInsets.all(10),
              onTap: () =>
                  Navigator.of(context)
                      .pushReplacement(MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exerciseId: a.id))),
              child: Row(
                children: [
                  ExerciseThumb(exercise: a, size: 44, index: i),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(a.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Peach.muted),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _menu(BuildContext context, String v, Exercise ex, ExerciseLibrary lib) async {
    switch (v) {
      case 'edit':
        await ExerciseEditorScreen.open(context, exercise: ex);
      case 'copy':
        await ExerciseEditorScreen.open(
          context,
          exercise: ex.copyWith(id: lib.newId(), name: '${ex.name} (copie)', source: ExerciseSource.custom),
          isNew: true,
        );
      case 'reset':
        await lib.resetEdits(ex.id);
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text('Supprimer « ${ex.name} » ?'),
            content: const Text(
              'Il disparaît de la bibliothèque. Tes séances passées le gardent, et tu peux le restaurer depuis Profil › Ma base d’exercices.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
            ],
          ),
        );
        if (ok == true) {
          await lib.delete(ex.id);
          if (context.mounted) Navigator.of(context).pop();
        }
    }
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(color: Peach.peachPale, borderRadius: BorderRadius.circular(999)),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Peach.brick),
    ),
  );
}

class _Mini extends StatelessWidget {
  const _Mini(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: PeachText.label(size: 12)),
        Text(value, style: PeachText.display(size: 18)),
      ],
    ),
  );
}

class _ListCard extends StatelessWidget {
  const _ListCard({required this.title, required this.items, this.numbered = false, this.icon, this.color});

  final String title;
  final List<String> items;
  final bool numbered;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => PeachCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title),
        for (final (i, t) in items.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (numbered)
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Peach.accent, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  )
                else
                  Icon(icon, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(child: Text(t, style: const TextStyle(height: 1.4))),
              ],
            ),
          ),
      ],
    ),
  );
}
