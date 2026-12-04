import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../state/planner.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';

/// Créer mon programme : objectif, jours, temps, niveau, zones prioritaires,
/// zone fragile. Aperçu des séances avant de l'enregistrer.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlannerScreen()));

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  late PlanInput _input = PlanInput(
    level: context.read<AppState>().profile.level,
    days: context.read<AppState>().profile.weeklyTarget.clamp(2, 5),
  );

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(t, style: PeachText.label()),
  );

  Widget _chips<T>(List<T> values, String Function(T) label, bool Function(T) selected, void Function(T) onTap) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final v in values) PeachChip(label: label(v), selected: selected(v), onTap: () => setState(() => onTap(v))),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<ExerciseLibrary>();
    final sessions = Planner.build(_input, lib.all);
    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Text('Créer mon programme', style: PeachText.display(size: 20)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            _label('Objectif'),
            _chips(PlanGoal.values, (g) => g.label, (g) => _input.goal == g, (g) => _input = _input.copyWith(goal: g)),
            _label('Séances par semaine'),
            _chips([2, 3, 4, 5], (d) => '$d', (d) => _input.days == d, (d) => _input = _input.copyWith(days: d)),
            _label('Durée d’une séance'),
            _chips(
              [30, 45, 60],
              (m) => '$m min',
              (m) => _input.minutes == m,
              (m) => _input = _input.copyWith(minutes: m),
            ),
            _label('Niveau'),
            _chips(Level.values, (l) => l.label, (l) => _input.level == l, (l) => _input = _input.copyWith(level: l)),
            _label('Zones à travailler en priorité'),
            _chips(MuscleGroup.values, (g) => g.label, (g) => _input.focus.contains(g), (g) {
              final f = {..._input.focus};
              f.contains(g) ? f.remove(g) : f.add(g);
              _input = _input.copyWith(focus: f);
            }),
            _label('Zone fragile à ménager'),
            _chips(
              Fragile.values,
              (f) => f.label,
              (f) => _input.fragile == f,
              (f) => _input = _input.copyWith(fragile: f),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: SectionTitle('Aperçu')),
                TextButton.icon(
                  onPressed: () => setState(() => _input = _input.copyWith(seed: _input.seed + 1)),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Autre proposition'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (sessions.isEmpty)
              const EmptyHint('Pas assez d’exercices fessiers ou jambes pour ces choix. Importe ta base ou crée-en.')
            else
              for (final p in sessions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PeachCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 6),
                        for (final e in p.exercises)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Row(
                              children: [
                                Expanded(child: Text(lib.get(e.exerciseId).name)),
                                Text(
                                  e.target,
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: Peach.brick),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 12),
            PeachButton(
              label: 'Utiliser ce programme',
              icon: Icons.check_rounded,
              onPressed: sessions.isEmpty
                  ? null
                  : () async {
                      await context.read<AppState>().saveCustomProgram(
                        sessions,
                        'Mon programme · ${_input.goal.label} · ${_input.days} j/sem',
                      );
                      if (context.mounted) Navigator.of(context).pop();
                    },
            ),
          ],
        ),
      ),
    );
  }
}
