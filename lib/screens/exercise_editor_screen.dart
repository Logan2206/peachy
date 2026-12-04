import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';

/// Créer ou modifier un exercice. Renvoie l'id de l'exercice enregistré.
class ExerciseEditorScreen extends StatefulWidget {
  const ExerciseEditorScreen({super.key, this.exercise, this.isNew = false});

  final Exercise? exercise;
  final bool isNew;

  static Future<String?> open(BuildContext context, {Exercise? exercise, bool isNew = false}) => Navigator.of(context)
      .push<String>(
        MaterialPageRoute(
          builder: (_) => ExerciseEditorScreen(exercise: exercise, isNew: isNew || exercise == null),
        ),
      );

  @override
  State<ExerciseEditorScreen> createState() => _ExerciseEditorScreenState();
}

class _ExerciseEditorScreenState extends State<ExerciseEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final Exercise? _orig = widget.exercise;
  late final _name = TextEditingController(text: _orig?.name ?? '');
  late final _muscle = TextEditingController(text: _orig?.muscle ?? '');
  late final _equipment = TextEditingController(text: _orig?.equipment ?? '');
  late final _description = TextEditingController(text: _orig?.description ?? '');
  late final _steps = TextEditingController(text: (_orig?.steps ?? const []).join('\n'));
  late final _tips = TextEditingController(text: (_orig?.tips ?? const []).join('\n'));
  late final _errors = TextEditingController(text: (_orig?.errors ?? const []).join('\n'));
  late ExerciseCategory _category = _orig?.category ?? ExerciseCategory.fessiers;
  late MuscleGroup? _group = _orig?.group ?? (widget.exercise == null ? MuscleGroup.grand : null);
  late Level? _level = _orig?.level;
  late String? _video = _orig?.videoPath;
  bool _saving = false;
  late final String _id = _orig?.id ?? context.read<ExerciseLibrary>().newId();

  @override
  void dispose() {
    for (final c in [_name, _muscle, _equipment, _description, _steps, _tips, _errors]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _lines(TextEditingController c) =>
      c.text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

  Future<void> _pickVideo() async {
    final res = await FilePicker.pickFile(type: FileType.video);
    final path = res?.path;
    if (path == null || !mounted) return;
    final stored = await context.read<ExerciseLibrary>().attachVideo(_id, path);
    setState(() => _video = stored);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final lib = context.read<ExerciseLibrary>();
    final base = _orig;
    final e = Exercise(
      id: _id,
      name: _name.text.trim(),
      muscle: _muscle.text.trim().isEmpty ? (_group?.label ?? _category.label) : _muscle.text.trim(),
      category: _category,
      group: (_category == ExerciseCategory.fessiers || _category == ExerciseCategory.jambes) ? _group : null,
      equipment: _equipment.text.trim(),
      level: _level,
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      steps: _lines(_steps),
      tips: _lines(_tips),
      errors: _lines(_errors),
      videoPath: _video,
      alternatives: base?.alternatives ?? const [],
      source: widget.isNew || base == null ? ExerciseSource.custom : base.source,
    );
    await lib.save(e);
    if (mounted) Navigator.of(context).pop(e.id);
  }

  @override
  Widget build(BuildContext context) {
    final lower = _category == ExerciseCategory.fessiers || _category == ExerciseCategory.jambes;
    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text(widget.isNew ? 'Nouvel exercice' : 'Modifier', style: PeachText.display(size: 20)),
        ),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nom de l’exercice'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Donne un nom à ton exercice' : null,
              ),
              const SizedBox(height: 16),
              Text('Catégorie', style: PeachText.label()),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in ExerciseCategory.values)
                    PeachChip(label: c.label, selected: _category == c, onTap: () => setState(() => _category = c)),
                ],
              ),
              if (lower) ...[
                const SizedBox(height: 16),
                Text('Zone ciblée', style: PeachText.label()),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final g in MuscleGroup.values)
                      PeachChip(
                        label: g.label,
                        selected: _group == g,
                        selectedColor: Peach.accent,
                        selectedText: Peach.ink,
                        onTap: () => setState(() => _group = g),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _muscle,
                decoration: const InputDecoration(labelText: 'Muscles (facultatif)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _equipment,
                decoration: const InputDecoration(labelText: 'Matériel (ex. Machine, Haltères)'),
              ),
              const SizedBox(height: 16),
              Text('Niveau', style: PeachText.label()),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  PeachChip(label: 'Aucun', selected: _level == null, onTap: () => setState(() => _level = null)),
                  for (final l in Level.values)
                    PeachChip(label: l.label, selected: _level == l, onTap: () => setState(() => _level = l)),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                maxLines: null,
                minLines: 2,
                decoration: const InputDecoration(labelText: 'En bref (facultatif)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _steps,
                maxLines: null,
                minLines: 3,
                decoration: const InputDecoration(labelText: 'Comment faire (une étape par ligne)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tips,
                maxLines: null,
                minLines: 2,
                decoration: const InputDecoration(labelText: 'Conseils (un par ligne)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _errors,
                maxLines: null,
                minLines: 2,
                decoration: const InputDecoration(labelText: 'Attention / erreurs (une par ligne)'),
              ),
              const SizedBox(height: 16),
              PeachCard(
                child: Row(
                  children: [
                    Icon(
                      _video == null ? Icons.videocam_off_rounded : Icons.videocam_rounded,
                      color: _video == null ? Peach.muted : Peach.pink,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _video == null ? 'Pas de vidéo' : 'Vidéo : ${_video!.split('/').last}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_video != null)
                      IconButton(
                        tooltip: 'Retirer la vidéo',
                        onPressed: () => setState(() => _video = null),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    TextButton(onPressed: _pickVideo, child: Text(_video == null ? 'Ajouter' : 'Changer')),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              PeachButton(
                label: _saving ? 'Enregistrement…' : 'Enregistrer',
                icon: Icons.check_rounded,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
