# Peachy 🍑

Appli Android de musculation orientée fessiers, connectée à la **Huawei Watch Fit 4**,
pensée pour le **Samsung Galaxy S24 Ultra**.

## Ce que fait l'appli

- **Accueil** : ta semaine, la séance du jour (rotation A → B → C), volume, record, conseil du jour, état de la montre.
- **Programmes** : Booty Builder 8 semaines (séances A, B, C) + séance libre.
- **Séance en cours** : charge et reps par série, coche de validation, minuteur de repos (+15 s / passer), ajout de séries et d'exercices. La séance survit à la fermeture de l'appli.
- **Bilan** : volume, séries, durée, nouveaux records, données montre, ressenti (Tout doux / Juteuse / Ça brûle), pluie de pêches.
- **Exercices** : recherche, filtres par muscle, fiche avec vidéo, zone ciblée, étapes, conseils, erreurs, stats perso.
- **Conseils & vidéos** : base de connaissance par catégorie, favoris.
- **Progrès** : graphique des charges, 1RM estimé, journal + calendrier, mensurations, photos avant/après.
- **Trophées & records** : badges et records perso calculés depuis tes séances.
- **Profil** : rappels de séance (jours + heure), objectif hebdo, temps de repos, niveau, montre.

Toutes les données restent sur le téléphone.

## La montre

La Watch Fit 4 ne fait pas tourner d'appli tierce et Huawei Health n'écrit pas dans Health Connect tout seul.
Chemin retenu (voir l'étude de faisabilité) :

```
Watch Fit 4 → Huawei Health → Health Sync → Health Connect → Peachy
```

- À l'enregistrement d'une séance, Peachy lit dans Health Connect la séance montre qui chevauche la sienne :
  durée, FC moyenne et max, calories. Si la montre n'a pas encore synchronisé, un bouton « Réessayer l'import » est proposé.
- Les rappels (fin de repos, jours de séance) sont des notifications du téléphone, relayées au poignet par Huawei Health
  (Huawei Health › Appareils › Watch Fit 4 › Notifications › activer Peachy).
- Les séries, reps et charges se saisissent dans l'appli : aucune API publique ne compte les répétitions.

L'écran **Profil › Huawei Watch Fit 4** guide la configuration en 4 étapes.

## Ma base d'exercices (contenu personnel)

La base d'exercices et les vidéos personnelles ne sont ni dans le code ni dans l'APK. Elles sont
sur la branche privée `content` de ce dépôt (`exercises.json` et `videos/<id>.mp4`).

Dans **Profil › Ma base d'exercices**, on colle un jeton GitHub *fine-grained* en lecture seule
(dépôt `peachy`, permission *Contents: Read-only*). Il est rangé chiffré sur le téléphone. L'appli
télécharge alors la base, puis chaque vidéo la première fois qu'on ouvre l'exercice, et la garde.
Un bouton télécharge toutes les vidéos d'un coup pour s'entraîner sans réseau.

Sans jeton, on peut toujours importer à la main :

- un `.zip` contenant `exercises.json` et les vidéos `<id>.mp4`, ou
- une copie par câble USB dans `Android/data/fr.peachy.app/files/peachy_content/`, puis « Rechercher ».

Le format attendu est décrit dans `lib/data/pack_import.dart`. On peut aussi créer, modifier,
dupliquer, supprimer et restaurer des exercices dans l'appli (stockés sur le téléphone).

## Base de connaissance

Les textes `[entre crochets]` sont des emplacements à remplir :

- `lib/data/catalog.dart` : `articles` (conseils, vidéos, recettes), `dailyTips` (conseil du jour),
  `videoUrl` des exercices.
- Photos avant/après : emplacements dans l'onglet Progrès › Corps.

## Développement

Stack : Flutter 3.50 (Dart 3.14), `provider`, `shared_preferences`, `health` (Health Connect),
`flutter_local_notifications`, `flutter_svg`.

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # téléphone branché en USB, débogage activé
flutter build apk      # APK dans build/app/outputs/flutter-apk/
```

Chaque push sur GitHub lance l'analyse, les tests et construit un APK, téléchargeable dans
l'onglet **Actions** du dépôt (artefact `peachy-apk`).

## Structure

```
lib/
  main.dart                 démarrage, thème, onboarding ou onglets
  theme/peach_theme.dart    palette pêche et typographies
  widgets/                  icônes custom (SVG), animations, composants
  data/                     modèles et catalogue (exercices, programmes, contenus)
  state/app_state.dart      séance en cours, historique, stats, records, trophées
  services/                 Health Connect et notifications
  screens/                  un fichier par écran
```

Polices : Nunito Sans, Bricolage Grotesque et Pacifico (SIL Open Font License).

## Créer un exercice avec Claude

Exercices › bouton ✨ : prends la machine en photo (ou tape un nom). Claude cherche d'abord dans ta bibliothèque
(doublon, autres exercices sur la même machine), sinon il rédige la fiche, que tu relis et modifies avant l'ajout.
La clé API Anthropic est collée une fois dans l'appli et rangée chiffrée sur le téléphone (Android Keystore).

## Inspiré d'Orbit

- Coach de charge (double progression : tout validé → +2,5 kg, ou +1 kg aux haltères ; bloquée 3 fois → −10 %).
- Séries d'échauffement (50 % × 10, 75 % × 5) sur le premier exercice, réglable dans Profil.
- Réglages de machine mémorisés par exercice, records signalés série par série.
- Bilan : muscles travaillés. Progrès : séries par zone dans la semaine.
- Planificateur : objectif, jours, durée, niveau, zones prioritaires, zone fragile.
