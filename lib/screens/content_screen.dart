import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/video_store.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import 'exercise_editor_screen.dart';

/// Ma base d'exercices : la récupérer depuis le dépôt GitHub privé (ou
/// l'importer depuis le téléphone), et restaurer des exercices supprimés.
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
                      '${lib.videoCount} vidéos et ${lib.thumbCount} aperçus sur le téléphone · ${lib.all.length} exercices au total',
                      style: const TextStyle(color: Color(0xFFFFC9A8), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Depuis ton dépôt GitHub privé'),
        const _GithubCard(),
        const SectionTitle('Autres façons d’importer'),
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

/// Le jeton GitHub (lecture seule), la mise à jour de la base et le
/// téléchargement de toutes les vidéos pour la salle.
class _GithubCard extends StatefulWidget {
  const _GithubCard();

  @override
  State<_GithubCard> createState() => _GithubCardState();
}

class _GithubCardState extends State<_GithubCard> {
  final _field = TextEditingController();
  bool? _hasToken;

  @override
  void initState() {
    super.initState();
    context.read<ExerciseLibrary>().store.token().then((t) {
      if (mounted) setState(() => _hasToken = t != null);
    });
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _saveToken(ExerciseLibrary lib) async {
    final v = _field.text.trim();
    if (v.isEmpty) return;
    await lib.store.setToken(v);
    _field.clear();
    if (!mounted) return;
    setState(() => _hasToken = true);
    if (!lib.hasPack) await _sync(lib);
  }

  Future<void> _forget(ExerciseLibrary lib) async {
    await lib.store.setToken(null);
    if (mounted) setState(() => _hasToken = false);
  }

  Future<void> _sync(ExerciseLibrary lib) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final n = await lib.syncPack();
      messenger.showSnackBar(SnackBar(content: Text('$n exercices à jour, bravo ma pêche !')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e is VideoError ? e.message : 'Mise à jour impossible : $e')));
    }
  }

  Future<void> _downloadAll(ExerciseLibrary lib) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Téléchargement en cours… garde l’appli ouverte.')));
    try {
      final n = await lib.downloadAll();
      messenger.showSnackBar(SnackBar(content: Text('$n vidéos téléchargées. Tout marche sans réseau maintenant.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e is VideoError ? e.message : 'Téléchargement arrêté : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<ExerciseLibrary>();
    final bulk = lib.bulk;
    final busy = lib.loading || bulk != null;
    return PeachCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ta base et tes vidéos sont dans ton dépôt privé. L’appli les télécharge avec ton jeton GitHub, '
            'rangé chiffré sur ce téléphone. Chaque vidéo arrive la première fois que tu ouvres l’exercice.',
            style: TextStyle(color: Peach.muted, height: 1.4),
          ),
          const SizedBox(height: 10),
          if (_hasToken == true)
            Row(
              children: [
                const Icon(Icons.verified_rounded, color: Peach.accent),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Jeton GitHub enregistré', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
                TextButton(onPressed: () => _forget(lib), child: const Text('Oublier')),
              ],
            )
          else ...[
            TextField(
              controller: _field,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Jeton GitHub (github_pat_…)'),
              onSubmitted: (_) => _saveToken(lib),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => _saveToken(lib),
              icon: const Icon(Icons.key_rounded),
              label: const Text('Enregistrer le jeton'),
              style: FilledButton.styleFrom(backgroundColor: Peach.accent, foregroundColor: Peach.ink),
            ),
          ],
          if (_hasToken == true) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _sync(lib),
                  icon: const Icon(Icons.sync_rounded),
                  label: Text(lib.hasPack ? 'Mettre à jour la base' : 'Télécharger la base'),
                ),
                if (lib.hasPack)
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _downloadAll(lib),
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Toutes les vidéos (≈ 600 Mo)'),
                  ),
              ],
            ),
            if (bulk != null) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: bulk.$2 == 0 ? null : bulk.$1 / bulk.$2,
                color: Peach.accent,
                backgroundColor: Peach.peachPale,
              ),
              const SizedBox(height: 4),
              Text('${bulk.$1} / ${bulk.$2} vidéos', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ],
        ],
      ),
    );
  }
}
