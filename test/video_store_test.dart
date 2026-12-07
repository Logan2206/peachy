import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:peachy/services/video_store.dart';
import 'package:peachy/state/exercise_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Petit pack synthétique (aucun contenu réel dans le dépôt).
final _pack = {
  'exercises': [
    {'id': 1, 'title': 'Pont fessier test', 'category_id': 380, 'video_local': '1.mp4'},
    {'id': 2, 'title': 'Abductions test', 'category_id': 380, 'video_local': '2.mp4'},
  ],
};

void main() {
  late Directory dir;
  late List<http.Request> calls;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('peachy_store');
    calls = [];
  });
  tearDown(() => dir.deleteSync(recursive: true));

  MockClient github({int status = 200}) => MockClient((req) async {
    calls.add(req);
    final path = req.url.path;
    if (status != 200) return http.Response('', status);
    if (path.endsWith('/contents/exercises.json')) return http.Response.bytes(utf8.encode(jsonEncode(_pack)), 200);
    if (path.endsWith('/videos/1.mp4')) return http.Response.bytes([1, 2, 3], 200);
    if (path.endsWith('/contents/thumbs.zip')) {
      final zip = Archive()
        ..addFile(ArchiveFile.bytes('1.jpg', [9, 9]))
        ..addFile(ArchiveFile.bytes('2.jpg', [8, 8]));
      return http.Response.bytes(ZipEncoder().encode(zip), 200);
    }
    return http.Response('', 404);
  });

  test('télécharge une vidéo du dépôt privé avec le jeton, une seule fois', () async {
    final store = VideoStore.memory(token: ' github_pat_x ', client: github());
    final f = await store.fetch('1.mp4', dir);
    expect(f!.readAsBytesSync(), [1, 2, 3]);
    expect(calls.single.url.toString(), contains('repos/Logan2206/peachy/contents/videos/1.mp4?ref=content'));
    expect(calls.single.headers['Authorization'], 'Bearer github_pat_x');
    expect(calls.single.headers['Accept'], 'application/vnd.github.raw');
    expect(File('${dir.path}/1.mp4.part').existsSync(), isFalse);
    await store.fetch('1.mp4', dir);
    expect(calls, hasLength(1), reason: 'déjà sur le téléphone');
    expect(await store.fetch('9.mp4', dir), isNull, reason: 'pas de vidéo');
  });

  test('messages clairs : pas de jeton, jeton refusé', () async {
    await expectLater(
      VideoStore.memory(client: github()).fetch('1.mp4', dir),
      throwsA(isA<VideoError>().having((e) => e.message, 'message', contains('Ajoute ton jeton'))),
    );
    await expectLater(
      VideoStore.memory(token: 't', client: github(status: 401)).fetch('1.mp4', dir),
      throwsA(isA<VideoError>().having((e) => e.message, 'message', contains('refusé'))),
    );
    expect(calls, hasLength(1), reason: 'sans jeton, rien n’est envoyé');
  });

  test('la bibliothèque récupère la base puis les vidéos depuis le dépôt', () async {
    SharedPreferences.setMockInitialValues({});
    final lib = ExerciseLibrary(
      prefs: await SharedPreferences.getInstance(),
      contentDir: dir,
      store: VideoStore.memory(token: 't', client: github()),
    );
    await lib.start();
    expect(lib.imported.map((e) => e.name), ['Pont fessier test', 'Abductions test']);
    final pont = lib.get('pack_1');
    expect(lib.thumbCount, 2, reason: 'les aperçus arrivent avec la base');
    expect(lib.thumbFile(pont)!.readAsBytesSync(), [9, 9]);
    expect(File('${dir.path}/thumbs.zip').existsSync(), isFalse);
    expect(lib.videoFile(pont), isNull);
    expect(lib.remoteVideo(pont), '1.mp4');
    await lib.downloadVideo(pont);
    expect(lib.videoFile(pont), isNotNull);
    expect(lib.videoCount, 1);

    final n = await lib.downloadAll();
    expect(n, 0, reason: '1.mp4 est déjà là et 2.mp4 n’existe pas dans le dépôt');
    expect(lib.bulk, isNull);
    expect(calls.where((c) => c.url.path.endsWith('1.mp4')), hasLength(1));
  });

  test('sans jeton, le démarrage ne contacte pas GitHub', () async {
    SharedPreferences.setMockInitialValues({});
    final lib = ExerciseLibrary(
      prefs: await SharedPreferences.getInstance(),
      contentDir: dir,
      store: VideoStore.memory(client: github()),
    );
    await lib.start();
    expect(lib.hasPack, isFalse);
    expect(calls, isEmpty);
  });
}
