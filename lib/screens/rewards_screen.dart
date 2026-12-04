import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';

/// Trophées et records perso.
class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final badges = s.badges();
    final prs = s.personalRecords();
    return PeachPage(
      title: 'Trophées & records',
      children: [
        PeachCard(
          color: Peach.ink,
          child: Row(
            children: [
              HeartBeat(child: PeachIcon(PeachSvg.flame(Peach.accent), size: 40)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.weekStreak} semaine${s.weekStreak > 1 ? 's' : ''} d’affilée',
                      style: PeachText.display(size: 22, color: Colors.white),
                    ),
                    Text(
                      'Objectif : ${s.profile.weeklyTarget} séances par semaine',
                      style: const TextStyle(color: Color(0xFFFFC9A8), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Mes trophées'),
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, b) in badges.indexed)
                SizedBox(
                  width: (box.maxWidth - 20) / 3,
                  child: FadeSlideIn(
                    delay: Duration(milliseconds: 60 * i),
                    child: Container(
                      height: 136,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: b.unlocked ? Peach.sand : Peach.locked,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Opacity(
                            opacity: b.unlocked ? 1 : 0.35,
                            child: b.unlocked
                                ? Jiggle(child: PeachIcon(PeachSvg.peach(), size: 38))
                                : PeachIcon(PeachSvg.peach(body: const Color(0xFFC9B5AA)), size: 38),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            b.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                          Text(
                            b.subtitle,
                            textAlign: TextAlign.center,
                            style: PeachText.label(size: 11, color: b.unlocked ? Peach.brick : Peach.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SectionTitle('Records perso'),
        if (prs.isEmpty)
          const EmptyHint('Tes records apparaîtront ici après ta première séance.')
        else
          PeachCard(
            child: Column(
              children: [
                for (final (i, r) in prs.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: i == prs.length - 1 ? null : const Border(bottom: BorderSide(color: Peach.lineSoft)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.watch<ExerciseLibrary>().get(r.exerciseId).name,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              Text(DateFormat('d MMM yyyy', 'fr_FR').format(r.date), style: PeachText.label(size: 12)),
                            ],
                          ),
                        ),
                        Text('${formatKg(r.kg)} kg', style: PeachText.display(size: 18)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
