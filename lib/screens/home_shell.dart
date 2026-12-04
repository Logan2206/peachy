import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/peach_theme.dart';
import '../widgets/peach_icons.dart';
import 'exercises_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'programs_screen.dart';
import 'progress_screen.dart';
import 'workout_screen.dart';

/// Les 5 onglets de l'app + la barre du bas aux icônes custom.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static void goToTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_HomeShellState>()?.setTab(index);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  void setTab(int i) => setState(() => _tab = i);

  static const _labels = ['Accueil', 'Programmes', 'Exercices', 'Progrès', 'Profil'];
  static final _icons = <String Function(Color)>[
    PeachSvg.tabHome,
    PeachSvg.tabPrograms,
    PeachSvg.tabExercises,
    PeachSvg.tabProgress,
    PeachSvg.tabProfile,
  ];

  @override
  Widget build(BuildContext context) {
    final active = context.select<AppState, ActiveWorkout?>((s) => s.active);
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: Peach.background),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: const [HomeScreen(), ProgramsScreen(), ExercisesScreen(), ProgressScreen(), ProfileScreen()],
          ),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active != null && _tab != 0) _ResumeBar(workout: active),
            _TabBar(current: _tab, onTap: setTab, labels: _labels, icons: _icons),
          ],
        ),
      ),
    );
  }
}

class _ResumeBar extends StatelessWidget {
  const _ResumeBar({required this.workout});
  final ActiveWorkout workout;

  @override
  Widget build(BuildContext context) => Material(
    color: Peach.ink,
    child: InkWell(
      onTap: () => WorkoutScreen.open(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.fitness_center_rounded, color: Peach.apricot, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${workout.name} · ${workout.doneSets}/${workout.totalSets} séries',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Text(
              'Reprendre',
              style: TextStyle(color: Peach.apricot, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.current, required this.onTap, required this.labels, required this.icons});

  final int current;
  final ValueChanged<int> onTap;
  final List<String> labels;
  final List<String Function(Color)> icons;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      boxShadow: [BoxShadow(color: Color(0x22FF8FAB), blurRadius: 18, offset: Offset(0, -4))],
    ),
    child: SafeArea(
      top: false,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == current,
                button: true,
                label: labels[i],
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: SizedBox(
                    height: 62,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedScale(
                          scale: i == current ? 1.15 : 1,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutBack,
                          child: PeachIcon(icons[i](i == current ? Peach.accent : Peach.tabIdle)),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: i == current ? Peach.accent : Peach.tabIdle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
