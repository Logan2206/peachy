import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Charge les vraies polices de l'app pour que les tests mesurent les textes
/// comme sur le téléphone (au lieu de la police de test Ahem).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
    }
    await loader.load();
  }

  await load('NunitoSans', [
    'NunitoSans-Regular.ttf',
    'NunitoSans-SemiBold.ttf',
    'NunitoSans-Bold.ttf',
    'NunitoSans-ExtraBold.ttf',
  ]);
  await load('BricolageGrotesque', ['BricolageGrotesque-SemiBold.ttf', 'BricolageGrotesque-ExtraBold.ttf']);
  await load('Pacifico', ['Pacifico-Regular.ttf']);
  await testMain();
}
