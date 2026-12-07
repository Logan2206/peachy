/// Les muscles du corps : explications, vue (face ou dos) et lien avec les
/// exercices.
library;

import 'text_utils.dart';

enum BodyView { face, dos }

enum Muscle {
  grandFessier(
    'Grand fessier',
    BodyView.dos,
    big: true,
    what: 'Le plus gros muscle du corps. C’est lui qui fait le volume et l’arrondi des fesses.',
    role:
        'Il tend la hanche : se relever d’une chaise, monter les escaliers, sprinter, pousser le bassin vers l’avant.',
    train: 'Hip thrust, pont fessier, squat profond, fentes, soulevé de terre roumain. Charge lourde et 8 à 12 reps pour le volume.',
    tip: 'Serre fort les fesses en haut du mouvement et garde le menton rentré pour ne pas cambrer.',
  ),
  moyenFessier(
    'Moyen fessier',
    BodyView.dos,
    big: false,
    what: 'Sur le côté et le haut de la fesse, sous la ceinture. Il donne la forme ronde vue de côté et de dos.',
    role: 'Il écarte la jambe et stabilise le bassin quand tu marches ou tiens sur une jambe. Il protège aussi les genoux.',
    train: 'Abductions (machine, poulie, élastique), marche latérale, clam shell, fentes et squats sur une jambe.',
    tip: 'Penche légèrement le buste en avant pendant les abductions pour mieux le sentir.',
  ),
  petitFessier(
    'Petit fessier',
    BodyView.dos,
    big: false,
    what: 'Le plus profond des fessiers, caché sous le moyen fessier.',
    role: 'Il aide le moyen fessier à écarter la jambe et à garder le bassin droit.',
    train: 'Les mêmes exercices que le moyen fessier : abductions, fire hydrant, travail sur une jambe.',
    tip: 'Mouvements lents et contrôlés : c’est un petit muscle qui travaille mieux sans élan.',
  ),
  ischios(
    'Ischio-jambiers',
    BodyView.dos,
    big: true,
    what: 'L’arrière des cuisses, de la fesse au genou. Ils font le pli fesse-cuisse bien dessiné.',
    role: 'Ils plient le genou et aident les fessiers à tendre la hanche.',
    train: 'Soulevé de terre roumain, leg curl, good morning, pont sur une jambe.',
    tip: 'Au soulevé roumain, pousse les fesses loin derrière et garde le dos plat : tu dois sentir l’étirement.',
  ),
  quadriceps(
    'Quadriceps',
    BodyView.face,
    big: true,
    what: 'L’avant de la cuisse, quatre muscles qui se rejoignent au-dessus du genou.',
    role: 'Ils tendent le genou : se lever, monter, sauter. Ils protègent aussi le genou.',
    train: 'Squat, presse, fentes, leg extension, step-up.',
    tip: 'Garde les genoux dans l’axe des pieds, sans qu’ils rentrent vers l’intérieur.',
  ),
  adducteurs(
    'Adducteurs',
    BodyView.face,
    big: false,
    what: 'L’intérieur des cuisses.',
    role: 'Ils ramènent la jambe vers l’autre et stabilisent le bassin dans les squats.',
    train: 'Machine à adducteurs, squat sumo, fentes latérales, Copenhagen plank.',
    tip: 'Squat pieds écartés et pointes ouvertes pour les faire travailler davantage.',
  ),
  mollets(
    'Mollets',
    BodyView.dos,
    big: false,
    what: 'L’arrière de la jambe, sous le genou.',
    role: 'Ils montent sur la pointe des pieds et amortissent chaque pas et chaque saut.',
    train: 'Élévations des mollets debout et assise, corde à sauter.',
    tip: 'Descends le talon bien bas et marque une pause en haut.',
  ),
  flechisseurs(
    'Fléchisseurs de hanche',
    BodyView.face,
    big: false,
    what: 'Devant la hanche, au pli de l’aine.',
    role: 'Ils montent le genou vers la poitrine. Trop raides, ils font cambrer et freinent les fessiers.',
    train: 'Montées de genoux, mountain climbers, relevés de jambes. Étire-les souvent.',
    tip: 'Après une journée assise, étire-les en fente basse avant une séance fessiers.',
  ),
  abdominaux(
    'Abdominaux',
    BodyView.face,
    big: false,
    what: 'Le grand droit (les « tablettes ») et le transverse, la gaine profonde du ventre.',
    role: 'Ils gainent le tronc, protègent le dos et transmettent la force entre le haut et le bas du corps.',
    train: 'Planche, crunch, relevés de jambes, dead bug, ab wheel.',
    tip: 'Rentre le nombril et souffle en contractant.',
  ),
  obliques(
    'Obliques',
    BodyView.face,
    big: false,
    what: 'Sur les côtés de la taille.',
    role: 'Ils font tourner et pencher le buste, et dessinent la taille.',
    train: 'Planche latérale, rotations russes, pallof press, crunch oblique.',
    tip: 'Préfère le gainage aux charges lourdes sur le côté pour une taille fine.',
  ),
  lombaires(
    'Lombaires',
    BodyView.dos,
    big: false,
    what: 'Le bas du dos, de chaque côté de la colonne.',
    role: 'Ils tiennent le dos droit et le protègent quand tu soulèves.',
    train: 'Superman, extensions au banc, bird dog, soulevé de terre avec un dos bien plat.',
    tip: 'Pas d’à-coups : monte jusqu’à l’alignement, pas plus haut.',
  ),
  dorsaux(
    'Dorsaux',
    BodyView.dos,
    big: true,
    what: 'Le grand dorsal et le milieu du dos (rhomboïdes), des aisselles à la taille.',
    role: 'Ils tirent les bras vers le bas et l’arrière. Un dos tonique fait paraître la taille plus fine.',
    train: 'Tirage vertical, rowing, tractions assistées, pull-over.',
    tip: 'Tire avec les coudes et serre les omoplates, pas avec les mains.',
  ),
  trapezes(
    'Trapèzes',
    BodyView.dos,
    big: false,
    what: 'Du cou au milieu du dos, entre les omoplates.',
    role: 'Ils haussent et rapprochent les épaules, et tiennent la posture.',
    train: 'Haussements d’épaules, face pull, rowing.',
    tip: 'Pour une jolie posture, travaille surtout le milieu (face pull) plutôt que le haut.',
  ),
  epaules(
    'Épaules',
    BodyView.face,
    big: false,
    what: 'Les deltoïdes (avant, côté, arrière) et la coiffe des rotateurs, qui tient l’articulation.',
    role: 'Elles lèvent les bras dans toutes les directions et dessinent le haut du corps.',
    train: 'Développé militaire, élévations latérales, oiseau, rotations externes.',
    tip: 'Charges légères et propres sur les élévations : l’épaule n’aime pas l’élan.',
  ),
  pectoraux(
    'Pectoraux',
    BodyView.face,
    big: true,
    what: 'La poitrine, sous la peau et la glande mammaire.',
    role: 'Ils poussent devant et rapprochent les bras. Les tonifier remonte et soutient la poitrine.',
    train: 'Pompes, développé couché, écartés, pec deck.',
    tip: 'Pompes sur les genoux d’abord : la bonne forme compte plus que le nombre.',
  ),
  biceps(
    'Biceps',
    BodyView.face,
    big: false,
    what: 'L’avant du bras.',
    role: 'Ils plient le coude et aident à tirer.',
    train: 'Curls haltères, curl marteau, curl à la poulie. Ils travaillent aussi dans les rowings.',
    tip: 'Coudes collés au corps, sans balancer.',
  ),
  triceps(
    'Triceps',
    BodyView.dos,
    big: false,
    what: 'L’arrière du bras.',
    role: 'Ils tendent le coude et aident à pousser. Ce sont eux qui raffermissent l’arrière du bras.',
    train: 'Extensions à la poulie, dips sur banc, kickback, pompes serrées.',
    tip: 'Garde le coude fixe, seul l’avant-bras bouge.',
  ),
  avantBras(
    'Avant-bras',
    BodyView.face,
    big: false,
    what: 'Entre le coude et le poignet.',
    role: 'Ils serrent la main et tiennent les charges.',
    train: 'Marche du fermier, curls poignets, suspension à la barre.',
    tip: 'Ta poigne lâche avant tes fessiers au soulevé ? Utilise des sangles.',
  );

  const Muscle(
    this.label,
    this.view, {
    required this.big,
    required this.what,
    required this.role,
    required this.train,
    required this.tip,
  });

  final String label;

  /// La vue où on le voit le mieux.
  final BodyView view;

  /// Les gros muscles récupèrent plus lentement.
  final bool big;
  final String what;
  final String role;
  final String train;
  final String tip;

  /// Heures pour récupérer après une grosse séance.
  int get recoveryHours => big ? 72 : 48;

  /// Les muscles booty, mis en avant dans Peachy.
  bool get booty => const {grandFessier, moyenFessier, petitFessier, ischios, quadriceps, adducteurs}.contains(this);
}

/// Les muscles travaillés par un exercice, avec leur part (0 à 100).
class Muscles {
  /// Correspondance des muscles de la base importée (`analytics_muscles_values`).
  static const packIds = <int, Muscle>{
    4: Muscle.pectoraux,
    5: Muscle.pectoraux,
    6: Muscle.pectoraux,
    7: Muscle.pectoraux,
    8: Muscle.pectoraux,
    11: Muscle.trapezes,
    12: Muscle.trapezes,
    13: Muscle.dorsaux,
    15: Muscle.dorsaux,
    16: Muscle.dorsaux,
    17: Muscle.lombaires,
    18: Muscle.obliques,
    19: Muscle.dorsaux,
    21: Muscle.trapezes,
    22: Muscle.epaules,
    23: Muscle.epaules,
    24: Muscle.epaules,
    25: Muscle.epaules,
    26: Muscle.dorsaux,
    28: Muscle.epaules,
    29: Muscle.epaules,
    30: Muscle.epaules,
    34: Muscle.biceps,
    35: Muscle.biceps,
    36: Muscle.biceps,
    39: Muscle.triceps,
    40: Muscle.triceps,
    41: Muscle.triceps,
    43: Muscle.avantBras,
    44: Muscle.avantBras,
    45: Muscle.avantBras,
    46: Muscle.avantBras,
    48: Muscle.avantBras,
    49: Muscle.avantBras,
    51: Muscle.abdominaux,
    52: Muscle.abdominaux,
    54: Muscle.obliques,
    55: Muscle.obliques,
    58: Muscle.grandFessier,
    59: Muscle.moyenFessier,
    60: Muscle.petitFessier,
    61: Muscle.petitFessier,
    64: Muscle.flechisseurs,
    66: Muscle.quadriceps,
    67: Muscle.quadriceps,
    68: Muscle.quadriceps,
    69: Muscle.quadriceps,
    71: Muscle.ischios,
    72: Muscle.ischios,
    73: Muscle.ischios,
    75: Muscle.adducteurs,
    76: Muscle.adducteurs,
    77: Muscle.adducteurs,
    78: Muscle.adducteurs,
    79: Muscle.adducteurs,
    80: Muscle.adducteurs,
    82: Muscle.moyenFessier,
    85: Muscle.mollets,
    86: Muscle.mollets,
    87: Muscle.mollets,
  };

  /// Lit `[{muscle_id, percentage}]` de la base importée : la part la plus
  /// forte par muscle.
  static Map<Muscle, int> fromPack(Object? raw) {
    final out = <Muscle, int>{};
    if (raw is! List) return out;
    for (final m in raw) {
      if (m is! Map) continue;
      final id = int.tryParse('${m['muscle_id']}');
      final pct = num.tryParse('${m['percentage']}')?.round() ?? 0;
      final muscle = packIds[id];
      if (muscle == null || pct <= 0) continue;
      if (pct > (out[muscle] ?? 0)) out[muscle] = pct.clamp(0, 100);
    }
    return out;
  }

  /// Seuils : au-dessus de [primary] le muscle est ciblé, au-dessus de
  /// [secondary] il aide.
  static const primary = 60;
  static const secondary = 25;

  static const _rules = <(List<String>, Map<Muscle, int>)>[
    (
      ['hip thrust', 'pont fessier', 'glute bridge'],
      {Muscle.grandFessier: 100, Muscle.ischios: 40, Muscle.moyenFessier: 30},
    ),
    (
      ['souleve', 'deadlift', 'roumain', 'rdl', 'good morning'],
      {Muscle.ischios: 100, Muscle.grandFessier: 80, Muscle.lombaires: 40},
    ),
    (['bulgare', 'fente', 'lunge', 'step'], {Muscle.quadriceps: 90, Muscle.grandFessier: 90, Muscle.moyenFessier: 40}),
    (['sumo'], {Muscle.grandFessier: 90, Muscle.adducteurs: 80, Muscle.quadriceps: 70}),
    (['squat', 'presse', 'hack'], {Muscle.quadriceps: 100, Muscle.grandFessier: 80, Muscle.adducteurs: 35}),
    (
      ['abduct', 'clam', 'marche laterale', 'fire hydrant', 'monster walk'],
      {Muscle.moyenFessier: 100, Muscle.petitFessier: 60},
    ),
    (['kickback', 'donkey'], {Muscle.grandFessier: 100, Muscle.ischios: 30}),
    (['leg curl', 'curl ischio', 'nordic'], {Muscle.ischios: 100}),
    (['leg extension', 'extension des jambes'], {Muscle.quadriceps: 100}),
    (['adduct'], {Muscle.adducteurs: 100}),
    (['mollet'], {Muscle.mollets: 100}),
  ];

  static const _byGroupText = <String, Muscle>{
    'grand fessier': Muscle.grandFessier,
    'moyen fessier': Muscle.moyenFessier,
    'petit fessier': Muscle.petitFessier,
    'ischio': Muscle.ischios,
    'quadri': Muscle.quadriceps,
    'adduct': Muscle.adducteurs,
    'mollet': Muscle.mollets,
    'abdo': Muscle.abdominaux,
    'oblique': Muscle.obliques,
    'lombaire': Muscle.lombaires,
    'dorsa': Muscle.dorsaux,
    'trapez': Muscle.trapezes,
    'epaule': Muscle.epaules,
    'deltoid': Muscle.epaules,
    'pector': Muscle.pectoraux,
    'biceps': Muscle.biceps,
    'triceps': Muscle.triceps,
    'avant-bras': Muscle.avantBras,
    'fessier': Muscle.grandFessier,
  };

  /// Devine les muscles d'un exercice sans données (exercices de Peachy ou
  /// créés à la main) : d'abord le nom, puis le muscle indiqué, puis la catégorie.
  static Map<Muscle, int> guess({required String name, required String muscle, required String category}) {
    final n = foldText(name);
    for (final (words, map) in _rules) {
      if (words.any(n.contains)) return map;
    }
    final out = <Muscle, int>{};
    final m = foldText(muscle);
    var first = true;
    for (final entry in _byGroupText.entries) {
      if (m.contains(entry.key) && !out.containsKey(entry.value)) {
        if (entry.key == 'fessier' && out.keys.any((x) => x.booty && x.name.contains('Fessier'))) continue;
        out[entry.value] = first ? 100 : 60;
        first = false;
      }
    }
    if (out.isNotEmpty) return out;
    final c = foldText(category);
    for (final entry in _byGroupText.entries) {
      if (c.contains(entry.key)) return {entry.value: 100};
    }
    return switch (c) {
      'jambes' => {Muscle.quadriceps: 100, Muscle.ischios: 50},
      'dos' => {Muscle.dorsaux: 100, Muscle.trapezes: 40},
      _ => const {},
    };
  }
}
