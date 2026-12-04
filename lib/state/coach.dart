import '../data/models.dart';

/// Ce que le coach propose pour la prochaine fois sur un exercice.
class CoachTip {
  const CoachTip({required this.kg, required this.reps, required this.why, required this.last, this.change = 0});

  final double kg;
  final int reps;

  /// Une phrase : pourquoi cette charge.
  final String why;

  /// La dernière fois, en clair : « 40 kg × 12 · 12 · 10 ».
  final String last;

  /// +1 : on monte, 0 : on garde, -1 : on allège.
  final int change;
}

/// Le coach de charge (double progression), comme dans Orbit :
/// toutes les séries au nombre de reps visé → on monte la charge ;
/// sinon on garde la charge et on vise plus de reps ;
/// bloquée 3 séances de suite → on allège de 10 % pour repartir.
class Coach {
  static double stepFor(String equipment, double kg) {
    final e = equipment.toLowerCase();
    if (e.contains('haltère') || e.contains('kettlebell')) return 1;
    return 2.5;
  }

  static double round(double kg, double step) => step <= 0 ? kg : (kg / step).round() * step;

  /// Toutes les séries de travail d'un exercice, de la plus récente à la plus ancienne.
  static List<ExerciseEntry> history(List<WorkoutLog> logs, String exerciseId) => [
    for (final l in logs)
      for (final e in l.entries)
        if (e.exerciseId == exerciseId && e.workSets.any((s) => s.done)) e,
  ];

  static String describe(ExerciseEntry e) {
    final sets = e.workSets.where((s) => s.done).toList();
    if (sets.isEmpty) return '';
    final top = e.bestKg;
    final reps = sets.where((s) => s.kg == top).map((s) => s.reps).join(' · ');
    return top > 0 ? '${_kg(top)} kg × $reps' : '$reps reps';
  }

  static CoachTip? suggest(List<WorkoutLog> logs, Exercise exercise, {int? targetReps}) {
    final past = history(logs, exercise.id);
    if (past.isEmpty) return null;
    final last = past.first;
    final top = last.bestKg;
    final atTop = last.workSets.where((s) => s.done && s.kg == top).toList();
    final target = targetReps ?? atTop.map((s) => s.reps).reduce((a, b) => a > b ? a : b);
    final allHit = atTop.every((s) => s.reps >= target);
    final summary = describe(last);

    if (top <= 0) {
      // Poids du corps ou élastique : on progresse en reps.
      return allHit
          ? CoachTip(kg: 0, reps: target + 2, why: 'Tout validé : ajoute 2 reps.', last: summary, change: 1)
          : CoachTip(kg: 0, reps: target, why: 'Vise $target reps sur chaque série.', last: summary);
    }
    final step = stepFor(exercise.equipment, top);
    if (allHit) {
      return CoachTip(
        kg: top + step,
        reps: target,
        why: 'Toutes tes séries validées : +${_kg(step)} kg.',
        last: summary,
        change: 1,
      );
    }
    // Bloquée trois fois de suite à la même charge ?
    var stuck = 0;
    for (final e in past.take(3)) {
      final sets = e.workSets.where((s) => s.done && s.kg == e.bestKg);
      if (e.bestKg == top && sets.any((s) => s.reps < target)) stuck++;
    }
    if (stuck >= 3) {
      final lighter = round(top * 0.9, step);
      return CoachTip(
        kg: lighter,
        reps: target,
        why: 'Bloquée 3 fois à ${_kg(top)} kg : on allège un peu pour mieux repartir.',
        last: summary,
        change: -1,
      );
    }
    return CoachTip(kg: top, reps: target, why: 'Garde ${_kg(top)} kg et vise $target reps partout.', last: summary);
  }

  /// Séries d'échauffement avant une charge de travail (rien sous 20 kg).
  static List<SetEntry> warmups(double workKg, String equipment) {
    if (workKg < 20) return [];
    final step = stepFor(equipment, workKg);
    return [
      SetEntry(kg: round(workKg * 0.5, step), reps: 10, warmup: true),
      SetEntry(kg: round(workKg * 0.75, step), reps: 5, warmup: true),
    ];
  }

  /// 1RM estimé (Epley), pour comparer des séries à reps différentes.
  static double oneRepMax(double kg, int reps) => reps <= 1 ? kg : kg * (1 + reps / 30);

  static String _kg(double kg) {
    final s = kg == kg.roundToDouble() ? kg.toStringAsFixed(0) : kg.toStringAsFixed(1);
    return s.replaceAll('.', ',');
  }
}
