import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:peachy/data/catalog.dart';
import 'package:peachy/data/models.dart';
import 'package:peachy/data/starting_loads.dart';
import 'package:peachy/state/app_state.dart';
import 'package:peachy/state/exercise_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late SharedPreferences prefs;
  late FakeHealth health;
  late FakeNotifications notifs;
  var now = DateTime(2026, 12, 2, 18); // mercredi

  AppState make() => AppState(
    prefs: prefs,
    library: ExerciseLibrary(prefs: prefs, contentDir: Directory.systemTemp),
    health: health,
    notifications: notifs,
    clock: () => now,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    health = FakeHealth();
    notifs = FakeNotifications();
    now = DateTime(2026, 12, 2, 18);
  });

  Future<WorkoutLog> doSession(AppState s, {double hipKg = 90, String program = 'A'}) async {
    s.startProgram(programs.firstWhere((p) => p.id == program));
    final hip = s.active!.entries.indexWhere((e) => e.exerciseId == 'hipthrust');
    if (hip >= 0) {
      for (var i = 0; i < s.active!.entries[hip].sets.length; i++) {
        s.updateSet(hip, i, kg: hipKg, reps: 8);
        s.toggleSet(hip, i);
      }
    } else {
      s.updateSet(0, 0, kg: 20, reps: 10);
      s.toggleSet(0, 0);
    }
    now = now.add(const Duration(minutes: 50));
    return s.finishWorkout(mood: Mood.ok);
  }

  test('onboarding saves profile and schedules reminders', () async {
    final s = make();
    expect(s.profile.onboarded, isFalse);
    await s.completeOnboarding(firstName: ' Léa ', goals: {'force'}, level: Level.debut);
    expect(s.profile.firstName, 'Léa');
    expect(notifs.reminderDays, {1, 3, 5});
    final reloaded = make();
    expect(reloaded.profile.onboarded, isTrue);
    expect(reloaded.profile.level, Level.debut);
  });

  test('a finished workout keeps only done sets and computes volume', () async {
    final s = make();
    s.startProgram(programs.first);
    expect(s.active!.totalSets, programs.first.totalSets);
    s.updateSet(0, 0, kg: 100, reps: 8);
    s.toggleSet(0, 0);
    expect(notifs.restScheduled, hasLength(1), reason: 'rest timer notifies the watch');
    expect(s.restRemaining, s.profile.restSeconds);
    now = now.add(const Duration(minutes: 40));
    final log = await s.finishWorkout();
    expect(log.volume, 800);
    expect(log.entries, hasLength(1));
    expect(log.entries.single.sets, hasLength(1));
    expect(s.active, isNull);
    expect(s.restRemaining, 0);
    // Persisted
    final reloaded = make();
    expect(reloaded.logs.single.volume, 800);
  });

  test('active workout survives an app restart', () async {
    final s = make();
    s.startProgram(programs.first);
    s.updateSet(0, 1, kg: 42.5);
    final reloaded = make();
    expect(reloaded.active, isNotNull);
    expect(reloaded.active!.entries.first.sets[1].kg, 42.5);
  });

  test('records, history and next program rotation', () async {
    final s = make();
    await doSession(s, hipKg: 90);
    expect(s.nextProgram.id, 'B');
    now = now.add(const Duration(days: 2));
    s.startProgram(programs.first);
    final first = s.active!.entries[0].sets.indexWhere((x) => !x.warmup);
    expect(first, 2, reason: 'deux séries d’échauffement avant le hip thrust');
    s.updateSet(0, first, kg: 100, reps: 6);
    s.toggleSet(0, first);
    expect(s.isRecordSet(0, first), isTrue);
    expect(s.sessionRecords().single.kg, 100);
    expect(s.sessionRecords().single.previous, 90);
    await s.finishWorkout();
    expect(s.history('hipthrust').map((h) => h.kg), [90, 100]);
    expect(s.bestKg('hipthrust'), 100);
    expect(s.lastKg('hipthrust'), 100);
    expect(s.badges().firstWhere((b) => b.title.startsWith('Pêche d’or')).unlocked, isTrue);
  });

  test('the coach prefills the next weight, with warm-ups', () async {
    final s = make();
    await doSession(s, hipKg: 85);
    now = now.add(const Duration(days: 2));
    s.startProgram(programs.first);
    final sets = s.active!.entries.first.sets;
    expect(sets.where((x) => x.warmup).map((x) => x.kg), [45, 65]);
    expect(sets.where((x) => !x.warmup).first.kg, 87.5, reason: 'toutes les séries validées : +2,5 kg');
    expect(s.coachFor('hipthrust', targetReps: 8)!.change, 1);
  });

  test('machine settings and custom program are kept', () async {
    final s = make();
    await s.setMachineSetting('abduction', 'Siège 4');
    await s.saveCustomProgram([programs[2], programs[0]], 'Mon programme');
    expect(s.nextProgram.id, 'C');
    final r = make();
    expect(r.machineSettings['abduction'], 'Siège 4');
    expect(r.activePrograms.map((p) => p.id), ['C', 'A']);
    expect(r.programLabel, 'Mon programme');
    await r.clearCustomProgram();
    expect(make().customProgram, isNull);
  });

  test('week view, streak and calendar', () async {
    final s = make();
    s.profile.weeklyTarget = 1;
    // Semaine précédente
    now = DateTime(2026, 11, 25, 18);
    await doSession(s);
    now = DateTime(2026, 12, 2, 18);
    await doSession(s);
    expect(s.weekDone(), [false, false, true, false, false, false, false]);
    expect(s.trainedToday, isTrue);
    expect(s.weekStreak, 2);
    expect(s.trainedDaysIn(2026, 11), {25});
  });

  test('watch data is imported when the watch is linked', () async {
    final s = make();
    await s.linkWatch();
    expect(s.profile.watchLinked, isTrue);
    health.stats = const WatchStats(minutes: 52, avgHr: 128, kcal: 310);
    final log = await doSession(s);
    expect(log.watch!.avgHr, 128);
    expect(make().logs.first.watch!.kcal, 310);
  });

  test('watch data can be fetched later when sync is late', () async {
    final s = make();
    await s.linkWatch();
    final log = await doSession(s);
    expect(log.watch, isNull);
    health.stats = const WatchStats(minutes: 50, avgHr: 120);
    expect(await s.refreshWatchData(log), isTrue);
    expect(s.logs.first.watch!.minutes, 50);
  });

  test('turning reminders off cancels them', () async {
    final s = make();
    await s.setReminders(on: false);
    expect(notifs.remindersCancelled, isTrue);
  });

  test('free workout and adding exercises', () async {
    final s = make();
    s.addExerciseToWorkout('kickback');
    expect(s.active!.name, 'Séance libre');
    s.addExerciseToWorkout('kickback');
    expect(s.active!.entries, hasLength(1));
    s.addSet(0);
    expect(s.active!.entries.first.sets, hasLength(4));
    s.removeSet(0, 0);
    s.removeExercise(0);
    expect(s.active!.entries, isEmpty);
    s.cancelWorkout();
    expect(s.active, isNull);
  });

  test('rappel de la série d’avant, série par série, et types de série', () async {
    final s = make();
    s.startProgram(programs.firstWhere((p) => p.id == 'A'));
    final hip = s.active!.entries.indexWhere((e) => e.exerciseId == 'hipthrust');
    final sets = s.active!.entries[hip].sets;
    final work = [
      for (var i = 0; i < sets.length; i++)
        if (!sets[i].warmup) i,
    ];
    for (final (k, i) in work.indexed) {
      s.updateSet(hip, i, kg: 80 + k * 5.0, reps: 10 - k);
      s.toggleSet(hip, i);
    }
    s.setType(hip, work.last, SetType.echec);
    expect(s.previousSet(hip, work.first), isNull, reason: 'première fois');
    now = now.add(const Duration(minutes: 50));
    await s.finishWorkout(mood: Mood.ok);
    expect(s.logs.first.entries.firstWhere((e) => e.exerciseId == 'hipthrust').sets.last.type, SetType.echec);

    now = now.add(const Duration(days: 2));
    s.startProgram(programs.firstWhere((p) => p.id == 'A'));
    final h2 = s.active!.entries.indexWhere((e) => e.exerciseId == 'hipthrust');
    final sets2 = s.active!.entries[h2].sets;
    final work2 = [
      for (var i = 0; i < sets2.length; i++)
        if (!sets2[i].warmup) i,
    ];
    expect(s.previousSet(h2, work2[0])!.kg, 80);
    expect(s.previousSet(h2, work2[1])!.kg, 85);
    expect(s.previousSet(h2, work2[1])!.reps, 9);

    // Une dégressive juste après : repos court.
    s.setType(h2, work2[1], SetType.degressive);
    s.toggleSet(h2, work2[0]);
    expect(s.restRemaining, 10);
  });

  test('exercices récents et habituels pour l’ajout rapide', () async {
    final s = make();
    expect(s.recentExercises(), isEmpty);
    await doSession(s, program: 'A');
    now = now.add(const Duration(days: 1));
    await doSession(s, program: 'A');
    now = now.add(const Duration(days: 1));
    s.startFree();
    s.addExerciseToWorkout('monster');
    s.updateSet(0, 0, kg: 0, reps: 12);
    s.toggleSet(0, 0);
    now = now.add(const Duration(minutes: 30));
    await s.finishWorkout(mood: Mood.ok);
    expect(s.recentExercises().first, 'monster');
    expect(s.frequentExercises(), contains('hipthrust'));
    expect(s.frequentExercises(), isNot(contains('monster')), reason: 'une seule séance');
    expect(s.timesDone('hipthrust'), 2);
  });

  test('charges de départ : machines, « Avant » et coach, sans compter comme une séance', () async {
    final s = make();
    await s.addStartingLoads();
    await s.addStartingLoads();
    expect(s.baseline, hasLength(1), reason: 'une seule fois');
    expect(s.logs, isEmpty);
    expect(s.weekLogs, isEmpty);
    expect(s.fatigue(), isEmpty);
    expect(s.library.find('lisa_hip_abduction')!.name, 'Hip Abduction');
    expect(s.library.remoteVideo(s.library.get('lisa_hip_abduction')), '218.mp4');
    expect(s.machineSettings['lisa_leg_extension'], contains('15 kg par jambe'));
    expect(s.frequentExercises(limit: 16), hasLength(StartingLoads.all.length));
    expect(s.recentExercises(), isEmpty);

    s.startFree();
    s.addExerciseToWorkout('lisa_hip_abduction');
    final sets = s.active!.entries.first.sets;
    expect(sets.first.kg, 75, reason: 'tout validé à 72,5 kg : le coach monte');
    expect(s.previousSet(0, 0)!.kg, 72.5);
    s.addExerciseToWorkout('lisa_biceps_curl');
    expect(s.previousSet(1, 2)!.kg, 13);
    // Atteindre la charge de départ n'est pas un record.
    s.updateSet(1, 0, kg: 13, reps: 10);
    s.toggleSet(1, 0);
    expect(s.isRecordSet(1, 0), isFalse);

    final reloaded = make();
    expect(reloaded.hasStartingLoads, isTrue);
  });

  test('formatting helpers', () {
    expect(formatKg(12.5), '12,5');
    expect(formatKg(100), '100');
    expect(formatThousands(11060), '11 060');
  });
}
