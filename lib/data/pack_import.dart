import 'models.dart';
import 'muscles.dart';

/// Lit une base d'exercices au format « pack » (exercises.json + `<id>.mp4`).
///
/// Le contenu n'est jamais embarqué dans l'appli ni dans le dépôt : il est
/// importé depuis le téléphone (voir [ExerciseLibrary]).
abstract final class PackImport {
  static const idPrefix = 'pack_';

  static const _categories = {
    380: ExerciseCategory.fessiers,
    286: ExerciseCategory.jambes,
    356: ExerciseCategory.abdos,
    104: ExerciseCategory.dos,
    105: ExerciseCategory.pectoraux,
    106: ExerciseCategory.epaules,
    218: ExerciseCategory.biceps,
    384: ExerciseCategory.triceps,
    394: ExerciseCategory.avantBras,
    391: ExerciseCategory.poidsDuCorps,
    337: ExerciseCategory.cardio,
    392: ExerciseCategory.etirements,
  };

  static const _equipment = {
    1: 'Haltères',
    2: 'Barre',
    4: 'T-bar',
    5: 'Machine',
    6: 'Presse à cuisses',
    7: 'Barre EZ',
    8: 'Barre',
    10: 'Smith machine',
    12: 'Haltère',
    13: 'Machine assistée',
    14: 'Hack squat',
    15: 'Haltère',
    16: 'Barre de traction',
    17: 'Banc à lombaires',
    18: 'Poulie haute',
    19: 'Poulie',
    20: 'Poulie vis-à-vis',
    21: 'Machine',
    23: 'Haltères',
    24: 'Poulie',
    26: 'Kettlebell',
    27: 'Haltères',
    28: 'Kettlebell',
    29: 'Kettlebell',
    30: 'Smith machine',
    32: 'Machine',
    33: 'Haltère',
    34: 'Machine',
    35: 'Poids du corps',
    36: 'Élastique',
    37: 'Poids du corps',
    39: 'Poids du corps',
    41: 'Poids du corps',
    42: 'Kettlebell',
    49: 'Machine',
    50: 'Haltères',
    55: 'Barre',
    56: 'Banc',
  };

  static String packId(Object raw) => '$idPrefix$raw';

  /// Convertit le JSON du pack en exercices Peachy.
  static List<Exercise> parse(Map<String, dynamic> json) {
    final list = (json['exercises'] as List? ?? const []).cast<Map<String, dynamic>>();
    return [for (final raw in list) ?_one(raw)];
  }

  static Exercise? _one(Map<String, dynamic> j) {
    final id = j['id'];
    final title = _clean(j['title'] as String? ?? '');
    if (id == null || title.isEmpty) return null;
    final category = _categories[j['category_id']] ?? ExerciseCategory.poidsDuCorps;
    final lower = title.toLowerCase();
    return Exercise(
      id: packId(id),
      name: title,
      muscle: category.label,
      category: category,
      group: _group(category, lower),
      equipment:
          _equipment[j['equipment_type']] ?? (j['equipment_type'] == null ? 'Poids du corps' : 'Matériel de salle'),
      description: _nullIfEmpty(_clean(j['description'] as String? ?? '')),
      steps: [
        for (final s in (j['execution_order'] as List? ?? const []).cast<String>())
          if (_clean(s).isNotEmpty) _clean(s),
      ],
      errors: _bullets(j['warning'] as String? ?? ''),
      videoPath: _nullIfEmpty(j['video_local'] as String? ?? '') ?? '$id.mp4',
      alternatives: [for (final a in (j['alternative_ids'] as List? ?? const [])) packId(a)],
      source: ExerciseSource.imported,
      muscles: Muscles.fromPack(j['analytics_muscles_values']),
    );
  }

  static MuscleGroup? _group(ExerciseCategory c, String title) {
    if (c == ExerciseCategory.fessiers) {
      if (title.contains('abduct')) return MuscleGroup.moyen;
      if (title.contains('roumain') || title.contains('ischio') || title.contains('good morning')) {
        return MuscleGroup.ischios;
      }
      return MuscleGroup.grand;
    }
    if (c == ExerciseCategory.jambes) {
      if (title.contains('ischio') ||
          title.contains('leg curl') ||
          title.contains('curl') ||
          title.contains('soulevé')) {
        return MuscleGroup.ischios;
      }
      if (title.contains('mollet')) return null;
      return MuscleGroup.quadri;
    }
    return null;
  }

  static String _clean(String s) => s.replaceAll('\r', '').replaceAll(RegExp(r'[ \t]+'), ' ').trim();

  static String? _nullIfEmpty(String s) => s.isEmpty ? null : s;

  static List<String> _bullets(String raw) => [
    for (final part in raw.replaceAll('\r', '').split(RegExp(r'•|\n')))
      if (_clean(part).isNotEmpty) _clean(part),
  ];
}
