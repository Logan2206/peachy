import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../theme/peach_theme.dart';
import 'common.dart';

/// Vidéo de démonstration en boucle, lue depuis le téléphone.
class ExerciseVideo extends StatefulWidget {
  const ExerciseVideo({super.key, required this.file, this.placeholder = '[Vidéo de démonstration]'});

  final File? file;
  final String placeholder;

  @override
  State<ExerciseVideo> createState() => _ExerciseVideoState();
}

class _ExerciseVideoState extends State<ExerciseVideo> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(ExerciseVideo old) {
    super.didUpdateWidget(old);
    if (old.file?.path != widget.file?.path) {
      _c?.dispose();
      _c = null;
      _init();
    }
  }

  Future<void> _init() async {
    final f = widget.file;
    if (f == null) return;
    final c = VideoPlayerController.file(f);
    _c = c;
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (widget.file == null || _failed) return MediaPlaceholder(label: widget.placeholder);
    if (c == null || !c.value.isInitialized) {
      return Container(
        height: 220,
        decoration: BoxDecoration(color: Peach.peachPale, borderRadius: BorderRadius.circular(22)),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: Peach.accent),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: GestureDetector(
        onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
        child: Stack(
          alignment: Alignment.center,
          children: [
            AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
            if (!c.value.isPlaying)
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded, color: Peach.accent, size: 34),
              ),
          ],
        ),
      ),
    );
  }
}
