/// Les charges de départ de Lisa (relevé du 7 décembre 2026) : ses machines,
/// ajoutées comme si elle les avait déjà utilisées.
library;

import 'models.dart';
import 'muscles.dart';

class StartingLoad {
  const StartingLoad({
    required this.id,
    required this.name,
    required this.category,
    required this.equipment,
    required this.kgs,
    this.note,
    this.video,
    this.muscles = const {},
    this.group,
  });

  final String id;

  /// Le nom de la machine dans sa salle.
  final String name;
  final ExerciseCategory category;
  final MuscleGroup? group;
  final String equipment;

  /// Charge de chaque série (3 séries de 10).
  final List<double> kgs;

  /// Précision gardée dans les réglages de la machine.
  final String? note;

  /// Vidéo de la base qui montre le même mouvement.
  final String? video;
  final Map<Muscle, int> muscles;

  Exercise toExercise() => Exercise(
    id: id,
    name: name,
    muscle: (muscles.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).firstOrNull?.key.label ?? '',
    equipment: equipment,
    steps: const [],
    category: category,
    group: group,
    videoPath: video,
    source: ExerciseSource.custom,
    muscles: muscles,
  );
}

class StartingLoads {
  static const label = 'Charges de départ';
  static const reps = 10;
  static final date = DateTime(2026, 12, 7, 12);

  static const all = <StartingLoad>[
    // Jambes et fessiers
    StartingLoad(
      id: 'lisa_leg_extension',
      name: 'Leg Extension',
      category: ExerciseCategory.jambes,
      group: MuscleGroup.quadri,
      equipment: 'Machine · poids libres',
      kgs: [15, 15, 15],
      note: '15 kg par jambe',
      video: '246.mp4',
      muscles: {Muscle.quadriceps: 100},
    ),
    StartingLoad(
      id: 'lisa_leg_curl',
      name: 'Leg Curl',
      category: ExerciseCategory.jambes,
      group: MuscleGroup.ischios,
      equipment: 'Machine guidée',
      kgs: [50, 50, 50],
      video: '243.mp4',
      muscles: {Muscle.ischios: 100, Muscle.mollets: 33},
    ),
    StartingLoad(
      id: 'lisa_mollets',
      name: 'Mollets',
      category: ExerciseCategory.jambes,
      equipment: 'Machine · poids libres',
      kgs: [50, 50, 50],
      video: '212.mp4',
      muscles: {Muscle.mollets: 100},
    ),
    StartingLoad(
      id: 'lisa_hip_abduction',
      name: 'Hip Abduction',
      category: ExerciseCategory.fessiers,
      group: MuscleGroup.moyen,
      equipment: 'Machine guidée',
      kgs: [72.5, 72.5, 72.5],
      video: '218.mp4',
      muscles: {Muscle.moyenFessier: 100, Muscle.petitFessier: 50, Muscle.grandFessier: 30},
    ),
    StartingLoad(
      id: 'lisa_hip_adduction',
      name: 'Hip Adduction',
      category: ExerciseCategory.jambes,
      equipment: 'Machine guidée',
      kgs: [42.5, 42.5, 42.5],
      video: '220.mp4',
      muscles: {Muscle.adducteurs: 100},
    ),
    StartingLoad(
      id: 'lisa_glutebuilder_45',
      name: 'GluteBuilder Dual 45 Hip Extension',
      category: ExerciseCategory.fessiers,
      group: MuscleGroup.grand,
      equipment: 'Machine · poids libres',
      kgs: [10, 10, 10],
      video: '576.mp4',
      muscles: {Muscle.grandFessier: 100, Muscle.ischios: 40},
    ),
    StartingLoad(
      id: 'lisa_glutebuilder_thrust',
      name: 'GluteBuilder Hip Thrust Elite',
      category: ExerciseCategory.fessiers,
      group: MuscleGroup.grand,
      equipment: 'Machine · poids libres',
      kgs: [20, 20, 20],
      video: '788.mp4',
      muscles: {Muscle.grandFessier: 100, Muscle.ischios: 40, Muscle.moyenFessier: 30},
    ),
    // Abdominaux
    StartingLoad(
      id: 'lisa_torso_rotation',
      name: 'Torso Rotation',
      category: ExerciseCategory.abdos,
      equipment: 'Machine guidée',
      kgs: [57.5, 57.5, 57.5],
      muscles: {Muscle.obliques: 100, Muscle.abdominaux: 40},
    ),
    StartingLoad(
      id: 'lisa_crunch',
      name: 'Crunch',
      category: ExerciseCategory.abdos,
      equipment: 'Poulie',
      kgs: [60, 60, 60],
      video: '343.mp4',
      muscles: {Muscle.abdominaux: 100, Muscle.obliques: 40},
    ),
    // Dos et bras
    StartingLoad(
      id: 'lisa_pulldown',
      name: 'Pulldown',
      category: ExerciseCategory.dos,
      equipment: 'Machine guidée',
      kgs: [32.5, 32.5, 32.5],
      video: '63.mp4',
      muscles: {Muscle.dorsaux: 100, Muscle.biceps: 30},
    ),
    StartingLoad(
      id: 'lisa_row',
      name: 'Row (tirage horizontal)',
      category: ExerciseCategory.dos,
      equipment: 'Machine guidée',
      kgs: [35, 35, 35],
      video: '64.mp4',
      muscles: {Muscle.dorsaux: 100, Muscle.trapezes: 40, Muscle.biceps: 30},
    ),
    StartingLoad(
      id: 'lisa_iso_high_row',
      name: 'Iso-Lateral High Row',
      category: ExerciseCategory.dos,
      equipment: 'Machine · poids libres',
      kgs: [40, 40, 40],
      note: '20 kg par côté',
      muscles: {Muscle.dorsaux: 100, Muscle.trapezes: 50, Muscle.biceps: 30},
    ),
    StartingLoad(
      id: 'lisa_biceps_curl',
      name: 'Biceps Curl',
      category: ExerciseCategory.biceps,
      equipment: 'Poulie',
      kgs: [9.5, 11, 13],
      note: 'De 9,5 à 13 kg',
      video: '321.mp4',
      muscles: {Muscle.biceps: 100, Muscle.avantBras: 26},
    ),
    StartingLoad(
      id: 'lisa_preacher_curl',
      name: 'Preacher Curl',
      category: ExerciseCategory.biceps,
      equipment: 'Poids libres',
      kgs: [10, 10, 10],
      video: '127.mp4',
      muscles: {Muscle.biceps: 100},
    ),
    StartingLoad(
      id: 'lisa_seated_dip',
      name: 'Seated Dip',
      category: ExerciseCategory.triceps,
      equipment: 'Machine · poids libres',
      kgs: [25, 25, 25],
      video: '845.mp4',
      muscles: {Muscle.triceps: 100},
    ),
  ];

  /// Le relevé, comme une séance passée.
  static WorkoutLog log() => WorkoutLog(
    id: 'starting_loads_2026_12_07',
    name: label,
    start: date,
    end: date,
    entries: [
      for (final l in all)
        ExerciseEntry(
          exerciseId: l.id,
          target: '${l.kgs.length} × $reps',
          sets: [for (final kg in l.kgs) SetEntry(kg: kg, reps: reps, done: true)],
        ),
    ],
  );
}
