import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/pack_import.dart';
import '../services/video_store.dart';

/// Toute la bibliothèque d'exercices : ceux de Peachy, la base importée depuis
/// le téléphone et les exercices créés ou modifiés à la main.
///
/// La base importée (exercises.json + vidéos) reste dans le dossier privé de
/// l'appli sur le téléphone : `Android/data/fr.peachy.app/files/peachy_content/`.
class ExerciseLibrary extends ChangeNotifier {
  ExerciseLibrary({required SharedPreferences prefs, Directory? contentDir, VideoStore? store})
    // ignore: prefer_initializing_formals
    : _prefs = prefs,
      // ignore: prefer_initializing_formals
      _contentDir = contentDir,
      store = store ?? VideoStore() {
    _loadEdits();
  }

  static const packFile = 'exercises.json';
  static const _kCustom = 'custom_exercises';
  static const _kOverrides = 'exercise_overrides';
  static const _kHidden = 'hidden_exercises';

  final SharedPreferences _prefs;
  Directory? _contentDir;

  /// Le dépôt GitHub privé d'où viennent la base et les vidéos.
  final VideoStore store;

  /// Téléchargement de toutes les vidéos en cours : (faites, total).
  (int, int)? bulk;

  List<Exercise> _imported = [];
  List<Exercise> _custom = [];
  Map<String, Exercise> _overrides = {};
  Set<String> _hidden = {};
  int videoCount = 0;
  bool loading = false;

  late List<Exercise> _all;
  late Map<String, Exercise> _byId;

  // ---------------------------------------------------------------- lecture

  List<Exercise> get all => _all;
  List<Exercise> get imported => _imported;
  bool get hasPack => _imported.isNotEmpty;

  /// L'exercice, même supprimé ou inconnu (pour l'historique).
  Exercise get(String id) => _byId[id] ?? Exercise.missing(id);
  Exercise? find(String id) => _hidden.contains(id) ? null : _byId[id];
  bool isEdited(String id) => _overrides.containsKey(id);

  Future<Directory> contentDir() async {
    if (_contentDir != null) return _contentDir!;
    final base = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'peachy_content'));
    await dir.create(recursive: true);
    return _contentDir = dir;
  }

  String? get contentPath => _contentDir?.path;

  /// Le fichier vidéo d'un exercice, s'il existe sur le téléphone.
  File? videoFile(Exercise e) {
    final v = e.videoPath;
    if (v == null || v.isEmpty) return null;
    final path = p.isAbsolute(v) ? v : (_contentDir == null ? null : p.join(_contentDir!.path, v));
    if (path == null) return null;
    final f = File(path);
    return f.existsSync() ? f : null;
  }

  /// Aperçus présents sur le téléphone (noms de fichiers dans `thumbs/`).
  Set<String> _thumbs = {};
  int get thumbCount => _thumbs.length;

  /// L'image d'aperçu d'un exercice de la base, si elle est sur le téléphone.
  File? thumbFile(Exercise e) {
    final v = e.videoPath;
    final dir = _contentDir;
    if (v == null || v.isEmpty || dir == null) return null;
    final name = '${p.basenameWithoutExtension(v)}.jpg';
    return _thumbs.contains(name) ? File(p.join(dir.path, 'thumbs', name)) : null;
  }

  Future<void> _scanThumbs() async {
    final d = Directory(p.join((await contentDir()).path, 'thumbs'));
    _thumbs = !await d.exists()
        ? {}
        : {
            await for (final f in d.list())
              if (f is File && f.path.endsWith('.jpg')) p.basename(f.path),
          };
  }

  /// Récupère les aperçus de tous les exercices (un seul fichier d'environ 5 Mo).
  Future<int> syncThumbs() async {
    final dir = await contentDir();
    final zip = await store.fetchThumbs(dir);
    if (zip == null) return 0;
    final out = Directory(p.join(dir.path, 'thumbs'));
    await out.create(recursive: true);
    final input = InputFileStream(zip.path);
    try {
      for (final entry in ZipDecoder().decodeStream(input)) {
        if (!entry.isFile || !entry.name.toLowerCase().endsWith('.jpg')) continue;
        final o = OutputFileStream(p.join(out.path, p.basename(entry.name)));
        entry.writeContent(o);
        await o.close();
      }
    } finally {
      await input.close();
    }
    await zip.delete();
    await _scanThumbs();
    notifyListeners();
    return _thumbs.length;
  }

  /// Le nom de la vidéo dans le dépôt privé, pour un exercice de la base.
  String? remoteVideo(Exercise e) {
    final v = e.videoPath;
    // Un nom simple (« 246.mp4 ») désigne une vidéo de la base, même pour un
    // exercice créé à la main ; les vidéos ajoutées par l'utilisatrice sont
    // dans un sous-dossier ou ont un chemin absolu.
    if (e.source == ExerciseSource.builtin || v == null || v.isEmpty || p.isAbsolute(v) || v.contains('/')) {
      return null;
    }
    return v;
  }

  /// Télécharge la vidéo d'un exercice depuis le dépôt privé (une seule fois).
  Future<File?> downloadVideo(Exercise e) async {
    final name = remoteVideo(e);
    if (name == null) return null;
    final dir = await contentDir();
    final had = File(p.join(dir.path, name)).existsSync();
    final f = await store.fetch(name, dir);
    if (f != null && !had) {
      videoCount++;
      notifyListeners();
    }
    return f;
  }

  /// Récupère la dernière base (exercises.json) depuis le dépôt privé.
  Future<int> syncPack() async {
    loading = true;
    notifyListeners();
    try {
      final f = await store.fetchPack(await contentDir());
      if (f == null) throw const VideoError('La base n’est pas dans le dépôt GitHub.');
    } finally {
      loading = false;
    }
    await loadPack();
    try {
      await syncThumbs();
    } catch (e) {
      debugPrint('Aperçus non téléchargés : $e');
    }
    return _imported.length;
  }

  /// Au démarrage : la base du téléphone, sinon celle du dépôt si le jeton est là.
  Future<void> start() async {
    await loadPack();
    if (await store.token() == null) return;
    try {
      if (!hasPack) {
        await syncPack();
      } else if (_thumbs.isEmpty) {
        await syncThumbs();
      }
    } catch (e) {
      debugPrint('Base non téléchargée : $e');
    }
  }

  /// Télécharge toutes les vidéos manquantes, pour s'entraîner sans réseau.
  /// Renvoie le nombre de vidéos téléchargées.
  Future<int> downloadAll() async {
    final names = {for (final e in _imported) ?remoteVideo(e)}.toList();
    var done = 0, fetched = 0;
    bulk = (0, names.length);
    notifyListeners();
    try {
      final dir = await contentDir();
      for (final name in names) {
        if (!File(p.join(dir.path, name)).existsSync()) {
          if (await store.fetch(name, dir) != null) fetched++;
        }
        bulk = (++done, names.length);
        notifyListeners();
      }
    } finally {
      bulk = null;
      videoCount = await (await contentDir())
          .list()
          .where((f) => f is File && f.path.toLowerCase().endsWith('.mp4'))
          .length;
      notifyListeners();
    }
    return fetched;
  }

  void _rebuild() {
    final merged = <String, Exercise>{};
    for (final e in [..._custom, ...builtinExercises, ..._imported]) {
      merged[e.id] = _overrides[e.id] ?? e;
    }
    _byId = merged;
    _all = [
      for (final e in merged.values)
        if (!_hidden.contains(e.id)) e,
    ];
  }

  void _loadEdits() {
    _custom = _decodeList(_kCustom);
    _overrides = {for (final e in _decodeList(_kOverrides)) e.id: e};
    _hidden = {...?_prefs.getStringList(_kHidden)};
    _rebuild();
  }

  List<Exercise> _decodeList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> _saveEdits() async {
    await _prefs.setString(_kCustom, jsonEncode(_custom.map((e) => e.toJson()).toList()));
    await _prefs.setString(_kOverrides, jsonEncode(_overrides.values.map((e) => e.toJson()).toList()));
    await _prefs.setStringList(_kHidden, _hidden.toList());
  }

  // ---------------------------------------------------------------- base importée

  /// Charge la base présente dans le dossier de contenu (au démarrage).
  Future<void> loadPack() async {
    loading = true;
    notifyListeners();
    try {
      final dir = await contentDir();
      final file = File(p.join(dir.path, packFile));
      if (await file.exists()) {
        final text = await file.readAsString();
        _imported = await compute(_parsePack, text);
      } else {
        _imported = [];
      }
      videoCount = await dir.list().where((f) => f is File && f.path.toLowerCase().endsWith('.mp4')).length;
      await _scanThumbs();
    } catch (e) {
      debugPrint('Base d’exercices illisible : $e');
      _imported = [];
    } finally {
      loading = false;
      _rebuild();
      notifyListeners();
    }
  }

  static List<Exercise> _parsePack(String text) => PackImport.parse(jsonDecode(text) as Map<String, dynamic>);

  /// Importe un .zip contenant exercises.json et les vidéos `<id>.mp4`.
  Future<int> importZip(String zipPath) async {
    loading = true;
    notifyListeners();
    try {
      final dir = await contentDir();
      final input = InputFileStream(zipPath);
      try {
        final archive = ZipDecoder().decodeStream(input);
        for (final entry in archive) {
          if (!entry.isFile) continue;
          // On aplatit les dossiers : seul le nom du fichier compte.
          final name = p.basename(entry.name);
          final lower = name.toLowerCase();
          if (lower != packFile && !lower.endsWith('.mp4')) continue;
          final out = OutputFileStream(p.join(dir.path, name));
          entry.writeContent(out);
          await out.close();
        }
      } finally {
        await input.close();
      }
    } finally {
      loading = false;
    }
    await loadPack();
    return _imported.length;
  }

  /// Importe un exercises.json choisi seul (les vidéos peuvent être copiées à part).
  Future<int> importJson(String jsonPath) async {
    final dir = await contentDir();
    await File(jsonPath).copy(p.join(dir.path, packFile));
    await loadPack();
    return _imported.length;
  }

  // ---------------------------------------------------------------- créer, modifier, supprimer

  String newId() => 'custom_${const Uuid().v4().substring(0, 8)}';

  /// Enregistre un exercice créé ou modifié.
  Future<void> save(Exercise e) async {
    if (e.source == ExerciseSource.custom) {
      final i = _custom.indexWhere((x) => x.id == e.id);
      i >= 0 ? _custom[i] = e : _custom.insert(0, e);
    } else {
      _overrides[e.id] = e;
    }
    _hidden.remove(e.id);
    await _saveEdits();
    _rebuild();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    final custom = _custom.indexWhere((x) => x.id == id);
    if (custom >= 0) {
      // L'historique garde le nom : on le cache plutôt que de l'effacer.
      _hidden.add(id);
    } else {
      _hidden.add(id);
      _overrides.remove(id);
    }
    await _saveEdits();
    _rebuild();
    notifyListeners();
  }

  Future<void> restore(String id) async {
    _hidden.remove(id);
    await _saveEdits();
    _rebuild();
    notifyListeners();
  }

  /// Annule les modifications d'un exercice de base ou importé.
  Future<void> resetEdits(String id) async {
    _overrides.remove(id);
    await _saveEdits();
    _rebuild();
    notifyListeners();
  }

  List<Exercise> get hiddenExercises => [
    for (final id in _hidden)
      if (_byId[id] != null) _byId[id]!,
  ];

  /// Copie une vidéo choisie sur le téléphone dans le dossier de l'appli.
  Future<String> attachVideo(String exerciseId, String sourcePath) async {
    final dir = Directory(p.join((await contentDir()).path, 'mes_videos'));
    await dir.create(recursive: true);
    final ext = p.extension(sourcePath).isEmpty ? '.mp4' : p.extension(sourcePath);
    final target = p.join(dir.path, '$exerciseId$ext');
    await File(sourcePath).copy(target);
    return p.relative(target, from: (await contentDir()).path);
  }
}
