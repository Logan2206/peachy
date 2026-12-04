import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';
import 'home_shell.dart';
import 'library_screen.dart';
import 'rewards_screen.dart';
import 'workout_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final name = s.profile.firstName.isEmpty ? 'ma pêche' : s.profile.firstName;
    final date = toBeginningOfSentenceCase(DateFormat('EEEE d MMMM', 'fr_FR').format(s.now));
    final hipPr = s.bestKg('hipthrust');
    final tip = dailyTips[s.now.difference(DateTime(2026)).inDays % dailyTips.length];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        FadeSlideIn(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Peachy', style: PeachText.logo()),
                    const SizedBox(height: 4),
                    Text(date, style: PeachText.label()),
                    const SizedBox(height: 2),
                    Text('Coucou, $name', style: PeachText.display(size: 30)),
                    const SizedBox(height: 2),
                    Text('Prête à faire monter la pêche ?', style: PeachText.label(size: 15, color: Peach.brick)),
                  ],
                ),
              ),
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x55FF8FAB), blurRadius: 18, offset: Offset(0, 6))],
                ),
                alignment: Alignment.center,
                child: Jiggle(child: PeachIcon(PeachSvg.peach(), size: 36)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _WeekCard(state: s),
        const SizedBox(height: 18),
        if (s.active != null)
          _ResumeCard(workout: s.active!)
        else if (s.trainedToday)
          _DoneTodayCard(next: s.nextProgram)
        else
          _TodayCard(program: s.nextProgram, week: s.programWeek),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: StatTile(label: 'Volume booty semaine', value: '${formatThousands(s.weekVolume)} kg'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(label: 'Record hip thrust', value: hipPr == null ? '—' : '${formatKg(hipPr)} kg'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _DarkRow(
          icon: PeachIcon(PeachSvg.flame(Peach.ink)),
          title: s.weekStreak > 0
              ? '${s.weekStreak} semaine${s.weekStreak > 1 ? 's' : ''} d’affilée'
              : 'Trophées & records',
          subtitle: '${s.badges().where((b) => b.unlocked).length} trophées débloqués',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RewardsScreen())),
        ),
        const SizedBox(height: 18),
        PeachCard(
          color: Peach.leafSoft,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LibraryScreen())),
          child: Row(
            children: [
              const Icon(Icons.lightbulb_rounded, color: Peach.leafDark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CONSEIL DU JOUR', style: PeachText.overline(color: Peach.leafDark)),
                    const SizedBox(height: 4),
                    Text(tip, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text(
                      'Voir les conseils et vidéos',
                      style: TextStyle(color: Peach.leafDark, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PeachCard(
          onTap: () => HomeShell.goToTab(context, 4),
          child: Row(
            children: [
              PeachIcon(PeachSvg.watch(s.profile.watchLinked ? Peach.leafDark : Peach.muted), size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Huawei Watch Fit 4', style: TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      s.profile.watchLinked
                          ? 'Connectée via Health Connect${s.profile.lastWatchSync == null ? '' : ' · synchro ${DateFormat('d MMM HH:mm', 'fr_FR').format(s.profile.lastWatchSync!)}'}'
                          : 'Non connectée · touche pour configurer',
                      style: PeachText.label(),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Peach.muted),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final done = state.weekDone();
    final today = state.now.weekday - 1;
    const letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    return PeachCard(
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Ta semaine pêche', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              Text('${state.weekLogs.length} / ${state.profile.weeklyTarget} séances', style: PeachText.label()),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Column(
                  children: [
                    Text(letters[i], style: PeachText.label(size: 12)),
                    const SizedBox(height: 6),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done[i] ? Peach.accent : Colors.white,
                        border: Border.all(color: done[i] || i == today ? Peach.accent : Peach.line, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: done[i] ? const PopIn(child: PeachIcon(PeachSvg.peachMini, size: 20)) : null,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.program, required this.week});
  final ProgramSession program;
  final int week;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: Peach.heroGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [BoxShadow(color: Color(0x40FF8FAB), blurRadius: 28, offset: Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -14,
            top: -10,
            child: Opacity(opacity: 0.9, child: Jiggle(child: PeachIcon(PeachSvg.peach(), size: 120))),
          ),
          const Positioned.fill(child: FloatingHearts()),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BOOTY DU JOUR · SEMAINE $week', style: PeachText.overline()),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 70),
                  child: Text(program.name, style: PeachText.display(size: 24)),
                ),
                const SizedBox(height: 4),
                Text(
                  '${program.exercises.length} exercices · ${program.totalSets} séries · ~${program.minutes} min',
                  style: const TextStyle(color: Peach.inkSoft, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final pe in program.exercises)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xB3FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          context.watch<ExerciseLibrary>().get(pe.exerciseId).name,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                PeachButton(
                  label: 'Go, on fait monter la pêche',
                  icon: Icons.play_arrow_rounded,
                  shine: true,
                  onPressed: () {
                    context.read<AppState>().startProgram(program);
                    WorkoutScreen.open(context);
                  },
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      context.read<AppState>().startFree();
                      WorkoutScreen.open(context);
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Ou une séance libre, hors programme'),
                    style: TextButton.styleFrom(
                      foregroundColor: Peach.ink,
                      textStyle: const TextStyle(fontFamily: 'NunitoSans', fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.workout});
  final ActiveWorkout workout;

  @override
  Widget build(BuildContext context) => _DarkRow(
    icon: const Icon(Icons.play_arrow_rounded, color: Peach.ink),
    title: workout.name,
    subtitle: 'Séance en cours · ${workout.doneSets}/${workout.totalSets} séries',
    trailing: 'Reprendre',
    onTap: () => WorkoutScreen.open(context),
  );
}

class _DoneTodayCard extends StatelessWidget {
  const _DoneTodayCard({required this.next});
  final ProgramSession next;

  @override
  Widget build(BuildContext context) => PeachCard(
    padding: const EdgeInsets.all(18),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: Peach.accent, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, color: Peach.ink),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Séance du jour terminée', style: TextStyle(fontWeight: FontWeight.w800)),
              Text('Prochaine : ${next.name}', style: const TextStyle(color: Peach.muted)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DarkRow extends StatelessWidget {
  const _DarkRow({required this.icon, required this.title, required this.subtitle, required this.onTap, this.trailing});

  final Widget icon;
  final String title;
  final String subtitle;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PeachCard(
    color: Peach.ink,
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: Peach.accent, borderRadius: BorderRadius.circular(14)),
          alignment: Alignment.center,
          child: icon,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Color(0xFFFFC9A8), fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          )
        else
          const Icon(Icons.chevron_right_rounded, color: Colors.white),
      ],
    ),
  );
}
