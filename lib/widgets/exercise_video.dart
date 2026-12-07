import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../data/models.dart';
import '../services/video_store.dart';
import '../state/exercise_library.dart';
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

/// La vidéo d'un exercice de la bibliothèque : lue sur le téléphone, ou
/// téléchargée depuis le dépôt privé la première fois.
class LibraryVideo extends StatefulWidget {
  const LibraryVideo({super.key, required this.exercise});

  final Exercise exercise;

  @override
  State<LibraryVideo> createState() => _LibraryVideoState();
}

class _LibraryVideoState extends State<LibraryVideo> {
  bool _busy = false;
  String? _error;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeDownload());
  }

  Future<void> _maybeDownload() async {
    final lib = context.read<ExerciseLibrary>();
    if (lib.videoFile(widget.exercise) != null || lib.remoteVideo(widget.exercise) == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final f = await lib.downloadVideo(widget.exercise);
      if (mounted) setState(() => _missing = f == null);
    } on VideoError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<ExerciseLibrary>();
    final file = lib.videoFile(widget.exercise);
    if (file != null) return ExerciseVideo(file: file);
    if (_busy) {
      return Container(
        height: 190,
        decoration: BoxDecoration(color: Peach.peachPale, borderRadius: BorderRadius.circular(22)),
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Peach.accent),
            SizedBox(height: 12),
            Text(
              'Téléchargement de la vidéo…',
              style: TextStyle(fontWeight: FontWeight.w700, color: Peach.brick),
            ),
          ],
        ),
      );
    }
    final error = _error;
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const MediaPlaceholder(label: 'Vidéo pas encore téléchargée'),
          const SizedBox(height: 6),
          Text(error, style: const TextStyle(color: Peach.muted, height: 1.4)),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _maybeDownload,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ),
        ],
      );
    }
    return MediaPlaceholder(label: _missing ? 'Pas de vidéo pour cet exercice' : '[Vidéo de démonstration]');
  }
}

/// Aperçu rapide : la vidéo de l'exercice en boucle et sans son, par-dessus
/// la liste (téléchargée d'abord si besoin).
Future<void> showVideoPreview(BuildContext context, Exercise e) => showDialog<void>(
  context: context,
  builder: (ctx) => Dialog(
    backgroundColor: Peach.cream,
    insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.6),
            child: LibraryVideo(exercise: e),
          ),
          const SizedBox(height: 10),
          Text(
            e.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ],
      ),
    ),
  ),
);
