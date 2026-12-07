import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

/// La base d'exercices (exercises.json) et les vidéos sont dans le dépôt
/// GitHub privé (branche `content`). L'appli télécharge chaque fichier la
/// première fois, avec un jeton GitHub en lecture seule rangé chiffré sur le
/// téléphone, puis le garde.
class VideoStore {
  VideoStore({FlutterSecureStorage? storage, http.Client? client})
    : _storage = storage ?? const FlutterSecureStorage(),
      _client = client ?? http.Client();

  /// Coffre en mémoire seulement (tests).
  VideoStore.memory({String? token, http.Client? client})
    : _storage = null,
      _memory = token,
      _client = client ?? http.Client();

  static const repo = 'Logan2206/peachy';
  static const branch = 'content';
  static const _key = 'github_token';

  final FlutterSecureStorage? _storage;
  final http.Client _client;
  String? _memory;
  final Map<String, Future<File?>> _pending = {};

  Future<String?> token() async {
    final s = _storage;
    final v = s == null ? _memory : await s.read(key: _key);
    return (v == null || v.trim().isEmpty) ? null : v.trim();
  }

  Future<void> setToken(String? value) async {
    final v = value?.trim();
    final s = _storage;
    if (s == null) {
      _memory = v;
    } else if (v == null || v.isEmpty) {
      await s.delete(key: _key);
    } else {
      await s.write(key: _key, value: v);
    }
  }

  static Uri urlFor(String remotePath) => Uri.parse(
    'https://api.github.com/repos/$repo/contents/${remotePath.split('/').map(Uri.encodeComponent).join('/')}?ref=$branch',
  );

  /// Télécharge `videos/<fileName>` dans [dir]. Renvoie le fichier, `null`
  /// s'il n'existe pas, ou lève [VideoError] avec un message en clair.
  Future<File?> fetch(String fileName, Directory dir) =>
      _once('videos/$fileName', () => _download('videos/$fileName', File(p.join(dir.path, fileName))));

  /// Télécharge (ou remet à jour) exercises.json dans [dir].
  Future<File?> fetchPack(Directory dir) =>
      _once('exercises.json', () => _download('exercises.json', File(p.join(dir.path, 'exercises.json')), force: true));

  // Le rappel ne doit rien renvoyer : whenComplete attendrait sinon le
  // Future retiré de la table, c'est-à-dire lui-même.
  /// Télécharge (ou remet à jour) thumbs.zip, les aperçus de tous les exercices.
  Future<File?> fetchThumbs(Directory dir) =>
      _once('thumbs.zip', () => _download('thumbs.zip', File(p.join(dir.path, 'thumbs.zip')), force: true));

  Future<File?> _once(String key, Future<File?> Function() job) => _pending.putIfAbsent(
    key,
    () => job().whenComplete(() {
      _pending.remove(key);
    }),
  );

  Future<File?> _download(String remotePath, File target, {bool force = false}) async {
    if (!force && await target.exists()) return target;
    final dir = target.parent;
    final t = await token();
    if (t == null) throw const VideoError('Ajoute ton jeton GitHub dans Profil › Ma base d’exercices.');
    final req = http.Request('GET', urlFor(remotePath))
      ..headers.addAll({
        'Authorization': 'Bearer $t',
        'Accept': 'application/vnd.github.raw',
        'X-GitHub-Api-Version': '2022-11-28',
      });
    http.StreamedResponse res;
    try {
      res = await _client.send(req).timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const VideoError('Pas de connexion : le téléchargement n’a pas pu se faire.');
    }
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const VideoError('Ton jeton GitHub est refusé. Vérifie-le dans Profil › Ma base d’exercices.');
    }
    if (res.statusCode == 404) return null; // pas de fichier (pas de vidéo pour cet exercice)
    if (res.statusCode != 200) throw VideoError('GitHub n’a pas répondu (erreur ${res.statusCode}).');
    await dir.create(recursive: true);
    final tmp = File('${target.path}.part');
    final sink = tmp.openWrite();
    try {
      await res.stream.pipe(sink);
    } catch (_) {
      await tmp.delete().catchError((_) => tmp);
      throw const VideoError('Téléchargement interrompu. Réessaie.');
    }
    if (await target.exists()) await target.delete();
    return tmp.rename(target.path);
  }
}

class VideoError implements Exception {
  const VideoError(this.message);
  final String message;
  @override
  String toString() => message;
}
