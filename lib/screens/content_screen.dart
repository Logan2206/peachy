import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import 'exercise_editor_screen.dart';

/// Ma base d'exercices : importer la base personnelle (exercises.json + vidéos)
/// depuis le téléphone, et restaurer des exercices supprimés.
class ContentScreen extends StatelessWidget {
  const ContentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<ExerciseLibrary>();
    final hidden = lib.hiddenExercises;
    return PeachPage(
      title: 'Ma base d’exercices',
      children: [
        PeachCard(
          color: Peach.ink,
          child: Row(
            children: [
              const Icon(Icons.video_library_rounded, color: Peach.accent, size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lib.loading
                          ? 'Chargement…'
                          : lib.hasPack
                          ? '${lib.imported.length} exercices importés'
                          : 'Aucune base importée',
                      style: PeachText.display(size: 20, color: Colors.white),
                    ),
                    Text(
                      '${lib.videoCount} vidéos sur le téléphone · ${lib.all.length} exercices au total',
                      style: const TextStyle(color: Color(0xFFFFC9A8), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const EmptyHint(
          'Ta base reste uniquement sur ce téléphone : elle n’est ni dans l’appli téléchargée, ni sur GitHub.',
        ),
        const SectionTitle('Importer'),
        PeachCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Option 1 · Un fichier .zip', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              const Text(
                'Sur ton PC, compresse le dossier (exercises.json + vidéos) en .zip, copie-le sur le téléphone, puis choisis-le ici.',
                style: TextStyle(color: Peach.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: lib.loading ? null : () => _importZip(context, lib),
                icon: const Icon(Icons.folder_zip_rounded),
                label: const Text('Choisir le .zip'),
                style: FilledButton.styleFrom(backgroundColor: Peach.accent, foregroundColor: Peach.ink),
              ),
            ],
          ),
        ),
        PeachCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Option 2 · Par câble USB', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              const Text(
                'Branche le téléphone au PC et copie exercises.json et les vidéos dans ce dossier, puis touche « Rechercher ».',
                style: TextStyle(color: Peach.muted, height: 1.4),
              ),
              const SizedBox(height: 8),
              SelectableText(
                lib.contentPath ?? 'Android/data/fr.peachy.app/files/peachy_content',
                style: const TextStyle(fontWeight: FontWeight.w700, color: Peach.brick),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: lib.loading ? null : lib.loadPack,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Rechercher'),
              ),
            ],
          ),
        ),
        PeachCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Option 3 · Seulement le JSON', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              const Text(
                'Pour mettre à jour les textes sans recopier les vidéos.',
                style: TextStyle(color: Peach.muted, height: 1.4),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: lib.loading ? null : () => _importJson(context, lib),
                icon: const Icon(Icons.description_rounded),
                label: const Text('Choisir exercises.json'),
              ),
            ],
          ),
        ),
        PeachButton(
          label: 'Créer un exercice',
          icon: Icons.add_rounded,
          onPressed: () => ExerciseEditorScreen.open(context),
        ),
        if (hidden.isNotEmpty) ...[
          const SectionTitle('Exercices supprimés'),
          for (final e in hidden)
            PeachCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  TextButton(onPressed: () => lib.restore(e.id), child: const Text('Restaurer')),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _importZip(BuildContext context, ExerciseLibrary lib) async {
    final res = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['zip']);
    final path = res?.path;
    if (path == null || !context.mounted) return;
    await _run(context, () => lib.importZip(path));
  }

  Future<void> _importJson(BuildContext context, ExerciseLibrary lib) async {
    final res = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    final path = res?.path;
    if (path == null || !context.mounted) return;
    await _run(context, () => lib.importJson(path));
  }

  Future<void> _run(BuildContext context, Future<int> Function() job) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Import en cours… garde l’appli ouverte.')));
    try {
      final n = await job();
      messenger.showSnackBar(SnackBar(content: Text('$n exercices importés, bravo ma pêche !')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Import impossible : $e')));
    }
  }
}
