import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../data/models.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import 'peach_icons.dart';

/// Vignette d'un exercice : l'aperçu de sa vidéo (image, ou la vidéo en
/// boucle et sans son si [play]), sinon un booty pour le bas du corps ou une icône.
class ExerciseThumb extends StatelessWidget {
  const ExerciseThumb({super.key, required this.exercise, this.size = 56, this.index = 0, this.play = false});
  final Exercise exercise;
  final double size;
  final int index;

  /// Joue la vidéo en boucle quand elle est sur le téléphone. À garder pour
  /// une ou deux vignettes à l'écran : chaque vidéo occupe un décodeur.
  final bool play;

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
    final lib = context.watch<ExerciseLibrary?>();
    final radius = BorderRadius.circular(size / 4);
    final video = play ? lib?.videoFile(exercise) : null;
    final thumb = lib?.thumbFile(exercise);
    if (video != null || thumb != null) {
      final still = thumb == null
          ? Container(color: Colors.white)
          : Image.file(
              thumb,
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * 3).round(),
              errorBuilder: (_, _, _) => _fallback(),
            );
      return ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: size,
          height: size,
          child: video == null ? still : _LoopVideo(file: video, still: still),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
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

/// Vidéo d'aperçu en boucle, sans son, recadrée en carré.
class _LoopVideo extends StatefulWidget {
  const _LoopVideo({required this.file, required this.still});
  final File file;
  final Widget still;

  @override
  State<_LoopVideo> createState() => _LoopVideoState();
}

class _LoopVideoState extends State<_LoopVideo> {
  late final VideoPlayerController _c = VideoPlayerController.file(
    widget.file,
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );

  @override
  void initState() {
    super.initState();
    _c
        .initialize()
        .then((_) async {
          await _c.setVolume(0);
          await _c.setLooping(true);
          await _c.play();
          if (mounted) setState(() {});
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_c.value.isInitialized) return widget.still;
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: _c.value.size.width, height: _c.value.size.height, child: VideoPlayer(_c)),
    );
  }
}
