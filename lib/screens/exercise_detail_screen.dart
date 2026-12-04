import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';
import 'workout_screen.dart';

/// Fiche exercice : vidéo, zone ciblée, étapes, conseils, erreurs, stats.
class ExerciseDetailScreen extends StatelessWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});
  final String exerciseId;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ex = exerciseById[exerciseId]!;
    final h = s.history(ex.id);
    final inWorkout = s.isInWorkout(ex.id);
    final last8 = h.length > 8 ? h.sublist(h.length - 8) : h;

    return PeachPage(
      title: ex.name,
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
        MediaPlaceholder(label: ex.videoUrl == null ? '[Vidéo de démonstration]' : 'Lire la vidéo'),
        Wrap(spacing: 8, runSpacing: 8, children: [_Tag(ex.muscle), _Tag(ex.equipment), _Tag(ex.level.label)]),
        PeachCard(
          child: Row(
            children: [
              PeachIcon(
                PeachSvg.bootyMap(
                  main: ex.group == MuscleGroup.grand ? Peach.pink : Peach.peachLight,
                  side: ex.group == MuscleGroup.moyen ? Peach.pink : Colors.transparent,
                  legs: ex.group == MuscleGroup.ischios || ex.group == MuscleGroup.quadri ? Peach.pinkSoft : Peach.sand,
                ),
                size: 96,
                semanticLabel: 'Zone ciblée : ${ex.muscle}',
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Zone ciblée', style: PeachText.label(size: 12, color: const Color(0xFFA3304F))),
                    Text(ex.muscle, style: PeachText.display(size: 20)),
                    if (ex.group.label != ex.muscle) ...[
                      const SizedBox(height: 4),
                      Text('Muscle principal : ${ex.group.label}', style: const TextStyle(color: Peach.muted)),
                    ],
                  ],
                ),
              ),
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
            ],
          ),
        ),
        _ListCard(title: 'Comment faire', items: ex.steps, numbered: true),
        _ListCard(title: 'Conseils de pro', items: ex.tips, icon: Icons.favorite_rounded, color: Peach.pink),
        _ListCard(title: 'Erreurs fréquentes', items: ex.errors, icon: Icons.close_rounded, color: Peach.brick),
      ],
    );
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
