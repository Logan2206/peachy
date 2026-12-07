import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peachy/main.dart';
import 'package:peachy/state/app_state.dart';
import 'package:peachy/state/exercise_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<AppState> _state([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  await initializeDateFormatting('fr_FR');
  final p = await SharedPreferences.getInstance();
  return AppState(
    prefs: p,
    library: ExerciseLibrary(prefs: p, contentDir: Directory.systemTemp.createTempSync('peachy')),
    health: FakeHealth(),
    notifications: FakeNotifications(),
  );
}

Future<void> _settle(WidgetTester t) async {
  // Les animations en boucle empêchent pumpAndSettle : on avance le temps.
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _back(WidgetTester t) async {
  t.state<NavigatorState>(find.byType(Navigator).last).pop();
  await _settle(t);
}

void main() {
  testWidgets('onboarding then a full workout', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final s = await _state();
    await t.pumpWidget(PeachyApp(state: s));
    await _settle(t);

    expect(find.text('Peachy'), findsWidgets);
    await t.enterText(find.byType(TextField), 'Léa');
    await t.scrollUntilVisible(find.text('C’est parti ma pêche'), 300, scrollable: find.byType(Scrollable).first);
    await _settle(t);
    await t.tap(find.text('C’est parti ma pêche'));
    await _settle(t);

    expect(find.text('Coucou, Léa'), findsOneWidget);
    expect(find.text('Séance A · Fessiers lourds'), findsOneWidget);

    await t.tap(find.text('Go, on fait monter la pêche'));
    await _settle(t);
    expect(find.text('Terminer la séance'), findsOneWidget);

    // Saisit 60 kg et valide la première série.
    await t.enterText(find.byType(TextField).first, '60');
    await t.tap(find.byKey(const ValueKey('check-0-0')));
    await _settle(t);
    expect(find.text('Repos'), findsOneWidget);
    expect(s.active!.doneSets, 1);
    expect(s.active!.entries.first.sets.first.kg, 60);

    await t.tap(find.text('Passer'));
    await _settle(t);
    await t.tap(find.text('Terminer la séance'));
    await _settle(t);
    expect(find.text('Bravo ma pêche !'), findsOneWidget);

    await t.tap(find.text('Juteuse'));
    await t.scrollUntilVisible(find.text('Enregistrer ma séance'), 300, scrollable: find.byType(Scrollable).first);
    await _settle(t);
    await t.tap(find.text('Enregistrer ma séance'));
    await _settle(t);
    expect(s.logs, hasLength(1));
    expect(s.logs.first.mood?.label, 'Juteuse');

    await t.scrollUntilVisible(find.text('Retour à l’accueil'), 300, scrollable: find.byType(Scrollable).first);
    await _settle(t);
    await t.tap(find.text('Retour à l’accueil'));
    await _settle(t);
    expect(find.text('Séance du jour terminée'), findsOneWidget);
  });

  testWidgets('every tab and secondary screen renders', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final s = await _state({'profile': '{"firstName":"Léa","onboarded":true}'});
    await t.pumpWidget(PeachyApp(state: s));
    await _settle(t);

    for (final tab in ['Programmes', 'Exercices', 'Progrès', 'Profil', 'Accueil']) {
      await t.tap(find.text(tab).last);
      await _settle(t);
      expect(t.takeException(), isNull, reason: tab);
    }

    // Exercices → fiche
    await t.tap(find.text('Exercices').last);
    await _settle(t);
    await t.tap(find.text('Squat bulgare'));
    await _settle(t);
    expect(find.text('Muscles travaillés'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Comment faire'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('Comment faire'), findsOneWidget);
    await _back(t);
    await _settle(t);

    // Conseils → article
    await t.tap(find.text('Conseils, vidéos & recettes'));
    await _settle(t);
    expect(find.text('Conseils & vidéos'), findsOneWidget);
    await t.tap(find.text('[Titre de la vidéo technique]').first);
    await _settle(t);
    await t.tap(find.byTooltip('Ajouter aux favoris'));
    await _settle(t);
    expect(s.favorites, contains('a1'));
    await _back(t);
    await _settle(t);
    await _back(t);
    await _settle(t);

    // Progrès : journal et corps
    await t.tap(find.text('Progrès').last);
    await _settle(t);
    await t.tap(find.text('Journal'));
    await _settle(t);
    expect(find.text('Aucune séance ce mois-ci.'), findsOneWidget);
    await t.tap(find.text('Corps'));
    await _settle(t);
    expect(find.text('Tour de hanches'), findsOneWidget);

    // Trophées
    await t.tap(find.byTooltip('Trophées'));
    await _settle(t);
    expect(find.text('Mes trophées'), findsOneWidget);
    await _back(t);
    await _settle(t);

    // Profil → montre
    await t.tap(find.text('Profil').last);
    await _settle(t);
    await t.tap(find.text('Huawei Watch Fit 4'));
    await _settle(t);
    expect(find.text('Configuration en 4 étapes'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Connecter via Health Connect'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(t);
    await t.tap(find.text('Connecter via Health Connect'));
    await _settle(t);
    expect(s.profile.watchLinked, isTrue);
  });
}
