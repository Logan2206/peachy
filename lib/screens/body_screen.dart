import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/muscles.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/body_map.dart';
import '../widgets/common.dart';
import 'exercise_detail_screen.dart';

/// Mon corps : le pantin qui s'éclaire selon la récupération, et l'explication
/// de chaque muscle quand on le touche.
class BodyScreen extends StatefulWidget {
  const BodyScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BodyScreen()));

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends State<BodyScreen> {
  BodyView _view = BodyView.dos;
  Muscle? _selected;

  void _tap(Muscle m) {
    setState(() => _selected = m);
    showMuscleSheet(context, m).then((_) {
      if (mounted) setState(() => _selected = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final fatigue = s.fatigue();
    double f(Muscle m) => fatigue[m] ?? 0;
    final order = [...Muscle.values]..sort((a, b) => (b.booty ? 1 : 0).compareTo(a.booty ? 1 : 0));
    return PeachPage(
      title: 'Mon corps',
      children: [
        Row(
          children: [
            PeachChip(
              label: 'De dos',
              selected: _view == BodyView.dos,
              onTap: () => setState(() => _view = BodyView.dos),
            ),
            const SizedBox(width: 8),
            PeachChip(
              label: 'De face',
              selected: _view == BodyView.face,
              onTap: () => setState(() => _view = BodyView.face),
            ),
          ],
        ),
        PeachCard(
          child: Column(
            children: [
              BodyMap(view: _view, colorOf: (m) => Recovery.color(f(m)), selected: _selected, onTap: _tap, height: 400),
              const SizedBox(height: 10),
              const _Legend(),
              const SizedBox(height: 6),
              Text('Touche un muscle pour savoir à quoi il sert.', style: PeachText.label(size: 12)),
            ],
          ),
        ),
        const SectionTitle('Tous les muscles'),
        PeachCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final m in order)
                ListTile(
                  dense: true,
                  onTap: () => _tap(m),
                  leading: CircleAvatar(radius: 8, backgroundColor: Recovery.color(f(m))),
                  title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(_status(s, m, f(m))),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Peach.muted),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

String _status(AppState s, Muscle m, double fatigue) {
  final last = s.lastWorked(m);
  if (last == null) return 'Prêt · pas encore travaillé';
  final days = s.now.difference(last).inHours ~/ 24;
  final when = days == 0
      ? 'aujourd’hui'
      : days == 1
      ? 'hier'
      : days < 7
      ? 'il y a $days jours'
      : 'le ${DateFormat('d MMM', 'fr_FR').format(last)}';
  return fatigue < 0.05
      ? 'Prêt · travaillé $when'
      : '${Recovery.label(fatigue)} · ${Recovery.percent(fatigue)} % · $when';
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 14,
    runSpacing: 6,
    children: [
      for (final (f, t) in const [(0.0, 'Prêt'), (0.3, 'Récupère'), (1.0, 'Travaillé')])
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 6, backgroundColor: Recovery.color(f)),
            const SizedBox(width: 6),
            Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
    ],
  );
}

/// Les exercices qui ciblent ce muscle : ceux de Peachy d'abord.
List<Exercise> exercisesFor(List<Exercise> all, Muscle m) {
  int part(Exercise e) => e.worked.where((w) => w.$1 == m).map((w) => w.$2).fold(0, (a, b) => a > b ? a : b);
  final list = [
    for (final e in all)
      if (part(e) >= Muscles.primary) e,
  ];
  int rank(Exercise e) => e.source == ExerciseSource.builtin ? 0 : 1;
  list.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    final p = part(b).compareTo(part(a));
    return p != 0 ? p : a.name.compareTo(b.name);
  });
  return list;
}

/// La fiche d'un muscle : à quoi il sert, comment le travailler, sa
/// récupération et les exercices qui le ciblent.
Future<void> showMuscleSheet(BuildContext context, Muscle m) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Peach.cream,
  builder: (ctx) => _MuscleSheet(muscle: m),
);

class _MuscleSheet extends StatelessWidget {
  const _MuscleSheet({required this.muscle});
  final Muscle muscle;

  Widget _part(String title, String text) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: PeachText.overline()),
        const SizedBox(height: 4),
        Text(text, style: const TextStyle(height: 1.45, fontSize: 15)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final lib = context.watch<ExerciseLibrary>();
    final f = s.fatigue()[muscle] ?? 0;
    final exercises = exercisesFor(lib.all, muscle);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(muscle.label, style: PeachText.display(size: 26)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Recovery.color(f).withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(_status(s, muscle, f), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 96,
                child: BodyMap(
                  view: muscle.view,
                  height: 190,
                  colorOf: (x) => x == muscle ? Peach.accent : Peach.peachPale,
                  selected: muscle,
                ),
              ),
            ],
          ),
          _part('C’est quoi ?', muscle.what),
          _part('À quoi il sert', muscle.role),
          _part('Comment le travailler', muscle.train),
          _part('Le conseil Peachy', muscle.tip),
          _part(
            'Récupération',
            'Compte environ ${muscle.recoveryHours} h avant de le retravailler fort. '
                'Sur le pantin, il repasse au vert quand il est prêt.',
          ),
          if (exercises.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('Exercices qui le ciblent (${exercises.length})', style: PeachText.overline()),
            const SizedBox(height: 4),
            for (final e in exercises.take(12))
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(e.equipment),
                trailing: const Icon(Icons.chevron_right_rounded, color: Peach.muted),
                onTap: () => ExerciseDetailScreen.open(context, e.id),
              ),
          ],
        ],
      ),
    );
  }
}

/// Les muscles travaillés par un exercice : pantin de dos et de face, puis
/// une pastille par muscle qui ouvre sa fiche.
class WorkedMuscles extends StatelessWidget {
  const WorkedMuscles({super.key, required this.exercise});
  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final worked = exercise.worked;
    if (worked.isEmpty) return const SizedBox.shrink();
    final part = {for (final (m, p) in worked) m: p};
    Color colorOf(Muscle m) {
      final p = part[m] ?? 0;
      return p >= Muscles.primary
          ? Peach.accent
          : p > 0
          ? Peach.apricot
          : Peach.peachPale;
    }

    return PeachCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Muscles travaillés', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final v in [BodyView.dos, BodyView.face])
                Expanded(
                  child: BodyMap(view: v, height: 190, colorOf: colorOf, onTap: (m) => showMuscleSheet(context, m)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (m, p) in worked)
                ActionChip(
                  avatar: CircleAvatar(radius: 6, backgroundColor: colorOf(m)),
                  label: Text('${m.label} · ${p >= Muscles.primary ? 'ciblé' : 'aide'}'),
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: Peach.ink),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Peach.line),
                  onPressed: () => showMuscleSheet(context, m),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Aperçu de la récupération (pantin de dos et de face) qui ouvre « Mon corps ».
class RecoveryCard extends StatelessWidget {
  const RecoveryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final fatigue = context.watch<AppState>().fatigue();
    final ready = Muscle.values.where((m) => (fatigue[m] ?? 0) < 0.05 && m.booty).length;
    final booty = Muscle.values.where((m) => m.booty).length;
    return PeachCard(
      onTap: () => BodyScreen.open(context),
      child: Row(
        children: [
          for (final v in [BodyView.dos, BodyView.face])
            SizedBox(
              width: 58,
              child: BodyMap(view: v, height: 128, colorOf: (m) => Recovery.color(fatigue[m] ?? 0)),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mon corps', style: PeachText.display(size: 20)),
                const SizedBox(height: 4),
                Text(
                  ready == booty
                      ? 'Fessiers et jambes prêts : fonce !'
                      : '$ready muscles booty sur $booty prêts. Touche pour voir lesquels récupèrent.',
                  style: const TextStyle(color: Peach.muted, height: 1.35),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Peach.muted),
        ],
      ),
    );
  }
}
