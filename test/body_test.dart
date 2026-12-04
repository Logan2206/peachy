import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peachy/data/catalog.dart';
import 'package:peachy/data/models.dart';
import 'package:peachy/data/muscles.dart';
import 'package:peachy/data/pack_import.dart';
import 'package:peachy/screens/body_screen.dart';
import 'package:peachy/state/app_state.dart';
import 'package:peachy/state/exercise_library.dart';
import 'package:peachy/theme/peach_theme.dart';
import 'package:peachy/widgets/body_map.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  test('les muscles de la base importée sont lus', () {
    final list = PackImport.parse({
      'exercises': [
        {
          'id': 1,
          'title': 'Hip thrust test',
          'category_id': 380,
          'analytics_muscles_values': [
            {'muscle_id': 58, 'percentage': 100.0},
            {'muscle_id': 71, 'percentage': 40.0},
            {'muscle_id': 59, 'percentage': 10.0},
            {'muscle_id': 999, 'percentage': 80.0},
          ],
        },
      ],
    });
    final e = list.single;
    expect(e.muscles, {Muscle.grandFessier: 100, Muscle.ischios: 40, Muscle.moyenFessier: 10});
    expect(e.worked, [(Muscle.grandFessier, 100), (Muscle.ischios, 40)], reason: 'moins de 25 % ne compte pas');
    expect(Exercise.fromJson(e.toJson()).muscles, e.muscles);
  });

  test('chaque exercice de Peachy a des muscles travaillés', () {
    for (final e in builtinExercises) {
      expect(e.worked, isNotEmpty, reason: e.name);
    }
    final hip = builtinExercises.firstWhere((e) => e.id == 'hipthrust');
    expect(hip.worked.first.$1, Muscle.grandFessier);
  });

  test('chaque muscle dessiné se touche à sa place', () {
    const size = Size(200, 440);
    for (final view in BodyView.values) {
      for (final (m, path) in BodyShapes.regions(view)) {
        final b = path.getBounds();
        var hit = false;
        for (var x = b.left; x <= b.right && !hit; x += 2) {
          for (var y = b.top; y <= b.bottom && !hit; y += 2) {
            hit = BodyMap.hit(view, size, Offset(x, y)) == m;
          }
        }
        expect(hit, isTrue, reason: '${m.label} ($view)');
      }
    }
  });

  testWidgets('le pantin s’éclaire après une séance et ouvre la fiche du muscle', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var now = DateTime(2026, 12, 4, 18);
    final lib = ExerciseLibrary(prefs: prefs, contentDir: Directory.systemTemp.createTempSync('peachy'));
    final s = AppState(
      prefs: prefs,
      library: lib,
      health: FakeHealth(),
      notifications: FakeNotifications(),
      clock: () => now,
    );
    expect(s.fatigue(), isEmpty);
    s.startFree();
    s.addExerciseToWorkout('hipthrust');
    final sets = s.active!.entries.first.sets;
    for (var i = 0; i < sets.length; i++) {
      s.updateSet(0, i, kg: 60, reps: 10);
      if (!sets[i].done) s.toggleSet(0, i);
    }
    now = now.add(const Duration(minutes: 40));
    await s.finishWorkout(mood: Mood.ok);
    final f = s.fatigue();
    expect(f[Muscle.grandFessier]!, greaterThan(0.3));
    expect(f[Muscle.biceps], isNull);
    now = now.add(const Duration(hours: 80));
    expect(s.fatigue(), isEmpty, reason: 'tout est récupéré après 3 jours');
    now = now.subtract(const Duration(hours: 80));

    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: s),
          ChangeNotifierProvider.value(value: lib),
        ],
        child: MaterialApp(theme: buildPeachTheme(), home: const BodyScreen()),
      ),
    );
    await t.pump();
    expect(find.text('Mon corps'), findsOneWidget);
    expect(
      find.textContaining('Travaillé').evaluate().isNotEmpty ||
          find.textContaining('récupération').evaluate().isNotEmpty,
      isTrue,
    );

    await t.tap(find.text('Grand fessier').first);
    await t.pumpAndSettle();
    expect(find.text('À quoi il sert'), findsOneWidget);
    await t.scrollUntilVisible(
      find.textContaining('Exercices qui le ciblent'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('Exercices qui le ciblent'), findsOneWidget);
  });
}
