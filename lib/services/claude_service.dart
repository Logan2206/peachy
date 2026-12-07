import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../data/models.dart';
import '../data/text_utils.dart';

/// La clé API Anthropic de l'utilisatrice, rangée dans le coffre chiffré
/// d'Android (Keystore). Elle ne quitte le téléphone que vers api.anthropic.com.
class ClaudeKeyStore {
  ClaudeKeyStore({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'anthropic_api_key';
  final FlutterSecureStorage? _storage;
  String? _memory; // pour les tests

  /// Coffre en mémoire seulement (tests).
  ClaudeKeyStore.memory([this._memory]) : _storage = null;

  Future<String?> read() async {
    final s = _storage;
    final v = s == null ? _memory : await s.read(key: _key);
    return (v == null || v.trim().isEmpty) ? null : v.trim();
  }

  Future<void> write(String? value) async {
    final v = value?.trim();
    final s = _storage;
    if (s == null) {
      _memory = v;
    } else if (v == null || v.isEmpty) {
      await s.delete(key: _key);
    } else {
      await s.write(key: _key, value: v);
    }
  }
}

/// Ce que Claude a répondu.
sealed class AiOutcome {
  const AiOutcome();
}

/// L'exercice existe déjà dans la bibliothèque (avec la raison), plus d'autres
/// exercices de la bibliothèque faisables sur la même machine.
class AiExisting extends AiOutcome {
  const AiExisting(this.exercise, this.reason, {this.also = const []});
  final Exercise exercise;
  final String reason;
  final List<Exercise> also;
}

/// Un nouvel exercice à relire avant de l'ajouter.
class AiDraft extends AiOutcome {
  const AiDraft(this.exercise, {this.machine = '', this.also = const []});
  final Exercise exercise;

  /// La machine reconnue sur la photo, s'il y en avait une.
  final String machine;
  final List<Exercise> also;
}

class AiUnknown extends AiOutcome {
  const AiUnknown(this.reason);
  final String reason;
}

class AiFailed extends AiOutcome {
  const AiFailed(this.message);
  final String message;
}

/// « Créer avec Claude » : à partir d'un nom tapé ou d'une photo de machine,
/// Claude vérifie d'abord que l'exercice n'est pas déjà dans la bibliothèque,
/// sinon il rédige la fiche complète. Rien n'est ajouté sans relecture.
class ExerciseAI {
  ExerciseAI({http.Client? client, this.timeout = const Duration(seconds: 120)}) : _client = client ?? http.Client();

  /// Opus : bien connaître les mouvements compte plus que la vitesse ici.
  static const model = 'claude-opus-5-5';
  static const endpoint = 'https://api.anthropic.com/v1/messages';
  static const apiVersion = '2026-10-21';

  final http.Client _client;
  final Duration timeout;

  /// [notThese] : ids que l'utilisatrice a écartés (« ce n'est pas ça »).
  Future<AiOutcome> ask({
    required String apiKey,
    required List<Exercise> library,
    String text = '',
    Uint8List? photo,
    List<String> notThese = const [],
  }) async {
    final query = text.trim();
    if (query.isEmpty && photo == null) {
      return const AiUnknown('Écris le nom de l’exercice ou prends la machine en photo.');
    }
    final content = <Map<String, dynamic>>[];
    if (photo != null) {
      content.add({
        'type': 'image',
        'source': {'type': 'base64', 'media_type': mediaType(photo), 'data': base64Encode(photo)},
      });
    }
    final b = StringBuffer();
    if (photo != null) {
      b.writeln('Voici une photo prise à la salle (machine, poste ou matériel).');
      if (query.isNotEmpty) b.writeln('Elle précise : « $query ».');
    } else {
      b.writeln('Exercice cherché : « $query ».');
    }
    final refused = notThese.map((id) => library.where((e) => e.id == id).firstOrNull?.name ?? id).toList();
    if (refused.isNotEmpty) {
      b.writeln('Elle confirme que ce n’est pas : ${refused.join(', ')}. Ne renvoie pas ces exercices comme doublon.');
    }
    content.add({'type': 'text', 'text': b.toString().trim()});

    final body = {
      'model': model,
      'max_tokens': 16000,
      'system': [
        // Le catalogue change rarement : on le met en cache entre deux questions.
        {
          'type': 'text',
          'text': instructions(library),
          'cache_control': {'type': 'ephemeral'},
        },
      ],
      'messages': [
        {'role': 'user', 'content': content},
      ],
      'output_config': {
        'format': {'type': 'json_schema', 'schema': schema},
      },
    };

    http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse(endpoint),
            headers: {'content-type': 'application/json', 'x-api-key': apiKey, 'anthropic-version': apiVersion},
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } catch (_) {
      return const AiFailed('Pas de réponse de Claude. Vérifie ta connexion internet et réessaie.');
    }
    if (res.statusCode != 200) return AiFailed(explain(res.statusCode));

    Map<String, dynamic> msg;
    try {
      msg = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return const AiFailed('La réponse de Claude n’a pas pu être lue. Réessaie.');
    }
    final stop = msg['stop_reason'];
    if (stop == 'refusal') return const AiFailed('Claude n’a pas voulu répondre à cette demande. Essaie autrement.');
    if (stop == 'max_tokens') return const AiFailed('La réponse de Claude a été coupée. Réessaie.');
    final textOut = [
      for (final block in (msg['content'] as List? ?? const []))
        if (block is Map && block['type'] == 'text') block['text'] as String? ?? '',
    ].join();
    Map<String, dynamic> json;
    try {
      json = jsonDecode(textOut) as Map<String, dynamic>;
    } catch (_) {
      return const AiFailed('La réponse de Claude n’a pas pu être lue. Réessaie.');
    }
    return read(json, library: library, notThese: notThese, newId: _newId);
  }

  String Function() _newId = () => 'custom_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  /// Le générateur d'ids des nouveaux exercices (celui de la bibliothèque).
  set newId(String Function() f) => _newId = f;

  static String explain(int status) => switch (status) {
    400 => 'Claude n’a pas compris la demande (erreur 400). Réessaie avec une autre photo ou un autre nom.',
    401 || 403 => 'Ta clé API est refusée. Vérifie-la dans les réglages de l’IA.',
    402 => 'Ton compte Anthropic n’a plus de crédit.',
    413 => 'La photo est trop lourde. Reprends-la de plus loin.',
    429 => 'Trop de demandes d’un coup. Attends une minute et réessaie.',
    529 || 503 => 'Claude est surchargé en ce moment. Réessaie dans un instant.',
    _ => 'Claude n’a pas pu répondre (erreur $status). Réessaie.',
  };

  static String mediaType(Uint8List b) {
    if (b.length > 3 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E) return 'image/png';
    if (b.length > 11 && b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) return 'image/webp';
    if (b.length > 3 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return 'image/gif';
    return 'image/jpeg';
  }

  // ------------------------------------------------------------ la réponse

  static AiOutcome read(
    Map<String, dynamic> json, {
    required List<Exercise> library,
    List<String> notThese = const [],
    required String Function() newId,
  }) {
    final byId = {for (final e in library) e.id: e};
    final kind = json['kind'] as String? ?? '';
    final reason = (json['reason'] as String? ?? '').trim();
    final machine = (json['machine'] as String? ?? '').trim();
    List<Exercise> alsoExcept(String? id) => [
      for (final a in (json['also_ids'] as List? ?? const []).whereType<String>())
        if (a != id && !notThese.contains(a) && byId[a] != null) byId[a]!,
    ].take(5).toList();

    final existingId = json['existing_id'] as String? ?? '';
    if (kind == 'exists' && !notThese.contains(existingId) && byId[existingId] != null) {
      return AiExisting(byId[existingId]!, reason, also: alsoExcept(existingId));
    }
    if (kind == 'unknown') {
      return AiUnknown(
        reason.isEmpty ? 'Claude ne reconnaît pas cet exercice. Essaie un autre nom, ou crée-le à la main.' : reason,
      );
    }
    final draft = _draft(json['exercise'], newId());
    if (draft == null) return const AiFailed('Claude n’a pas rempli l’exercice. Réessaie.');

    // Dernier contrôle de notre côté : même nom qu'un exercice existant = doublon.
    final name = foldText(draft.name);
    final twin = library.where((e) => !notThese.contains(e.id) && foldText(e.name) == name).firstOrNull;
    if (twin != null) {
      return AiExisting(twin, 'Il porte le même nom qu’un exercice de ta bibliothèque.', also: alsoExcept(twin.id));
    }
    return AiDraft(draft, machine: machine, also: alsoExcept(null));
  }

  static Exercise? _draft(Object? o, String id) {
    if (o is! Map) return null;
    List<String> lines(String k) => [
      for (final l in (o[k] as List? ?? const []).whereType<String>())
        if (l.trim().isNotEmpty) l.trim(),
    ];
    String str(String k) => (o[k] as String? ?? '').trim();
    final name = str('name');
    final category = ExerciseCategory.values.asNameMap()[o['category']];
    if (name.isEmpty || category == null) return null;
    final lower = category == ExerciseCategory.fessiers || category == ExerciseCategory.jambes;
    final group = lower ? MuscleGroup.values.asNameMap()[o['group']] : null;
    final description = str('description');
    return Exercise(
      id: id,
      name: name[0].toUpperCase() + name.substring(1),
      muscle: str('muscle').isEmpty ? (group?.label ?? category.label) : str('muscle'),
      category: category,
      group: group,
      equipment: str('equipment'),
      level: Level.values.asNameMap()[o['level']],
      description: description.isEmpty ? null : description,
      steps: lines('steps'),
      tips: lines('tips'),
      errors: lines('errors'),
      source: ExerciseSource.custom,
    );
  }

  // ------------------------------------------------------------ la question

  static String catalogue(List<Exercise> library) => library
      .map((e) => [e.id, e.name, e.category.label, e.equipment].where((x) => x.isNotEmpty).join(' | '))
      .join('\n');

  static String instructions(List<Exercise> library) =>
      '''
Tu aides une utilisatrice, en France, à remplir la bibliothèque d'exercices de son appli de musculation Peachy (surtout fessiers et jambes, mais tout le corps est possible). Tu reçois soit ce qu'elle a tapé (souvent un nom anglais, un surnom de salle ou une faute de frappe), soit une photo d'une machine ou d'un matériel de salle, parfois avec une précision.

Avec une photo : reconnais la machine ou le matériel et écris son nom habituel dans machine. Choisis l'exercice principal qu'on fait dessus (si elle a précisé un exercice, prends celui-là ; si la machine sert à plusieurs, préfère celui qui travaille le plus les fessiers). Sans photo, laisse machine vide.

1. D'abord, vérifie les doublons. Si c'est le même mouvement qu'un exercice de la bibliothèque ci-dessous, même sous un autre nom (« hip thrust » = « Hip thrust à la barre », « kickback » = « Extension de hanche à la poulie »), renvoie kind = "exists", son id dans existing_id, et dans reason une phrase courte qui dit pourquoi. Une simple variante de prise ou une autre marque de la même machine est aussi un doublon. Un autre matériel ou un autre angle qui change les muscles (à une jambe, debout au lieu d'allongée, à la poulie au lieu de la machine) est un nouvel exercice.
2. Sinon, renvoie kind = "new" et remplis exercise entièrement. Ne crée que des exercices qui existent vraiment en salle ou à la maison.
3. Si ce n'est pas un exercice ou une machine que tu reconnais (photo floue, objet qui n'est pas du sport), renvoie kind = "unknown" et dis-le simplement dans reason.

Dans also_ids, mets les ids (0 à 5) d'autres exercices de la bibliothèque qu'on peut faire sur la même machine ou avec le même matériel, les plus utiles d'abord. Seulement des ids qui sont dans la liste.

Pour un nouvel exercice :
- name : le nom français habituel en salle, court, majuscule au début seulement (« Abduction à la machine assise », « Fentes bulgares aux haltères »).
- category : fessiers, jambes, abdos, dos, pectoraux, epaules, biceps, triceps, avantBras, poidsDuCorps, cardio ou etirements.
- group : pour fessiers et jambes, la zone la plus travaillée : grand (grand fessier), moyen (moyen fessier), ischios ou quadri. "none" pour les autres catégories.
- muscle : les muscles travaillés, courts, séparés par des virgules (« Grand fessier, ischios »).
- equipment : le matériel en français, court (« Machine », « Haltères », « Barre », « Poulie », « Élastique », « Poids du corps »).
- level : debut, inter ou confirmee.
- description : « En bref », une ou deux phrases sur ce que fait l'exercice et pourquoi il est utile.
- steps : la mise en place puis le mouvement, 4 à 6 phrases courtes à l'impératif, tutoiement.
- tips : 2 ou 3 conseils (respiration, où sentir le travail, version plus facile ou plus dure).
- errors : 2 ou 3 erreurs fréquentes, chacune avec sa correction dans la même phrase.
Phrases simples, en français, sans jargon, ton bienveillant. Avec kind = "exists" ou "unknown", remplis quand même exercise avec des valeurs vides ou courtes : elles seront ignorées.

Bibliothèque (id | nom | catégorie | matériel) :
${catalogue(library)}
''';

  static Map<String, dynamic> get schema {
    const text = {'type': 'string'};
    const lines = {'type': 'array', 'items': text};
    return {
      'type': 'object',
      'properties': {
        'kind': {
          'type': 'string',
          'enum': ['exists', 'new', 'unknown'],
        },
        'existing_id': text,
        'reason': text,
        'machine': text,
        'also_ids': lines,
        'exercise': {
          'type': 'object',
          'properties': {
            'name': text,
            'category': {'type': 'string', 'enum': ExerciseCategory.values.map((c) => c.name).toList()},
            'group': {
              'type': 'string',
              'enum': [...MuscleGroup.values.map((g) => g.name), 'none'],
            },
            'muscle': text,
            'equipment': text,
            'level': {'type': 'string', 'enum': Level.values.map((l) => l.name).toList()},
            'description': text,
            'steps': lines,
            'tips': lines,
            'errors': lines,
          },
          'required': [
            'name',
            'category',
            'group',
            'muscle',
            'equipment',
            'level',
            'description',
            'steps',
            'tips',
            'errors',
          ],
          'additionalProperties': false,
        },
      },
      'required': ['kind', 'existing_id', 'reason', 'machine', 'also_ids', 'exercise'],
      'additionalProperties': false,
    };
  }
}
