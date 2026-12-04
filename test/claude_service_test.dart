import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:peachy/data/catalog.dart';
import 'package:peachy/data/models.dart';
import 'package:peachy/services/claude_service.dart';

Map<String, dynamic> _exercise({String name = 'Abduction debout à la poulie', String category = 'fessiers'}) => {
  'name': name,
  'category': category,
  'group': 'moyen',
  'muscle': 'Moyen fessier',
  'equipment': 'Poulie',
  'level': 'inter',
  'description': 'Cible le haut des fesses.',
  'steps': ['Accroche la sangle à ta cheville.', 'Écarte la jambe sur le côté.'],
  'tips': ['Souffle en écartant.'],
  'errors': ['Ne penche pas le buste : reste droite.'],
};

http.Response _reply(Map<String, dynamic> json, {String stop = 'end_turn'}) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'stop_reason': stop,
      'content': [
        {'type': 'thinking', 'thinking': ''},
        {'type': 'text', 'text': jsonEncode(json)},
      ],
    }),
  ),
  200,
);

void main() {
  final library = builtinExercises;
  late Map<String, dynamic> sent;
  late Map<String, String> headers;

  ExerciseAI ai(http.Response Function() respond) {
    final a = ExerciseAI(
      client: MockClient((req) async {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        headers = req.headers;
        return respond();
      }),
    );
    a.newId = () => 'custom_test';
    return a;
  }

  test('envoie la photo, le catalogue et le schéma JSON', () async {
    final a = ai(
      () => _reply({
        'kind': 'new',
        'existing_id': '',
        'reason': '',
        'machine': 'Poulie',
        'also_ids': [],
        'exercise': _exercise(),
      }),
    );
    final photo = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
    final out = await a.ask(apiKey: 'sk-test', library: library, photo: photo);

    expect(headers['x-api-key'], 'sk-test');
    expect(headers['anthropic-version'], ExerciseAI.apiVersion);
    expect(sent['model'], 'claude-opus-5-5');
    final content = (sent['messages'] as List).first['content'] as List;
    expect(content.first['type'], 'image');
    expect(content.first['source']['media_type'], 'image/jpeg');
    expect((sent['system'] as List).first['text'], contains(library.first.id));
    expect(sent['output_config']['format']['type'], 'json_schema');

    expect(out, isA<AiDraft>());
    final d = out as AiDraft;
    expect(d.machine, 'Poulie');
    expect(d.exercise.id, 'custom_test');
    expect(d.exercise.group, MuscleGroup.moyen);
    expect(d.exercise.source, ExerciseSource.custom);
    expect(d.exercise.steps, hasLength(2));
  });

  test('renvoie l’exercice existant et les autres de la même machine', () async {
    final first = library[0], second = library[1];
    final a = ai(
      () => _reply({
        'kind': 'exists',
        'existing_id': first.id,
        'reason': 'Même mouvement.',
        'machine': '',
        'also_ids': [second.id, 'inconnu', first.id],
        'exercise': _exercise(),
      }),
    );
    final out = await a.ask(apiKey: 'k', library: library, text: 'truc');
    expect(out, isA<AiExisting>());
    final e = out as AiExisting;
    expect(e.exercise.id, first.id);
    expect(e.also.map((x) => x.id), [second.id]);
  });

  test('un nom identique à un exercice existant est un doublon, sauf s’il a été écarté', () {
    final twin = library.first;
    final json = {
      'kind': 'new',
      'existing_id': '',
      'reason': '',
      'machine': '',
      'also_ids': [],
      'exercise': _exercise(name: twin.name.toUpperCase()),
    };
    expect(ExerciseAI.read(json, library: library, newId: () => 'x'), isA<AiExisting>());
    expect(ExerciseAI.read(json, library: library, notThese: [twin.id], newId: () => 'x'), isA<AiDraft>());
  });

  test('« exists » vers un exercice écarté devient un nouvel exercice', () {
    final json = {
      'kind': 'exists',
      'existing_id': library.first.id,
      'reason': '',
      'machine': '',
      'also_ids': [],
      'exercise': _exercise(),
    };
    expect(ExerciseAI.read(json, library: library, notThese: [library.first.id], newId: () => 'x'), isA<AiDraft>());
  });

  test('pas de zone booty hors fessiers et jambes', () {
    final json = {
      'kind': 'new',
      'existing_id': '',
      'reason': '',
      'machine': '',
      'also_ids': [],
      'exercise': _exercise(name: 'Rowing à la machine', category: 'dos'),
    };
    final d = ExerciseAI.read(json, library: library, newId: () => 'x') as AiDraft;
    expect(d.exercise.group, isNull);
    expect(d.exercise.category, ExerciseCategory.dos);
  });

  test('erreurs : clé refusée, refus, réponse coupée, demande vide', () async {
    expect(await ai(() => http.Response('{}', 401)).ask(apiKey: 'k', library: library, text: 'a'), isA<AiFailed>());
    expect(
      ((await ai(() => http.Response('{}', 401)).ask(apiKey: 'k', library: library, text: 'a')) as AiFailed).message,
      contains('clé'),
    );
    expect(await ai(() => _reply({}, stop: 'refusal')).ask(apiKey: 'k', library: library, text: 'a'), isA<AiFailed>());
    expect(
      await ai(() => _reply({}, stop: 'max_tokens')).ask(apiKey: 'k', library: library, text: 'a'),
      isA<AiFailed>(),
    );
    expect(await ai(() => _reply({})).ask(apiKey: 'k', library: library), isA<AiUnknown>());
  });

  test('le coffre à clé garde et oublie la clé', () async {
    final keys = ClaudeKeyStore.memory();
    expect(await keys.read(), isNull);
    await keys.write('  sk-ant-123 ');
    expect(await keys.read(), 'sk-ant-123');
    await keys.write(null);
    expect(await keys.read(), isNull);
  });
}
