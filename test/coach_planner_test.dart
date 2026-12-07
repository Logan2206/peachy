import 'package:flutter_test/flutter_test.dart';
import 'package:peachy/data/catalog.dart';
import 'package:peachy/data/models.dart';
import 'package:peachy/state/coach.dart';
import 'package:peachy/state/planner.dart';

WorkoutLog _log(int day, String id, double kg, List<int> reps, {bool warmup = false}) => WorkoutLog(
  id: 'l$day',
  name: 'Séance',
  start: DateTime(2026, 11, day, 18),
  end: DateTime(2026, 11, day, 19),
  entries: [
    ExerciseEntry(
      exerciseId: id,
      sets: [
        if (warmup) SetEntry(kg: kg / 2, reps: 10, done: true, warmup: true),
        for (final r in reps) SetEntry(kg: kg, reps: r, done: true),
      ],
    ),
  ],
);

void main() {
  final hip = builtinExercises.firstWhere((e) => e.id == 'hipthrust');
  final bulgare = builtinExercises.firstWhere((e) => e.id == 'bulgare');

  group('coach', () {
    test('pas d’historique, pas de conseil', () => expect(Coach.suggest([], hip), isNull));

    test('tout validé : on monte la charge', () {
      final tip = Coach.suggest(
        [
          _log(10, 'hipthrust', 40, [8, 8, 8, 8], warmup: true),
        ],
        hip,
        targetReps: 8,
      )!;
      expect(tip.kg, 42.5);
      expect(tip.change, 1);
      expect(tip.last, '40 kg × 8 · 8 · 8 · 8');
    });

    test('haltères : on monte d’un kilo', () {
      final tip = Coach.suggest(
        [
          _log(10, 'bulgare', 10, [10, 10, 10]),
        ],
        bulgare,
        targetReps: 10,
      )!;
      expect(tip.kg, 11);
    });

    test('raté : on garde, bloquée 3 fois : on allège', () {
      final once = [
        _log(10, 'hipthrust', 40, [8, 7, 6]),
      ];
      expect(Coach.suggest(once, hip, targetReps: 8)!.kg, 40);
      final stuck = [
        _log(14, 'hipthrust', 40, [8, 7, 6]),
        _log(12, 'hipthrust', 40, [8, 6, 6]),
        _log(10, 'hipthrust', 40, [7, 7, 6]),
      ];
      final tip = Coach.suggest(stuck, hip, targetReps: 8)!;
      expect(tip.kg, 35);
      expect(tip.change, -1);
    });

    test('échauffement : 50 % et 75 %, rien sous 20 kg', () {
      final w = Coach.warmups(60, 'Barre');
      expect(w.map((s) => s.kg), [30, 45]);
      expect(w.every((s) => s.warmup), isTrue);
      expect(Coach.warmups(15, 'Barre'), isEmpty);
    });

    test('les échauffements ne comptent pas dans le volume ni le record', () {
      final e = _log(10, 'hipthrust', 40, [8], warmup: true).entries.first;
      expect(e.volume, 320);
      expect(e.bestKg, 40);
    });
  });

  group('planificateur', () {
    test('respecte jours, durée et objectif', () {
      final plan = Planner.build(const PlanInput(days: 3, minutes: 30, goal: PlanGoal.force), builtinExercises);
      expect(plan, hasLength(3));
      for (final p in plan) {
        expect(p.exercises, hasLength(4));
        expect(p.exercises.map((e) => e.exerciseId).toSet(), hasLength(4));
        expect(p.exercises.first.reps, 6);
      }
      expect(plan.map((p) => p.letter), ['A', 'B', 'C']);
    });

    test('genoux fragiles : pas de fentes ni de bulgare', () {
      final plan = Planner.build(const PlanInput(days: 4, fragile: Fragile.genoux), builtinExercises);
      final ids = {for (final p in plan) ...p.exercises.map((e) => e.exerciseId)};
      expect(ids.intersection({'fentes', 'bulgare', 'stepup'}), isEmpty);
    });

    test('le programme se sauvegarde en JSON', () {
      final plan = Planner.build(const PlanInput(), builtinExercises);
      final back = ProgramSession.fromJson(plan.first.toJson());
      expect(back.name, plan.first.name);
      expect(back.exercises.map((e) => e.target), plan.first.exercises.map((e) => e.target));
    });
  });
}
