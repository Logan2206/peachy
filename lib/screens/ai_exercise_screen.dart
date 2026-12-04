import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../services/claude_service.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_thumb.dart';
import 'exercise_detail_screen.dart';
import 'exercise_editor_screen.dart';

/// « Créer avec Claude » : prends la machine en photo ou tape un nom. Claude
/// cherche d'abord dans ta bibliothèque, sinon il écrit la fiche, que tu relis
/// et modifies avant de l'ajouter.
///
/// En [pickMode] (pendant une séance), renvoie l'id de l'exercice choisi.
class AiExerciseScreen extends StatefulWidget {
  const AiExerciseScreen({super.key, this.pickMode = false, this.initialText = ''});
  final bool pickMode;
  final String initialText;

  static Future<String?> open(BuildContext context, {bool pickMode = false, String initialText = ''}) =>
      Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => AiExerciseScreen(pickMode: pickMode, initialText: initialText),
        ),
      );

  @override
  State<AiExerciseScreen> createState() => _AiExerciseScreenState();
}

class _AiExerciseScreenState extends State<AiExerciseScreen> {
  late final _text = TextEditingController(text: widget.initialText);
  final _keyField = TextEditingController();
  Uint8List? _photo;
  String? _apiKey;
  bool _keyLoaded = false;
  bool _editingKey = false;
  bool _busy = false;
  AiOutcome? _outcome;
  final List<String> _notThese = [];

  @override
  void initState() {
    super.initState();
    _loadKey();
  }

  @override
  void dispose() {
    _text.dispose();
    _keyField.dispose();
    super.dispose();
  }

  Future<void> _loadKey() async {
    String? k;
    try {
      k = await context.read<ClaudeKeyStore>().read();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _apiKey = k;
      _keyLoaded = true;
      _editingKey = k == null;
    });
  }

  Future<void> _saveKey() async {
    final k = _keyField.text.trim();
    if (k.isEmpty) return;
    await context.read<ClaudeKeyStore>().write(k);
    _keyField.clear();
    setState(() {
      _apiKey = k;
      _editingKey = false;
    });
  }

  Future<void> _forgetKey() async {
    await context.read<ClaudeKeyStore>().write(null);
    setState(() {
      _apiKey = null;
      _editingKey = true;
    });
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1568, maxHeight: 1568, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _outcome = null;
        _notThese.clear();
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Impossible d’ouvrir l’appareil photo.')));
    }
  }

  Future<void> _ask({bool newSearch = true}) async {
    final key = _apiKey;
    if (key == null) return;
    if (newSearch) _notThese.clear();
    FocusScope.of(context).unfocus();
    final lib = context.read<ExerciseLibrary>();
    final ai = context.read<ExerciseAI>()..newId = lib.newId;
    setState(() {
      _busy = true;
      _outcome = null;
    });
    final out = await ai.ask(
      apiKey: key,
      library: lib.all,
      text: _text.text,
      photo: _photo,
      notThese: List.of(_notThese),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _outcome = out;
    });
  }

  void _notThis(Exercise e) {
    _notThese.add(e.id);
    _ask(newSearch: false);
  }

  Future<void> _choose(String id) async {
    if (widget.pickMode) {
      Navigator.of(context).pop(id);
    } else {
      await ExerciseDetailScreen.open(context, id);
    }
  }

  Future<void> _review(Exercise draft) async {
    final id = await ExerciseEditorScreen.open(context, exercise: draft, isNew: true);
    if (id == null || !mounted) return;
    if (widget.pickMode) {
      Navigator.of(context).pop(id);
    } else {
      Navigator.of(context).pop();
      await ExerciseDetailScreen.open(context, id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text('Créer avec Claude', style: PeachText.display(size: 20)),
          actions: [
            if (_apiKey != null)
              PopupMenuButton<String>(
                tooltip: 'Réglages de l’IA',
                onSelected: (v) => v == 'change' ? setState(() => _editingKey = true) : _forgetKey(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'change', child: Text('Changer la clé API')),
                  PopupMenuItem(value: 'forget', child: Text('Oublier la clé API')),
                ],
              ),
          ],
        ),
        body: !_keyLoaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [if (_editingKey) _keyCard() else ..._askSection()],
              ),
      ),
    );
  }

  Widget _keyCard() => PeachCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.key_rounded, color: Peach.pink),
            const SizedBox(width: 10),
            Expanded(child: Text('Ta clé API Claude', style: PeachText.display(size: 18))),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Colle ta clé Anthropic (la même que dans Orbit). Elle reste chiffrée sur ce téléphone et ne sert '
          'qu’à parler à Claude.',
          style: TextStyle(color: Peach.muted),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _keyField,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'Clé API (sk-ant-…)'),
          onSubmitted: (_) => _saveKey(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (_apiKey != null)
              TextButton(onPressed: () => setState(() => _editingKey = false), child: const Text('Annuler')),
            const Spacer(),
            FilledButton(onPressed: _saveKey, child: const Text('Enregistrer')),
          ],
        ),
      ],
    ),
  );

  List<Widget> _askSection() => [
    const Text(
      'Prends la machine en photo ou tape le nom de l’exercice. Claude cherche d’abord dans ta bibliothèque, '
      'sinon il écrit la fiche. Tu la relis avant de l’ajouter.',
      style: TextStyle(color: Peach.muted),
    ),
    const SizedBox(height: 14),
    if (_photo != null)
      Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.memory(_photo!, height: 220, width: double.infinity, fit: BoxFit.cover),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filled(
              tooltip: 'Retirer la photo',
              onPressed: () => setState(() => _photo = null),
              icon: const Icon(Icons.close_rounded),
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Peach.ink),
            ),
          ),
        ],
      )
    else
      Row(
        children: [
          Expanded(
            child: _PhotoButton(
              icon: Icons.photo_camera_rounded,
              label: 'Prendre une photo',
              onTap: () => _pick(ImageSource.camera),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _PhotoButton(
              icon: Icons.photo_library_rounded,
              label: 'Choisir une photo',
              onTap: () => _pick(ImageSource.gallery),
            ),
          ),
        ],
      ),
    const SizedBox(height: 14),
    TextField(
      controller: _text,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: _photo == null ? 'Nom de l’exercice (ex. kickback, hip thrust)' : 'Précision (facultatif)',
        prefixIcon: const Icon(Icons.edit_rounded, color: Peach.muted),
      ),
      onSubmitted: (_) => _busy ? null : _ask(),
    ),
    const SizedBox(height: 14),
    PeachButton(
      label: _busy ? 'Claude réfléchit…' : 'Demander à Claude',
      icon: Icons.auto_awesome_rounded,
      onPressed: _busy ? null : _ask,
    ),
    const SizedBox(height: 18),
    if (_busy)
      const Center(
        child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()),
      ),
    if (_outcome != null) ..._result(_outcome!),
  ];

  List<Widget> _result(AiOutcome o) => switch (o) {
    AiExisting(:final exercise, :final reason, :final also) => [
      SectionTitle('Déjà dans ta bibliothèque'),
      const SizedBox(height: 8),
      _ExerciseRow(exercise: exercise, onTap: () => _choose(exercise.id)),
      if (reason.isNotEmpty) ...[const SizedBox(height: 6), Text(reason, style: const TextStyle(color: Peach.muted))],
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(onPressed: () => _notThis(exercise), child: const Text('Ce n’est pas ça')),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: () => _choose(exercise.id),
              child: Text(widget.pickMode ? 'Ajouter à la séance' : 'Voir l’exercice'),
            ),
          ),
        ],
      ),
      ..._also(also),
    ],
    AiDraft(:final exercise, :final machine, :final also) => [
      SectionTitle(machine.isEmpty ? 'Nouvel exercice' : machine),
      const SizedBox(height: 8),
      PeachCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(exercise.name, style: PeachText.display(size: 20)),
            const SizedBox(height: 4),
            Text(
              [exercise.category.label, exercise.muscle, exercise.equipment].where((x) => x.isNotEmpty).join(' · '),
              style: const TextStyle(color: Peach.muted),
            ),
            if (exercise.description != null) ...[const SizedBox(height: 10), Text(exercise.description!)],
            if (exercise.steps.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final (i, step) in exercise.steps.indexed)
                Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('${i + 1}. $step')),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      PeachButton(label: 'Relire et ajouter', icon: Icons.edit_note_rounded, onPressed: () => _review(exercise)),
      ..._also(also),
    ],
    AiUnknown(:final reason) => [EmptyHint(reason)],
    AiFailed(:final message) => [
      PeachCard(
        color: Peach.peachPale,
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Peach.brick),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ],
  };

  List<Widget> _also(List<Exercise> also) => [
    if (also.isNotEmpty) ...[
      const SizedBox(height: 20),
      SectionTitle('Aussi sur cette machine'),
      const SizedBox(height: 8),
      for (final e in also)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ExerciseRow(exercise: e, onTap: () => _choose(e.id)),
        ),
    ],
  ];
}

class _PhotoButton extends StatelessWidget {
  const _PhotoButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PeachCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
    child: Column(
      children: [
        Icon(icon, color: Peach.pink, size: 32),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({required this.exercise, required this.onTap});
  final Exercise exercise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PeachCard(
    padding: const EdgeInsets.all(12),
    onTap: onTap,
    child: Row(
      children: [
        ExerciseThumb(exercise: exercise),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(exercise.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text(
                [exercise.muscle, exercise.equipment].where((x) => x.isNotEmpty).join(' · '),
                style: const TextStyle(color: Peach.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: Peach.muted),
      ],
    ),
  );
}
