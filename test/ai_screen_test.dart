import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peachy/data/models.dart';
import 'package:peachy/screens/ai_exercise_screen.dart';
import 'package:peachy/screens/planner_screen.dart';
import 'package:peachy/services/claude_service.dart';
import 'package:peachy/state/app_state.dart';
import 'package:peachy/state/exercise_library.dart';
import 'package:peachy/theme/peach_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('clé, question, brouillon relu puis ajouté', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final lib = ExerciseLibrary(prefs: prefs, contentDir: Directory.systemTemp.createTempSync('peachy'));
    final state = AppState(prefs: prefs, library: lib, health: FakeHealth(), notifications: FakeNotifications());
    final keys = ClaudeKeyStore.memory();
    String? question;
    final ai = ExerciseAI(
      client: MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        question = ((body['messages'] as List).first['content'] as List).last['text'] as String;
        final answer = {
          'kind': 'new',
          'existing_id': '',
          'reason': '',
          'machine': '',
          'also_ids': [lib.all.first.id],
          'exercise': {
            'name': 'Abduction debout à la poulie',
            'category': 'fessiers',
            'group': 'moyen',
            'muscle': 'Moyen fessier',
            'equipment': 'Poulie',
            'level': 'inter',
            'description': 'Cible le haut des fesses.',
            'steps': ['Accroche la sangle.', 'Écarte la jambe.'],
            'tips': <String>[],
            'errors': <String>[],
          },
        };
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'stop_reason': 'end_turn',
              'content': [
                {'type': 'text', 'text': jsonEncode(answer)},
              ],
            }),
          ),
          200,
        );
      }),
    );

    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: state),
          ChangeNotifierProvider.value(value: lib),
          Provider.value(value: keys),
          Provider.value(value: ai),
        ],
        child: MaterialApp(
          theme: buildPeachTheme(),
          home: const AiExerciseScreen(initialText: 'abduction poulie'),
        ),
      ),
    );
    await _settle(t);

    // Pas encore de clé : on la colle.
    expect(find.text('Ta clé API Claude'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'sk-ant-test');
    await t.tap(find.text('Enregistrer'));
    await _settle(t);
    expect(await keys.read(), 'sk-ant-test');

    await t.tap(find.text('Demander à Claude'));
    await _settle(t);
    expect(question, contains('abduction poulie'));
    expect(find.text('Abduction debout à la poulie'), findsOneWidget);
    expect(find.text('Aussi sur cette machine'), findsOneWidget);

    await t.scrollUntilVisible(find.text('Relire et ajouter'), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Relire et ajouter'));
    await _settle(t);
    expect(find.text('Nouvel exercice'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Enregistrer'), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Enregistrer'));
    await _settle(t);

    final created = lib.all.where((e) => e.name == 'Abduction debout à la poulie').single;
    expect(created.source, ExerciseSource.custom);
    expect(created.group, MuscleGroup.moyen);
    expect(created.steps, hasLength(2));
  });

  testWidgets('le planificateur propose et enregistre un programme', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final lib = ExerciseLibrary(prefs: prefs, contentDir: Directory.systemTemp.createTempSync('peachy'));
    final state = AppState(prefs: prefs, library: lib, health: FakeHealth(), notifications: FakeNotifications());
    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: state),
          ChangeNotifierProvider.value(value: lib),
        ],
        child: MaterialApp(
          theme: buildPeachTheme(),
          home: Builder(
            builder: (c) => TextButton(onPressed: () => PlannerScreen.open(c), child: const Text('go')),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await _settle(t);
    await t.tap(find.text('4'));
    await _settle(t);
    await t.scrollUntilVisible(find.textContaining('Séance D'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Séance D'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Utiliser ce programme'), 300, scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await _settle(t);
    await t.tap(find.text('Utiliser ce programme'));
    await _settle(t);
    expect(state.customProgram, hasLength(4));
    expect(t.takeException(), isNull);
  });
}
