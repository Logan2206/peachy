import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'planner_screen.dart';
import 'workout_screen.dart';

class ProgramsScreen extends StatelessWidget {
  const ProgramsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final next = s.nextProgram;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text('Programmes', style: PeachText.display(size: 30)),
        const SizedBox(height: 4),
        Text(
          s.customProgram == null
              ? '${s.programLabel} · semaine ${s.programWeek.clamp(1, 8)}'
              : '${s.programLabel} · semaine ${s.programWeek}',
          style: PeachText.label(size: 15, color: Peach.brick),
        ),
        const SizedBox(height: 18),
        PeachCard(
          color: Peach.blush,
          onTap: () => PlannerScreen.open(context),
          child: Row(
            children: [
              const Icon(Icons.auto_fix_high_rounded, color: Peach.pink, size: 30),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Créer mon programme', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(
                      'Objectif, jours, durée, zones et zone fragile',
                      style: TextStyle(color: Peach.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Peach.muted),
            ],
          ),
        ),
        if (s.customProgram != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => s.clearCustomProgram(),
              child: const Text('Revenir au programme Booty Builder'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (s.customProgram == null)
          PeachCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Progression du programme', style: PeachText.label()),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: (s.logs.where((l) => l.programId != null).length / 24).clamp(0, 1)),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 12,
                      backgroundColor: Peach.peachPale,
                      color: Peach.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${s.logs.where((l) => l.programId != null).length} / 24 séances',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        for (final (i, p) in s.activePrograms.indexed) ...[
          FadeSlideIn(
            delay: Duration(milliseconds: 80 * i),
            child: PeachCard(
              onTap: () => _start(context, p),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.id == next.id ? Peach.accent : Peach.peachPale,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      p.letter,
                      style: PeachText.display(size: 22, color: p.id == next.id ? Peach.ink : Peach.brick),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(
                          p.exercises.map((e) => context.watch<ExerciseLibrary>().get(e.exerciseId).name).join(', '),
                          style: const TextStyle(color: Peach.muted, fontSize: 13),
                        ),
                        if (p.id == next.id) ...[
                          const SizedBox(height: 4),
                          Text('À faire ensuite', style: PeachText.label(size: 12, color: Peach.brick)),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.play_circle_fill_rounded, color: Peach.accent, size: 34),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () {
            context.read<AppState>().startFree();
            HomeShell.goToTab(context, 2);
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('Séance libre (choisir les exercices)'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            foregroundColor: Peach.ink,
            side: const BorderSide(color: Peach.line, width: 2),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontFamily: 'NunitoSans', fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  void _start(BuildContext context, p) {
    final s = context.read<AppState>();
    if (s.active == null) s.startProgram(p);
    WorkoutScreen.open(context);
  }
}
