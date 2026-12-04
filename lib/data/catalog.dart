import 'models.dart';

/// Catalogue d'exercices de base. Les vidéos et images viendront de la
/// base de connaissance (champ [Exercise.videoUrl]).
const exercises = <Exercise>[
  Exercise(
    id: 'hipthrust',
    name: 'Hip thrust à la barre',
    muscle: 'Grand fessier',
    group: MuscleGroup.grand,
    equipment: 'Barre + banc',
    level: Level.inter,
    steps: [
      'Haut du dos calé contre le banc, barre posée sur les hanches avec une mousse.',
      'Pieds à plat, écartés largeur de hanches, tibias verticaux en haut du mouvement.',
      'Pousse dans les talons et monte jusqu’à aligner épaules, hanches et genoux.',
      'Serre les fessiers une seconde en haut, puis redescends sous contrôle.',
    ],
    tips: [
      'Garde le menton rentré et le regard vers l’avant.',
      'Bascule légèrement le bassin vers l’arrière en haut pour bien contracter.',
    ],
    errors: ['Cambrer le bas du dos en fin de mouvement.', 'Pousser sur la pointe des pieds.'],
  ),
  Exercise(
    id: 'bulgare',
    name: 'Squat bulgare',
    muscle: 'Grand fessier',
    group: MuscleGroup.grand,
    equipment: 'Haltères + banc',
    level: Level.inter,
    steps: [
      'Pied arrière posé sur le banc, pied avant assez loin devant.',
      'Buste légèrement penché vers l’avant pour cibler le fessier.',
      'Descends jusqu’à ce que la cuisse avant soit parallèle au sol.',
      'Remonte en poussant dans le talon avant.',
    ],
    tips: ['Plus le pied avant est loin, plus le fessier travaille.', 'Commence par la jambe la plus faible.'],
    errors: ['Genou avant qui rentre vers l’intérieur.', 'Pousser avec la jambe arrière.'],
  ),
  Exercise(
    id: 'rdl',
    name: 'Soulevé de terre roumain',
    muscle: 'Ischios & fessiers',
    group: MuscleGroup.ischios,
    equipment: 'Barre',
    level: Level.inter,
    steps: [
      'Debout, barre en main, genoux légèrement fléchis.',
      'Pousse les hanches vers l’arrière en gardant le dos plat.',
      'Descends la barre le long des cuisses jusqu’à sentir l’étirement des ischios.',
      'Remonte en ramenant les hanches vers l’avant.',
    ],
    tips: ['La barre reste collée aux jambes.', 'Pense « fesses vers le mur derrière toi ».'],
    errors: ['Arrondir le dos.', 'Plier trop les genoux, ce qui transforme le mouvement en squat.'],
  ),
  Exercise(
    id: 'abduction',
    name: 'Abduction à la machine',
    muscle: 'Moyen fessier',
    group: MuscleGroup.moyen,
    equipment: 'Machine',
    level: Level.debut,
    steps: [
      'Assise, dos contre le dossier, coussins à l’extérieur des genoux.',
      'Écarte les jambes en contrôlant le mouvement.',
      'Marque une pause en ouverture maximale.',
      'Reviens lentement sans laisser les charges se toucher.',
    ],
    tips: ['Buste penché vers l’avant : plus de travail du haut des fessiers.'],
    errors: ['Donner des à-coups pour ouvrir.'],
  ),
  Exercise(
    id: 'kickback',
    name: 'Kickback à la poulie',
    muscle: 'Grand fessier',
    group: MuscleGroup.grand,
    equipment: 'Poulie + sangle',
    level: Level.debut,
    steps: [
      'Sangle à la cheville, face à la poulie, mains en appui.',
      'Jambe tendue ou légèrement fléchie, pousse le talon vers l’arrière.',
      'Contracte le fessier en fin de mouvement.',
      'Reviens lentement sans poser le pied.',
    ],
    tips: ['Garde le bassin face à la machine.'],
    errors: ['Cambrer le dos pour monter la jambe plus haut.'],
  ),
  Exercise(
    id: 'fentes',
    name: 'Fentes marchées',
    muscle: 'Quadriceps & fessiers',
    group: MuscleGroup.quadri,
    equipment: 'Haltères',
    level: Level.debut,
    steps: [
      'Haltères en main, debout, pieds serrés.',
      'Grand pas vers l’avant, descends le genou arrière vers le sol.',
      'Pousse sur le talon avant pour enchaîner le pas suivant.',
    ],
    tips: ['Des pas plus longs sollicitent davantage les fessiers.'],
    errors: ['Genou avant qui rentre vers l’intérieur.'],
  ),
  Exercise(
    id: 'stepup',
    name: 'Step-up sur box',
    muscle: 'Quadriceps & fessiers',
    group: MuscleGroup.quadri,
    equipment: 'Haltères + box',
    level: Level.inter,
    steps: [
      'Pied entier posé sur la box.',
      'Monte en poussant uniquement sur la jambe du haut.',
      'Redescends lentement.',
    ],
    tips: ['Une box haute cible plus le fessier.'],
    errors: ['S’aider de la jambe au sol.'],
  ),
  Exercise(
    id: 'monster',
    name: 'Monster walk à l’élastique',
    muscle: 'Moyen fessier',
    group: MuscleGroup.moyen,
    equipment: 'Élastique',
    level: Level.debut,
    steps: [
      'Élastique au-dessus des genoux ou aux chevilles.',
      'Demi-squat, pieds écartés.',
      'Avance en pas latéraux en gardant la tension.',
    ],
    tips: ['Idéal en échauffement avant les mouvements lourds.'],
    errors: ['Laisser les genoux se rapprocher.'],
  ),
];

final exerciseById = {for (final e in exercises) e.id: e};

const programs = <ProgramSession>[
  ProgramSession(
    id: 'A',
    letter: 'A',
    name: 'Séance A · Fessiers lourds',
    minutes: 55,
    exercises: [
      PlannedExercise('hipthrust', sets: 4, reps: 8),
      PlannedExercise('bulgare', sets: 3, reps: 10),
      PlannedExercise('rdl', sets: 3, reps: 10),
      PlannedExercise('abduction', sets: 3, reps: 15),
    ],
  ),
  ProgramSession(
    id: 'B',
    letter: 'B',
    name: 'Séance B · Fessiers & ischios',
    minutes: 50,
    exercises: [
      PlannedExercise('rdl', sets: 4, reps: 8),
      PlannedExercise('fentes', sets: 3, reps: 12),
      PlannedExercise('kickback', sets: 3, reps: 15),
      PlannedExercise('stepup', sets: 3, reps: 10),
    ],
  ),
  ProgramSession(
    id: 'C',
    letter: 'C',
    name: 'Séance C · Moyen fessier',
    minutes: 45,
    exercises: [
      PlannedExercise('monster', sets: 3, reps: 20),
      PlannedExercise('abduction', sets: 4, reps: 15),
      PlannedExercise('kickback', sets: 3, reps: 15),
      PlannedExercise('stepup', sets: 3, reps: 12),
    ],
  ),
];

/// Base de connaissance : emplacements génériques, à remplacer par le
/// contenu de Logan (vidéos, images, conseils, recettes).
const articles = <Article>[
  Article(
    id: 'a1',
    category: ArticleCategory.technique,
    kind: 'Vidéo',
    title: '[Titre de la vidéo technique]',
    summary: '[Résumé en une phrase]',
    body: ['[Paragraphe 1 de la base de connaissance]', '[Paragraphe 2]'],
    relatedExerciseIds: ['hipthrust', 'abduction'],
  ),
  Article(
    id: 'a2',
    category: ArticleCategory.nutrition,
    kind: 'Article',
    title: '[Titre de l’article nutrition]',
    summary: '[Résumé en une phrase]',
    body: ['[Paragraphe 1 de la base de connaissance]', '[Paragraphe 2]'],
  ),
  Article(
    id: 'a3',
    category: ArticleCategory.recuperation,
    kind: 'Article',
    title: '[Titre de l’article récupération]',
    summary: '[Résumé en une phrase]',
    body: ['[Paragraphe 1 de la base de connaissance]', '[Paragraphe 2]'],
  ),
  Article(
    id: 'a4',
    category: ArticleCategory.technique,
    kind: 'Fiche',
    title: '[Titre de la fiche technique]',
    summary: '[Résumé en une phrase]',
    body: ['[Paragraphe 1 de la base de connaissance]', '[Paragraphe 2]'],
    relatedExerciseIds: ['rdl'],
  ),
  Article(
    id: 'a5',
    category: ArticleCategory.motivation,
    kind: 'Article',
    title: '[Titre de l’article motivation]',
    summary: '[Résumé en une phrase]',
    body: ['[Paragraphe 1 de la base de connaissance]', '[Paragraphe 2]'],
  ),
  Article(
    id: 'a6',
    category: ArticleCategory.nutrition,
    kind: 'Recette',
    title: '[Titre de la recette]',
    summary: '[Résumé en une phrase]',
    body: ['[Ingrédients]', '[Préparation]'],
  ),
];

/// Conseil du jour : tourne chaque jour dans cette liste.
const dailyTips = <String>['[Conseil du jour n°1]', '[Conseil du jour n°2]', '[Conseil du jour n°3]'];
