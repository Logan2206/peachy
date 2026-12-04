import 'dart:math';

import '../data/models.dart';
import '../data/text_utils.dart';

enum PlanGoal {
  galber('Galber', 3, 12),
  volume('Prendre du volume', 4, 10),
  force('Gagner en force', 4, 6),
  tonifier('Tonifier', 3, 15);

  const PlanGoal(this.label, this.sets, this.reps);
  final String label;
  final int sets;
  final int reps;
}

enum Fragile {
  aucune('Aucune'),
  genoux('Genoux'),
  dos('Bas du dos'),
  hanches('Hanches');

  const Fragile(this.label);
  final String label;

  /// Mots qui signalent un exercice à éviter pour cette zone.
  List<String> get avoid => switch (this) {
    Fragile.aucune => const [],
    Fragile.genoux => const [
      'fente',
      'saut',
      'jump',
      'pistol',
      'bulgare',
      'leg extension',
      'extension des jambes',
      'step',
    ],
    Fragile.dos => const ['souleve', 'deadlift', 'good morning', 'roumain', 'squat a la barre', 'squat barre', 'rdl'],
    Fragile.hanches => const ['sumo', 'grand ecart', 'adduct', 'squat profond'],
  };
}

class PlanInput {
  const PlanInput({
    this.goal = PlanGoal.galber,
    this.days = 3,
    this.minutes = 45,
    this.level = Level.inter,
    this.focus = const {MuscleGroup.grand},
    this.fragile = Fragile.aucune,
    this.seed = 0,
  });

  final PlanGoal goal;
  final int days;
  final int minutes;
  final Level level;
  final Set<MuscleGroup> focus;
  final Fragile fragile;

  /// Change le tirage (bouton « Autre proposition »).
  final int seed;

  PlanInput copyWith({
    PlanGoal? goal,
    int? days,
    int? minutes,
    Level? level,
    Set<MuscleGroup>? focus,
    Fragile? fragile,
    int? seed,
  }) => PlanInput(
    goal: goal ?? this.goal,
    days: days ?? this.days,
    minutes: minutes ?? this.minutes,
    level: level ?? this.level,
    focus: focus ?? this.focus,
    fragile: fragile ?? this.fragile,
    seed: seed ?? this.seed,
  );
}

/// Le planificateur de programme (comme celui d'Orbit) : objectif, jours,
/// temps, niveau, zones à travailler en priorité et zone fragile.
class Planner {
  static const _compound = ['hip thrust', 'squat', 'souleve', 'fente', 'presse', 'bulgare', 'pont', 'good morning'];

  static bool isCompound(Exercise e) {
    final n = foldText(e.name);
    return _compound.any(n.contains);
  }

  static int exercisesFor(int minutes) => minutes <= 30
      ? 4
      : minutes <= 45
      ? 5
      : 6;

  static List<Exercise> pool(PlanInput input, List<Exercise> library) {
    final avoid = input.fragile.avoid;
    return [
      for (final e in library)
        if (e.group != null &&
            (e.category == ExerciseCategory.fessiers || e.category == ExerciseCategory.jambes) &&
            !(input.level == Level.debut && e.level == Level.confirmee) &&
            !avoid.any((w) => foldText('${e.name} ${e.id}').contains(w)))
          e,
    ];
  }

  static List<ProgramSession> build(PlanInput input, List<Exercise> library) {
    final rnd = Random(input.seed);
    final candidates = pool(input, library);
    if (candidates.isEmpty) return [];
    // Les exercices de Peachy et ceux avec une fiche complète d'abord, puis le reste mélangé.
    final byZone = <MuscleGroup, List<Exercise>>{};
    for (final g in MuscleGroup.values) {
      final list = candidates.where((e) => e.group == g).toList()..shuffle(rnd);
      list.sort((a, b) => _rank(a).compareTo(_rank(b)));
      byZone[g] = list;
    }
    final used = <String, int>{};
    final perSession = exercisesFor(input.minutes);
    // Les zones prioritaires reviennent deux fois plus souvent.
    final focus = input.focus.isEmpty ? {MuscleGroup.grand} : input.focus;
    final rotation = [
      for (final g in MuscleGroup.values) ...[g, if (focus.contains(g)) g],
    ];
    final sessions = <ProgramSession>[];
    for (var d = 0; d < input.days; d++) {
      final chosen = <Exercise>[];
      // 1. Un gros mouvement pour ouvrir la séance, en alternant les zones prioritaires.
      final leadZones = [...focus.where((g) => g != MuscleGroup.moyen), MuscleGroup.grand];
      final leadZone = leadZones[d % leadZones.length];
      final lead = _pick(byZone[leadZone]!, used, chosen, compound: true) ?? _pick(byZone[leadZone]!, used, chosen);
      if (lead != null) chosen.add(lead);
      // 2. Le reste en tournant sur les zones.
      var i = d;
      var guard = 0;
      while (chosen.length < perSession && guard++ < 40) {
        final zone = rotation[i++ % rotation.length];
        final e = _pick(byZone[zone]!, used, chosen);
        if (e != null) chosen.add(e);
      }
      for (final e in chosen) {
        used[e.id] = (used[e.id] ?? 0) + 1;
      }
      final letter = String.fromCharCode(65 + d);
      final zones = <String>{for (final e in chosen) e.group!.label};
      sessions.add(
        ProgramSession(
          id: 'plan_$letter',
          letter: letter,
          name: 'Séance $letter · ${zones.take(2).join(' & ')}',
          minutes: input.minutes,
          exercises: [
            for (final (k, e) in chosen.indexed)
              PlannedExercise(e.id, sets: _sets(input, k == 0 && isCompound(e)), reps: _reps(input, e)),
          ],
        ),
      );
    }
    return sessions;
  }

  static int _rank(Exercise e) => switch (e.source) {
    ExerciseSource.builtin => 0,
    ExerciseSource.custom => 1,
    ExerciseSource.imported => e.steps.isEmpty ? 3 : 2,
  };

  static Exercise? _pick(List<Exercise> list, Map<String, int> used, List<Exercise> chosen, {bool compound = false}) {
    Exercise? best;
    for (final e in list) {
      if (chosen.any((c) => c.id == e.id)) continue;
      if (compound && !isCompound(e)) continue;
      if (best == null || (used[e.id] ?? 0) < (used[best.id] ?? 0)) best = e;
      if ((used[e.id] ?? 0) == 0) return e;
    }
    return best;
  }

  static int _sets(PlanInput input, bool lead) {
    final base = input.level == Level.debut ? min(input.goal.sets, 3) : input.goal.sets;
    return lead && input.goal != PlanGoal.tonifier ? base + 1 : base;
  }

  static int _reps(PlanInput input, Exercise e) {
    final r = input.goal.reps;
    if (isCompound(e)) return r;
    // Isolation et moyen fessier : un peu plus de reps.
    return e.group == MuscleGroup.moyen ? max(r + 3, 15) : r + 2;
  }
}
