import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import 'body_screen.dart';
import 'rewards_screen.dart';

enum _Seg { charges, journal, body }

/// Progrès : charges, journal + calendrier, mensurations.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  _Seg _seg = _Seg.charges;
  String _chartEx = 'hipthrust';
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Row(
          children: [
            Expanded(child: Text('Progrès', style: PeachText.display(size: 30))),
            IconButton.filledTonal(
              tooltip: 'Trophées',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RewardsScreen())),
              icon: const Icon(Icons.emoji_events_rounded, color: Peach.brick),
              style: IconButton.styleFrom(backgroundColor: Peach.peachPale),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const RecoveryCard(),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Peach.peachPale, borderRadius: BorderRadius.circular(999)),
          child: Row(
            children: [
              for (final (seg, label) in [(_Seg.charges, 'Charges'), (_Seg.journal, 'Journal'), (_Seg.body, 'Corps')])
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _seg = seg),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _seg == seg ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(fontWeight: FontWeight.w800, color: _seg == seg ? Peach.ink : Peach.muted),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...switch (_seg) {
          _Seg.charges => _charges(s),
          _Seg.journal => _journal(s),
          _Seg.body => _body(s),
        },
      ],
    );
  }

  List<Widget> _charges(AppState s) {
    final trained = <String>{
      for (final l in s.logs.reversed)
        for (final e in l.entries)
          if (e.bestKg > 0) e.exerciseId,
    }.toList();
    if (trained.isNotEmpty && !trained.contains(_chartEx)) _chartEx = trained.first;
    final h = s.history(_chartEx);
    final last8 = h.length > 8 ? h.sublist(h.length - 8) : h;
    final best = s.bestKg(_chartEx);
    // 1RM estimé (Epley) sur la meilleure série enregistrée.
    double oneRm = 0;
    for (final l in s.logs) {
      for (final e in l.entries.where((e) => e.exerciseId == _chartEx)) {
        for (final set in e.workSets) {
          final est = set.kg * (1 + set.reps / 30);
          if (est > oneRm) oneRm = est;
        }
      }
    }
    final zones = s.setsByZone(s.weekLogs.expand((l) => l.entries));
    final maxSets = zones.values.fold(0, (a, b) => b > a ? b : a).clamp(12, 999);
    return [
      PeachCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Séries par zone cette semaine', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 2),
            const Text(
              'Repère : 10 à 20 séries par semaine pour faire pousser un muscle.',
              style: TextStyle(color: Peach.muted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            if (zones.isEmpty)
              const Text('Pas encore de série cette semaine.', style: TextStyle(fontWeight: FontWeight.w700))
            else
              for (final z in zones.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 120,
                        child: Text(z.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: z.value / maxSets,
                            minHeight: 10,
                            backgroundColor: Peach.peachPale,
                            color: z.value >= 10 ? Peach.leafDark : Peach.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${z.value}',
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final id in trained) ...[
              PeachChip(
                label: context.watch<ExerciseLibrary>().get(id).name,
                selected: _chartEx == id,
                onTap: () => setState(() => _chartEx = id),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (h.isEmpty)
        const EmptyHint('Pas encore de séance avec cet exercice. Tes charges s’afficheront ici.')
      else ...[
        PeachCard(
          child: PeachBarChart(
            key: ValueKey(_chartEx),
            values: last8.map((x) => x.kg).toList(),
            labels: last8.map((x) => DateFormat('d/M').format(x.date)).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatTile(label: 'Record', value: '${formatKg(best!)} kg'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                label: 'Progrès',
                value: '${h.last.kg - h.first.kg >= 0 ? '+' : ''}${formatKg(h.last.kg - h.first.kg)} kg',
                sub: 'en ${h.length} séance${h.length > 1 ? 's' : ''}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StatTile(label: '1RM estimé', value: '≈ ${oneRm.round()} kg', sub: 'formule d’Epley, meilleure série'),
      ],
    ];
  }

  List<Widget> _journal(AppState s) {
    final days = s.trainedDaysIn(_month.year, _month.month);
    final first = DateTime(_month.year, _month.month);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = first.weekday - 1;
    final monthLogs = s.logs.where((l) => l.start.year == _month.year && l.start.month == _month.month).toList();
    return [
      PeachCard(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Mois précédent',
                  onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    toBeginningOfSentenceCase(DateFormat('MMMM yyyy', 'fr_FR').format(_month)),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                IconButton(
                  tooltip: 'Mois suivant',
                  onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [
                for (final l in ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                  Center(child: Text(l, style: PeachText.label(size: 12))),
                for (var i = 0; i < offset; i++) const SizedBox.shrink(),
                for (var d = 1; d <= daysInMonth; d++)
                  Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: days.contains(d) ? Peach.accent : Peach.cream,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$d',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: days.contains(d) ? Peach.ink : Peach.muted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${days.length} séance${days.length > 1 ? 's' : ''} ce mois-ci', style: PeachText.label()),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (monthLogs.isEmpty) const EmptyHint('Aucune séance ce mois-ci.'),
      for (final l in monthLogs) ...[
        PeachCard(
          onTap: () => _showLog(context, l),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      toBeginningOfSentenceCase(DateFormat('EEE d MMM', 'fr_FR').format(l.start)),
                      style: PeachText.label(size: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        '${formatThousands(l.volume)} kg',
                        '${l.watch?.minutes ?? l.duration.inMinutes} min',
                        if (l.watch?.avgHr != null) '${l.watch!.avgHr} bpm moy.',
                        if (l.mood != null) l.mood!.label,
                      ].join(' · '),
                      style: const TextStyle(color: Peach.brick, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Peach.muted),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  void _showLog(BuildContext context, WorkoutLog l) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (c, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(20),
          children: [
            Text(l.name, style: PeachText.display(size: 22)),
            Text(DateFormat('EEEE d MMMM · HH:mm', 'fr_FR').format(l.start), style: PeachText.label()),
            const SizedBox(height: 14),
            for (final e in l.entries) ...[
              Text(
                context.read<ExerciseLibrary>().get(e.exerciseId).name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                e.sets.map((x) => '${formatKg(x.kg)} kg × ${x.reps}').join('  ·  '),
                style: const TextStyle(color: Peach.muted),
              ),
              const SizedBox(height: 10),
            ],
            if (l.watch != null)
              Text(
                'Montre : ${l.watch!.minutes ?? '—'} min · FC ${l.watch!.avgHr ?? '—'} bpm (max ${l.watch!.maxHr ?? '—'}) · ${l.watch!.kcal ?? '—'} kcal',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () async {
                await context.read<AppState>().deleteLog(l);
                if (c.mounted) Navigator.pop(c);
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Supprimer cette séance'),
              style: TextButton.styleFrom(foregroundColor: Peach.brick),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(AppState s) {
    final m = s.measures;
    final first = m.isEmpty ? null : m.first;
    final last = m.isEmpty ? null : m.last;
    String delta(double? Function(Measurement) f, String unit) {
      if (first == null || last == null || identical(first, last)) return '';
      final a = f(first), b = f(last);
      if (a == null || b == null) return '';
      final d = b - a;
      return '${d >= 0 ? '+' : '−'}${formatKg(d.abs())} $unit depuis ${DateFormat('MMM', 'fr_FR').format(first.date)}';
    }

    final rows = [
      ('Tour de hanches', last?.hips, 'cm', delta((x) => x.hips, 'cm')),
      ('Tour de taille', last?.waist, 'cm', delta((x) => x.waist, 'cm')),
      ('Tour de cuisse', last?.thigh, 'cm', delta((x) => x.thigh, 'cm')),
      ('Poids', last?.weight, 'kg', delta((x) => x.weight, 'kg')),
    ];
    return [
      PeachCard(
        child: Column(
          children: [
            for (final (i, r) in rows.indexed)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: Peach.lineSoft)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                          if (r.$4.isNotEmpty) Text(r.$4, style: PeachText.label(size: 12, color: Peach.brick)),
                        ],
                      ),
                    ),
                    Text(r.$2 == null ? '—' : '${formatKg(r.$2!)} ${r.$3}', style: PeachText.display(size: 18)),
                  ],
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      PeachButton(label: 'Ajouter mes mesures', icon: Icons.straighten_rounded, onPressed: () => _addMeasure(context)),
      const SizedBox(height: 16),
      const SectionTitle('Photos avant / après'),
      const SizedBox(height: 10),
      const Row(
        children: [
          Expanded(child: MediaPlaceholder(label: '[Photo avant]', height: 160)),
          SizedBox(width: 12),
          Expanded(
            child: MediaPlaceholder(label: '[Photo après]', height: 160, color: Peach.blush),
          ),
        ],
      ),
    ];
  }

  void _addMeasure(BuildContext context) {
    final hips = TextEditingController(), waist = TextEditingController();
    final thigh = TextEditingController(), weight = TextEditingController();
    double? p(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.'));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mes mesures du jour', style: PeachText.display(size: 22)),
            const SizedBox(height: 14),
            for (final (label, ctrl) in [
              ('Tour de hanches (cm)', hips),
              ('Tour de taille (cm)', waist),
              ('Tour de cuisse (cm)', thigh),
              ('Poids (kg)', weight),
            ]) ...[
              TextField(
                controller: ctrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                decoration: InputDecoration(labelText: label),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 8),
            PeachButton(
              label: 'Enregistrer',
              onPressed: () {
                context.read<AppState>().addMeasurement(
                  Measurement(date: DateTime.now(), hips: p(hips), waist: p(waist), thigh: p(thigh), weight: p(weight)),
                );
                Navigator.pop(c);
              },
            ),
          ],
        ),
      ),
    );
  }
}
