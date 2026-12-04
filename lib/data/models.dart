/// Modèles de données Peachy. Tout est stocké en JSON sur le téléphone.
library;

import 'muscles.dart';

enum MuscleGroup {
  grand('Grand fessier'),
  moyen('Moyen fessier'),
  ischios('Ischios'),
  quadri('Quadriceps');

  const MuscleGroup(this.label);
  final String label;
}

enum Level {
  debut('Débutante'),
  inter('Intermédiaire'),
  confirmee('Confirmée');

  const Level(this.label);
  final String label;
}

enum Mood {
  easy('Tout doux'),
  ok('Juteuse'),
  hard('Ça brûle');

  const Mood(this.label);
  final String label;
}

enum ExerciseCategory {
  fessiers('Fessiers'),
  jambes('Jambes'),
  abdos('Abdos'),
  dos('Dos'),
  pectoraux('Pectoraux'),
  epaules('Épaules'),
  biceps('Biceps'),
  triceps('Triceps'),
  avantBras('Avant-bras'),
  poidsDuCorps('Poids du corps'),
  cardio('Cardio'),
  etirements('Étirements');

  const ExerciseCategory(this.label);
  final String label;
}

enum ExerciseSource { builtin, imported, custom }

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.muscle,
    required this.equipment,
    required this.steps,
    this.category = ExerciseCategory.fessiers,
    this.group,
    this.level,
    this.tips = const [],
    this.errors = const [],
    this.description,
    this.videoPath,
    this.alternatives = const [],
    this.source = ExerciseSource.builtin,
    this.muscles = const {},
  });

  final String id;
  final String name;
  final String muscle;
  final ExerciseCategory category;

  /// Zone sur le schéma booty (fessiers et jambes seulement).
  final MuscleGroup? group;
  final String equipment;
  final Level? level;
  final String? description;
  final List<String> steps;
  final List<String> tips;
  final List<String> errors;

  /// Vidéo locale : chemin absolu, ou nom de fichier dans le dossier de contenu.
  final String? videoPath;
  final List<String> alternatives;
  final ExerciseSource source;

  /// Muscles travaillés et leur part (0 à 100). Vide : deviné par [Muscles.guess].
  final Map<Muscle, int> muscles;

  /// Les muscles travaillés, du plus sollicité au moins sollicité.
  List<(Muscle, int)> get worked {
    final m = muscles.isNotEmpty ? muscles : Muscles.guess(name: name, muscle: muscle, category: category.label);
    final list = [
      for (final e in m.entries)
        if (e.value >= Muscles.secondary) (e.key, e.value),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return list;
  }

  Exercise copyWith({
    String? id,
    String? name,
    String? muscle,
    ExerciseCategory? category,
    MuscleGroup? group,
    bool clearGroup = false,
    String? equipment,
    Level? level,
    bool clearLevel = false,
    String? description,
    List<String>? steps,
    List<String>? tips,
    List<String>? errors,
    String? videoPath,
    bool clearVideo = false,
    List<String>? alternatives,
    ExerciseSource? source,
    Map<Muscle, int>? muscles,
  }) => Exercise(
    id: id ?? this.id,
    name: name ?? this.name,
    muscle: muscle ?? this.muscle,
    category: category ?? this.category,
    group: clearGroup ? null : group ?? this.group,
    equipment: equipment ?? this.equipment,
    level: clearLevel ? null : level ?? this.level,
    description: description ?? this.description,
    steps: steps ?? this.steps,
    tips: tips ?? this.tips,
    errors: errors ?? this.errors,
    videoPath: clearVideo ? null : videoPath ?? this.videoPath,
    alternatives: alternatives ?? this.alternatives,
    source: source ?? this.source,
    muscles: muscles ?? this.muscles,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscle': muscle,
    'category': category.name,
    'group': group?.name,
    'equipment': equipment,
    'level': level?.name,
    'description': description,
    'steps': steps,
    'tips': tips,
    'errors': errors,
    'videoPath': videoPath,
    'alternatives': alternatives,
    'source': source.name,
    if (muscles.isNotEmpty) 'muscles': {for (final e in muscles.entries) e.key.name: e.value},
  };

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
    id: j['id'] as String,
    name: j['name'] as String,
    muscle: j['muscle'] as String? ?? '',
    category: ExerciseCategory.values.asNameMap()[j['category']] ?? ExerciseCategory.fessiers,
    group: MuscleGroup.values.asNameMap()[j['group']],
    equipment: j['equipment'] as String? ?? '',
    level: Level.values.asNameMap()[j['level']],
    description: j['description'] as String?,
    steps: [...?(j['steps'] as List?)?.cast<String>()],
    tips: [...?(j['tips'] as List?)?.cast<String>()],
    errors: [...?(j['errors'] as List?)?.cast<String>()],
    videoPath: j['videoPath'] as String?,
    alternatives: [...?(j['alternatives'] as List?)?.cast<String>()],
    source: ExerciseSource.values.asNameMap()[j['source']] ?? ExerciseSource.custom,
    muscles: {
      for (final e in ((j['muscles'] as Map?) ?? const {}).entries)
        ?Muscle.values.asNameMap()[e.key]: (e.value as num).toInt(),
    },
  );

  /// Exercice supprimé mais encore présent dans l'historique.
  factory Exercise.missing(String id) =>
      Exercise(id: id, name: 'Exercice supprimé', muscle: '', equipment: '', steps: const []);
}

class PlannedExercise {
  const PlannedExercise(this.exerciseId, {required this.sets, required this.reps});
  final String exerciseId;
  final int sets;
  final int reps;
  String get target => '$sets × $reps';

  Map<String, dynamic> toJson() => {'id': exerciseId, 'sets': sets, 'reps': reps};
  factory PlannedExercise.fromJson(Map<String, dynamic> j) =>
      PlannedExercise(j['id'] as String, sets: j['sets'] as int, reps: j['reps'] as int);
}

class ProgramSession {
  const ProgramSession({
    required this.id,
    required this.letter,
    required this.name,
    required this.exercises,
    required this.minutes,
  });

  final String id;
  final String letter;
  final String name;
  final List<PlannedExercise> exercises;
  final int minutes;

  int get totalSets => exercises.fold(0, (a, e) => a + e.sets);

  Map<String, dynamic> toJson() => {
    'id': id,
    'letter': letter,
    'name': name,
    'minutes': minutes,
    'exercises': exercises.map((e) => e.toJson()).toList(),
  };
  factory ProgramSession.fromJson(Map<String, dynamic> j) => ProgramSession(
    id: j['id'] as String,
    letter: j['letter'] as String,
    name: j['name'] as String,
    minutes: j['minutes'] as int,
    exercises: (j['exercises'] as List).map((e) => PlannedExercise.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

/// Le type d'une série, choisi en touchant son numéro pendant la séance.
enum SetType {
  normale('Normale', '', 'Une série de travail classique.'),
  echauffement(
    'Échauffement',
    'É',
    'Charge légère pour préparer le muscle. Ne compte ni dans le volume ni dans les records.',
  ),
  degressive('Dégressive', 'D', 'Juste après la série d’avant, sans repos, avec une charge plus légère.'),
  echec('À l’échec', 'X', 'Jusqu’à ne plus pouvoir faire une seule rep propre.'),
  reposPause('Repos-pause', 'RP', 'Quelques secondes de pause puis encore quelques reps, avec la même charge.'),
  negative('Négative', 'N', 'Descente très lente (3 à 5 s), éventuellement avec de l’aide pour remonter.');

  const SetType(this.label, this.short, this.help);
  final String label;

  /// Lettre affichée à côté du numéro de série.
  final String short;
  final String help;
}

class SetEntry {
  SetEntry({this.kg = 0, this.reps = 10, this.done = false, bool warmup = false, SetType? type})
    : type = type ?? (warmup ? SetType.echauffement : SetType.normale);

  double kg;
  int reps;
  bool done;
  SetType type;

  /// Série d'échauffement : ne compte ni dans le volume ni dans les records.
  bool get warmup => type == SetType.echauffement;

  double get volume => done && !warmup ? kg * reps : 0;

  Map<String, dynamic> toJson() => {
    'kg': kg,
    'reps': reps,
    'done': done,
    if (warmup) 'warmup': true,
    if (type != SetType.normale) 'type': type.name,
  };
  factory SetEntry.fromJson(Map<String, dynamic> j) => SetEntry(
    kg: (j['kg'] as num).toDouble(),
    reps: j['reps'] as int,
    done: j['done'] as bool,
    warmup: j['warmup'] as bool? ?? false,
    type: SetType.values.asNameMap()[j['type']],
  );
  SetEntry copy() => SetEntry(kg: kg, reps: reps, done: done, type: type);
}

class ExerciseEntry {
  ExerciseEntry({required this.exerciseId, required this.sets, this.target});

  final String exerciseId;
  final List<SetEntry> sets;
  final String? target;

  double get volume => sets.fold(0, (a, s) => a + s.volume);
  Iterable<SetEntry> get workSets => sets.where((s) => !s.warmup);
  double get bestKg => workSets.where((s) => s.done).fold(0, (a, s) => s.kg > a ? s.kg : a);

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'target': target,
    'sets': sets.map((s) => s.toJson()).toList(),
  };
  factory ExerciseEntry.fromJson(Map<String, dynamic> j) => ExerciseEntry(
    exerciseId: j['exerciseId'] as String,
    target: j['target'] as String?,
    sets: (j['sets'] as List).map((s) => SetEntry.fromJson(s as Map<String, dynamic>)).toList(),
  );
}

/// Données de la montre importées depuis Health Connect.
class WatchStats {
  const WatchStats({this.minutes, this.avgHr, this.maxHr, this.kcal, this.source});

  final int? minutes;
  final int? avgHr;
  final int? maxHr;
  final int? kcal;
  final String? source;

  bool get isEmpty => minutes == null && avgHr == null && kcal == null;

  Map<String, dynamic> toJson() => {'minutes': minutes, 'avgHr': avgHr, 'maxHr': maxHr, 'kcal': kcal, 'source': source};
  factory WatchStats.fromJson(Map<String, dynamic> j) => WatchStats(
    minutes: j['minutes'] as int?,
    avgHr: j['avgHr'] as int?,
    maxHr: j['maxHr'] as int?,
    kcal: j['kcal'] as int?,
    source: j['source'] as String?,
  );
}

class WorkoutLog {
  WorkoutLog({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    required this.entries,
    this.mood,
    this.watch,
    this.programId,
  });

  final String id;
  final String name;
  final String? programId;
  final DateTime start;
  final DateTime end;
  final List<ExerciseEntry> entries;
  Mood? mood;
  WatchStats? watch;

  double get volume => entries.fold(0, (a, e) => a + e.volume);
  int get doneSets => entries.fold(0, (a, e) => a + e.workSets.where((s) => s.done).length);
  Duration get duration => end.difference(start);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'programId': programId,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'entries': entries.map((e) => e.toJson()).toList(),
    'mood': mood?.name,
    'watch': watch?.toJson(),
  };
  factory WorkoutLog.fromJson(Map<String, dynamic> j) => WorkoutLog(
    id: j['id'] as String,
    name: j['name'] as String,
    programId: j['programId'] as String?,
    start: DateTime.parse(j['start'] as String),
    end: DateTime.parse(j['end'] as String),
    entries: (j['entries'] as List).map((e) => ExerciseEntry.fromJson(e as Map<String, dynamic>)).toList(),
    mood: j['mood'] == null ? null : Mood.values.byName(j['mood'] as String),
    watch: j['watch'] == null ? null : WatchStats.fromJson(j['watch'] as Map<String, dynamic>),
  );
}

class Measurement {
  Measurement({required this.date, this.hips, this.waist, this.thigh, this.weight});

  final DateTime date;
  final double? hips;
  final double? waist;
  final double? thigh;
  final double? weight;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'hips': hips,
    'waist': waist,
    'thigh': thigh,
    'weight': weight,
  };
  factory Measurement.fromJson(Map<String, dynamic> j) => Measurement(
    date: DateTime.parse(j['date'] as String),
    hips: (j['hips'] as num?)?.toDouble(),
    waist: (j['waist'] as num?)?.toDouble(),
    thigh: (j['thigh'] as num?)?.toDouble(),
    weight: (j['weight'] as num?)?.toDouble(),
  );
}

enum ArticleCategory { technique, nutrition, recuperation, motivation }

extension ArticleCategoryLabel on ArticleCategory {
  String get label => switch (this) {
    ArticleCategory.technique => 'Technique',
    ArticleCategory.nutrition => 'Nutrition',
    ArticleCategory.recuperation => 'Récupération',
    ArticleCategory.motivation => 'Motivation',
  };
}

/// Contenu de la base de connaissance (conseils, vidéos, recettes).
/// Les textes entre crochets attendent le contenu de Logan.
class Article {
  const Article({
    required this.id,
    required this.category,
    required this.kind,
    required this.title,
    required this.summary,
    required this.body,
    this.minutes = 3,
    this.mediaUrl,
    this.relatedExerciseIds = const [],
  });

  final String id;
  final ArticleCategory category;
  final String kind; // Vidéo, Article, Fiche, Recette
  final String title;
  final String summary;
  final List<String> body;
  final int minutes;
  final String? mediaUrl;
  final List<String> relatedExerciseIds;
}

class Profile {
  Profile({
    this.firstName = '',
    this.goals = const {'galber'},
    this.level = Level.inter,
    this.onboarded = false,
    this.weeklyTarget = 3,
    this.remindersOn = true,
    this.reminderDays = const {1, 3, 5},
    this.reminderHour = 18,
    this.reminderMinute = 0,
    this.restSeconds = 90,
    this.warmups = true,
    this.watchLinked = false,
    this.lastWatchSync,
  });

  String firstName;
  Set<String> goals;
  Level level;
  bool onboarded;
  int weeklyTarget;
  bool remindersOn;
  Set<int> reminderDays; // 1 = lundi … 7 = dimanche
  int reminderHour;
  int reminderMinute;
  int restSeconds;

  /// Proposer des séries d'échauffement sur le premier gros exercice.
  bool warmups;
  bool watchLinked;
  DateTime? lastWatchSync;

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'goals': goals.toList(),
    'level': level.name,
    'onboarded': onboarded,
    'weeklyTarget': weeklyTarget,
    'remindersOn': remindersOn,
    'reminderDays': reminderDays.toList(),
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'restSeconds': restSeconds,
    'warmups': warmups,
    'watchLinked': watchLinked,
    'lastWatchSync': lastWatchSync?.toIso8601String(),
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    firstName: j['firstName'] as String? ?? '',
    goals: {
      ...(j['goals'] as List? ?? const ['galber']).cast<String>(),
    },
    level: Level.values.byName(j['level'] as String? ?? 'inter'),
    onboarded: j['onboarded'] as bool? ?? false,
    weeklyTarget: j['weeklyTarget'] as int? ?? 3,
    remindersOn: j['remindersOn'] as bool? ?? true,
    reminderDays: {
      ...(j['reminderDays'] as List? ?? const [1, 3, 5]).cast<int>(),
    },
    reminderHour: j['reminderHour'] as int? ?? 18,
    reminderMinute: j['reminderMinute'] as int? ?? 0,
    restSeconds: j['restSeconds'] as int? ?? 90,
    warmups: j['warmups'] as bool? ?? true,
    watchLinked: j['watchLinked'] as bool? ?? false,
    lastWatchSync: j['lastWatchSync'] == null ? null : DateTime.parse(j['lastWatchSync'] as String),
  );
}
