import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme/peach_theme.dart';
import 'peach_icons.dart';

/// Vignette d'un exercice : un booty pour le bas du corps, une icône sinon.
class ExerciseThumb extends StatelessWidget {
  const ExerciseThumb({super.key, required this.exercise, this.size = 56, this.index = 0});
  final Exercise exercise;
  final double size;
  final int index;

  static const _bgs = [Peach.blush, Peach.sand, Color(0xFFFCE0F0)];

  static IconData iconFor(ExerciseCategory c) => switch (c) {
    ExerciseCategory.abdos => Icons.grid_view_rounded,
    ExerciseCategory.dos => Icons.swap_vert_rounded,
    ExerciseCategory.pectoraux => Icons.expand_rounded,
    ExerciseCategory.epaules => Icons.accessibility_new_rounded,
    ExerciseCategory.biceps || ExerciseCategory.triceps || ExerciseCategory.avantBras => Icons.fitness_center_rounded,
    ExerciseCategory.cardio => Icons.directions_run_rounded,
    ExerciseCategory.etirements => Icons.self_improvement_rounded,
    ExerciseCategory.poidsDuCorps => Icons.sports_gymnastics_rounded,
    _ => Icons.favorite_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final lower = exercise.category == ExerciseCategory.fessiers || exercise.category == ExerciseCategory.jambes;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: _bgs[index % 3], borderRadius: BorderRadius.circular(size / 4)),
      alignment: Alignment.center,
      child: lower
          ? PeachIcon(
              PeachSvg.booty(exercise.category == ExerciseCategory.jambes ? Peach.apricot : Peach.peach),
              size: size * 0.68,
            )
          : Icon(iconFor(exercise.category), color: Peach.peachDark, size: size * 0.5),
    );
  }
}
