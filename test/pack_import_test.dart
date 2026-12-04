import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:peachy/data/models.dart';
import 'package:peachy/data/pack_import.dart';
import 'package:peachy/state/exercise_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Petit pack synthétique (aucun contenu réel dans le dépôt).
final _pack = {
  'exercises': [
    {
      'id': 1,
      'title': 'Pont fessier test',
      'category_id': 380,
      'equipment_type': 1,
      'description': 'Description\r\n test',
      'execution_order': ['Étape 1', ' ', 'Étape 2'],
      'warning': '• Point A. \r\n• Point B.',
      'alternative_ids': [2],
      'video_local': '1.mp4',
    },
    {'id': 2, 'title': 'Abductions test', 'category_id': 380, 'equipment_type': null, 'execution_order': []},
    {'id': 3, 'title': 'Leg curl test', 'category_id': 286, 'equipment_type': 5},
    {'id': 4, 'title': 'Tirage test', 'category_id': 104, 'equipment_type': 18},
    {'id': 5, 'title': ''},
  ],
};

void main() {
  test('maps pack fields to exercises', () {
    final list = PackImport.parse(_pack);
    expect(list, hasLength(4), reason: 'empty title skipped');
    final a = list.first;
    expect(a.id, 'pack_1');
    expect(a.category, ExerciseCategory.fessiers);
    expect(a.group, MuscleGroup.grand);
    expect(a.equipment, 'Haltères');
    expect(a.description, 'Description\n test');
    expect(a.steps, ['Étape 1', 'Étape 2']);
    expect(a.errors, ['Point A.', 'Point B.']);
    expect(a.alternatives, ['pack_2']);
    expect(a.videoPath, '1.mp4');
    expect(a.source, ExerciseSource.imported);
    expect(list[1].group, MuscleGroup.moyen);
    expect(list[1].equipment, 'Poids du corps');
    expect(list[1].videoPath, '2.mp4');
    expect(list[2].group, MuscleGroup.ischios);
    expect(list[3].category, ExerciseCategory.dos);
    expect(list[3].group, isNull);
  });

  group('library', () {
    late Directory dir;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      dir = Directory.systemTemp.createTempSync('peachy_pack');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('loads the pack and finds videos on disk', () async {
      File('${dir.path}/exercises.json').writeAsStringSync(jsonEncode(_pack));
      File('${dir.path}/1.mp4').writeAsBytesSync([0, 1, 2]);
      final lib = ExerciseLibrary(prefs: prefs, contentDir: dir);
      final builtins = lib.all.length;
      await lib.loadPack();
      expect(lib.all.length, builtins + 4);
      expect(lib.videoCount, 1);
      expect(lib.videoFile(lib.get('pack_1')), isNotNull);
      expect(lib.videoFile(lib.get('pack_2')), isNull);
    });

    test('create, edit, delete, restore and reset survive a restart', () async {
      File('${dir.path}/exercises.json').writeAsStringSync(jsonEncode(_pack));
      var lib = ExerciseLibrary(prefs: prefs, contentDir: dir);
      await lib.loadPack();

      final id = lib.newId();
      await lib.save(
        Exercise(
          id: id,
          name: 'Mon pont',
          muscle: 'Fessiers',
          equipment: 'Banc',
          steps: const ['Monter'],
          source: ExerciseSource.custom,
        ),
      );
      await lib.save(lib.get('pack_3').copyWith(name: 'Leg curl perso'));
      await lib.delete('hipthrust');

      lib = ExerciseLibrary(prefs: prefs, contentDir: dir);
      await lib.loadPack();
      expect(lib.get(id).name, 'Mon pont');
      expect(lib.all.first.id, id, reason: 'my exercises come first');
      expect(lib.get('pack_3').name, 'Leg curl perso');
      expect(lib.isEdited('pack_3'), isTrue);
      expect(lib.find('hipthrust'), isNull);
      expect(lib.get('hipthrust').name, 'Hip thrust à la barre', reason: 'history keeps the name');
      expect(lib.hiddenExercises.map((e) => e.id), ['hipthrust']);

      await lib.restore('hipthrust');
      await lib.resetEdits('pack_3');
      expect(lib.find('hipthrust'), isNotNull);
      expect(lib.get('pack_3').name, 'Leg curl test');
      await lib.delete(id);
      expect(lib.find(id), isNull);
    });
  });
}
