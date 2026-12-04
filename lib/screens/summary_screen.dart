import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';

/// Bilan de séance : volume, records, données montre, ressenti. Il pleut des pêches.
class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  Mood? _mood;
  WorkoutLog? _saved;
  bool _saving = false;
  late final ActiveWorkout? _workout = context.read<AppState>().active;
  late final _records = context.read<AppState>().sessionRecords();

  Future<void> _save() async {
    setState(() => _saving = true);
    final log = await context.read<AppState>().finishWorkout(mood: _mood);
    if (!mounted) return;
    setState(() {
      _saved = log;
      _saving = false;
    });
  }

  Future<void> _retryWatch() async {
    final ok = await context.read<AppState>().refreshWatchData(_saved!);
    if (!mounted) return;
    setState(() {});
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pas encore de données. Synchronise la montre dans Huawei Health puis réessaie.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final w = _workout;
    if (w == null && _saved == null) {
      return const PeachPage(title: 'Bilan', children: [EmptyHint('Aucune séance à enregistrer.')]);
    }
    final volume = _saved?.volume ?? w!.volume;
    final sets = _saved?.doneSets ?? w!.doneSets;
    final minutes = (_saved?.duration ?? s.now.difference(w!.start)).inMinutes;
    final watch = _saved?.watch;

    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            const Positioned.fill(child: PeachRain()),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                children: [
                  Center(child: Jiggle(child: PeachIcon(PeachSvg.peach(), size: 96))),
                  const SizedBox(height: 10),
                  Text('Bravo ma pêche !', textAlign: TextAlign.center, style: PeachText.display(size: 32)),
                  const SizedBox(height: 4),
                  Text(
                    _saved?.name ?? w!.name,
                    textAlign: TextAlign.center,
                    style: PeachText.label(size: 15, color: Peach.brick),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(label: 'Volume', value: '${formatThousands(volume)} kg'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(label: 'Séries', value: '$sets'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(label: 'Durée', value: '$minutes min'),
                      ),
                    ],
                  ),
                  if (s.setsByZone(_saved?.entries ?? w!.entries) case final zones when zones.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    PeachCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Muscles travaillés', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final z in zones.entries)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Peach.blush,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${z.key} · ${z.value} série${z.value > 1 ? 's' : ''}',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_records.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    PeachCard(
                      color: Peach.butter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PeachIcon(PeachSvg.trophy(Peach.brick)),
                              const SizedBox(width: 8),
                              const Text(
                                'Nouveaux records',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (final r in _records)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${context.read<ExerciseLibrary>().get(r.exerciseId).name} : ${formatKg(r.kg)} kg (avant ${formatKg(r.previous)} kg)',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  PeachCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            PeachIcon(PeachSvg.watch(Peach.ink)),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Huawei Watch Fit 4',
                                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _WatchStat('Durée', watch?.minutes == null ? '—' : '${watch!.minutes} min'),
                            _WatchStat('FC moy.', watch?.avgHr == null ? '—' : '${watch!.avgHr} bpm'),
                            _WatchStat('Calories', watch?.kcal == null ? '—' : '${watch!.kcal} kcal'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          !s.profile.watchLinked
                              ? 'Connecte ta montre dans Profil pour ajouter durée, FC et calories.'
                              : _saved == null
                              ? 'Les données de la montre sont importées depuis Health Connect à l’enregistrement.'
                              : watch == null
                              ? 'Pas encore reçues : la montre synchronise en différé.'
                              : 'Importé depuis Health Connect${watch.source == null ? '' : ' (${watch.source})'}.',
                          style: const TextStyle(color: Peach.muted, fontSize: 13),
                        ),
                        if (_saved != null && watch == null && s.profile.watchLinked)
                          TextButton(onPressed: _retryWatch, child: const Text('Réessayer l’import')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionTitle('Ton ressenti'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final m in Mood.values)
                        PeachChip(
                          label: m.label,
                          selected: (_saved?.mood ?? _mood) == m,
                          onTap: () {
                            setState(() => _mood = m);
                            if (_saved != null) s.setMood(_saved!, m);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  if (_saved == null)
                    PeachButton(
                      label: _saving ? 'Enregistrement…' : 'Enregistrer ma séance',
                      icon: Icons.favorite_rounded,
                      shine: true,
                      onPressed: _saving ? null : _save,
                    )
                  else
                    PeachButton(
                      label: 'Retour à l’accueil',
                      icon: Icons.home_rounded,
                      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WatchStat extends StatelessWidget {
  const _WatchStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: PeachText.label(size: 12)),
        Text(value, style: PeachText.display(size: 18)),
      ],
    ),
  );
}
