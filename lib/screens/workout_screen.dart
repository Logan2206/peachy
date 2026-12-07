import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/exercise_thumb.dart';
import 'exercise_detail_screen.dart';
import 'exercises_screen.dart';
import 'summary_screen.dart';

/// Séance en cours : charges, reps, coche par série et minuteur de repos.
class WorkoutScreen extends StatelessWidget {
  const WorkoutScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WorkoutScreen()));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final w = s.active;
    if (w == null) {
      return const PeachPage(title: 'Séance', children: [EmptyHint('Aucune séance en cours.')]);
    }
    final pct = w.totalSets == 0 ? 0.0 : w.doneSets / w.totalSets;
    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Peach.ink,
          title: Text(w.name, style: PeachText.display(size: 18)),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'cancel' && await _confirmCancel(context)) {
                  s.cancelWorkout();
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'cancel', child: Text('Abandonner la séance'))],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 140),
          children: [
            Row(
              children: [
                Expanded(
                  child: StatTile(label: 'Séries', value: '${w.doneSets}/${w.totalSets}'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatTile(label: 'Volume', value: '${formatThousands(w.volume)} kg'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: pct),
                duration: const Duration(milliseconds: 500),
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 10,
                  backgroundColor: Peach.peachPale,
                  color: Peach.pink,
                ),
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < w.entries.length; i++) ...[_ExerciseBlock(index: i), const SizedBox(height: 14)],
            OutlinedButton.icon(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExercisesScreen(pickMode: true))),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter un exercice'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: Peach.ink,
                side: const BorderSide(color: Peach.line, width: 2),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontFamily: 'NunitoSans', fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        bottomSheet: _BottomBar(state: s),
      ),
    );
  }

  Future<bool> _confirmCancel(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Abandonner la séance ?'),
          content: const Text('Les séries saisies ne seront pas enregistrées.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Continuer')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Abandonner')),
          ],
        ),
      ) ??
      false;
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final rest = state.restRemaining;
    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (c, a) => SizeTransition(
              sizeFactor: a,
              child: FadeTransition(opacity: a, child: c),
            ),
            child: rest > 0
                ? Container(
                    key: const ValueKey('rest'),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
                    decoration: BoxDecoration(color: Peach.ink, borderRadius: BorderRadius.circular(22)),
                    child: Row(
                      children: [
                        const HeartBeat(child: Icon(Icons.favorite_rounded, color: Peach.pink)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Repos',
                                style: TextStyle(color: Color(0xFFFFC9A8), fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                              Text(
                                '${rest ~/ 60}:${(rest % 60).toString().padLeft(2, '0')}',
                                style: PeachText.display(size: 26, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                        _RestButton(label: '+15 s', onTap: () => state.addRest(15)),
                        const SizedBox(width: 6),
                        _RestButton(label: 'Passer', onTap: state.stopRest, filled: true),
                      ],
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('none')),
          ),
          PeachButton(
            label: 'Terminer la séance',
            icon: Icons.flag_rounded,
            onPressed: state.active!.doneSets == 0
                ? null
                : () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SummaryScreen())),
          ),
        ],
      ),
    );
  }
}

class _RestButton extends StatelessWidget {
  const _RestButton({required this.label, required this.onTap, this.filled = false});
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Material(
    color: filled ? Peach.accent : const Color(0xFF5A3A30),
    shape: const StadiumBorder(),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w800, color: filled ? Peach.ink : Colors.white),
        ),
      ),
    ),
  );
}

class _ExerciseBlock extends StatelessWidget {
  const _ExerciseBlock({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final entry = s.active!.entries[index];
    final ex = context.watch<ExerciseLibrary>().get(entry.exerciseId);
    final targetReps = int.tryParse(entry.target?.split('×').last.trim() ?? '');
    final tip = s.coachFor(ex.id, targetReps: targetReps);
    final machine = s.machineSettings[ex.id];
    var work = 0;
    // La vidéo ne tourne que sur l'exercice en cours, pour ménager le téléphone.
    final current = s.active!.entries.indexWhere((e) => e.sets.any((x) => !x.done));
    return PeachCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => ExerciseDetailScreen.open(context, ex.id),
                child: ExerciseThumb(exercise: ex, size: 56, index: index, play: index == current),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exerciseId: ex.id))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ex.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(
                        [
                          if (entry.target != null) 'Objectif ${entry.target}',
                          tip == null ? 'première fois' : 'dernière fois ${tip.last}',
                        ].join(' · '),
                        style: PeachText.label(size: 12),
                      ),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Options de l’exercice',
                icon: const Icon(Icons.more_vert_rounded, color: Peach.muted),
                onSelected: (v) => switch (v) {
                  'machine' => editMachineSetting(context, ex.id, ex.name),
                  'warmup' => s.addWarmups(index),
                  _ => s.removeExercise(index),
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'machine', child: Text('Réglages de la machine')),
                  if (!entry.sets.any((x) => x.warmup))
                    const PopupMenuItem(value: 'warmup', child: Text('Ajouter l’échauffement')),
                  const PopupMenuItem(value: 'remove', child: Text('Retirer l’exercice')),
                ],
              ),
            ],
          ),
          if (tip != null)
            Container(
              margin: const EdgeInsets.only(top: 6, right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Peach.leafSoft, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Icon(
                    tip.change > 0
                        ? Icons.trending_up_rounded
                        : tip.change < 0
                        ? Icons.trending_down_rounded
                        : Icons.trending_flat_rounded,
                    color: Peach.leafDark,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Coach : ${tip.kg > 0 ? '${formatKg(tip.kg)} kg × ' : ''}${tip.reps}. ${tip.why}',
                      style: const TextStyle(color: Peach.leafDark, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          if (machine != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 8),
              child: InkWell(
                onTap: () => editMachineSetting(context, ex.id, ex.name),
                child: Row(
                  children: [
                    const Icon(Icons.tune_rounded, size: 18, color: Peach.brick),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Réglages : $machine',
                        style: const TextStyle(color: Peach.brick, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                SizedBox(width: 34, child: Text('Série', style: PeachText.label(size: 11))),
                const SizedBox(width: 6),
                SizedBox(width: 62, child: Text('Avant', style: PeachText.label(size: 11))),
                const SizedBox(width: 6),
                Expanded(child: Text('Charge (kg)', style: PeachText.label(size: 11))),
                const SizedBox(width: 8),
                Expanded(child: Text('Reps', style: PeachText.label(size: 11))),
                const SizedBox(width: 56),
              ],
            ),
          ),
          for (var j = 0; j < entry.sets.length; j++)
            _SetRow(
              key: ValueKey('${entry.exerciseId}-$j-${entry.sets.length}'),
              entryIndex: index,
              setIndex: j,
              label: entry.sets[j].warmup ? 'É' : '${++work}${entry.sets[j].type.short}',
            ),
          TextButton.icon(
            onPressed: () => s.addSet(index),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Ajouter une série'),
            style: TextButton.styleFrom(
              foregroundColor: Peach.brick,
              textStyle: const TextStyle(fontFamily: 'NunitoSans', fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatefulWidget {
  const _SetRow({super.key, required this.entryIndex, required this.setIndex, required this.label});
  final int entryIndex;
  final int setIndex;

  /// Numéro de la série de travail suivi de la lettre de son type (« 3D »),
  /// ou « É » pour un échauffement.
  final String label;

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late final TextEditingController _kg;
  late final TextEditingController _reps;

  @override
  void initState() {
    super.initState();
    final set = context.read<AppState>().active!.entries[widget.entryIndex].sets[widget.setIndex];
    _kg = TextEditingController(text: set.kg == 0 ? '' : formatKg(set.kg));
    _reps = TextEditingController(text: '${set.reps}');
  }

  @override
  void dispose() {
    _kg.dispose();
    _reps.dispose();
    super.dispose();
  }

  static Color _typeColor(SetType t) => switch (t) {
    SetType.normale => Peach.ink,
    SetType.echauffement => Peach.muted,
    SetType.degressive => Peach.rose,
    SetType.echec => Peach.brick,
    SetType.reposPause => Peach.leafDark,
    SetType.negative => Peach.peachDark,
  };

  /// Recopie la série de la dernière fois.
  void _copy(AppState s, SetEntry prev) {
    HapticFeedback.selectionClick();
    _kg.text = prev.kg == 0 ? '' : formatKg(prev.kg);
    _reps.text = '${prev.reps}';
    s.updateSet(widget.entryIndex, widget.setIndex, kg: prev.kg, reps: prev.reps);
  }

  Future<void> _pickType(BuildContext context, AppState s, SetEntry set) async {
    final picked = await showModalBottomSheet<SetType>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Type de série', style: PeachText.display(size: 20)),
            ),
            for (final t in SetType.values)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: t == set.type ? Peach.accent : Peach.peachPale,
                  child: Text(
                    t.short.isEmpty ? '${widget.setIndex + 1}' : t.short,
                    style: TextStyle(fontWeight: FontWeight.w800, color: _typeColor(t)),
                  ),
                ),
                title: Text(t.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(t.help),
                trailing: t == set.type ? const Icon(Icons.check_rounded, color: Peach.accent) : null,
                onTap: () => Navigator.of(ctx).pop(t),
              ),
          ],
        ),
      ),
    );
    if (picked != null) s.setType(widget.entryIndex, widget.setIndex, picked);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final set = s.active!.entries[widget.entryIndex].sets[widget.setIndex];
    final record = s.isRecordSet(widget.entryIndex, widget.setIndex);
    final prev = s.previousSet(widget.entryIndex, widget.setIndex);
    return Dismissible(
      key: ValueKey('dismiss-${widget.entryIndex}-${widget.setIndex}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => s.removeSet(widget.entryIndex, widget.setIndex),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete_outline_rounded, color: Peach.brick),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(top: 6, right: 8),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: set.done ? (set.warmup ? Peach.cream : Peach.blush) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: InkWell(
                key: ValueKey('type-${widget.entryIndex}-${widget.setIndex}'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => _pickType(context, s, set),
                child: SizedBox(
                  height: 48,
                  child: Center(
                    child: record
                        ? const PopIn(
                            child: Tooltip(
                              message: 'Nouveau record !',
                              child: Icon(Icons.emoji_events_rounded, color: Peach.accent),
                            ),
                          )
                        : Tooltip(
                            message: set.type == SetType.normale ? 'Série ${widget.label}' : set.type.label,
                            child: Text(
                              widget.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.w800, color: _typeColor(set.type)),
                            ),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 62,
              child: prev == null
                  ? const Text(
                      '–',
                      style: TextStyle(color: Peach.muted, fontWeight: FontWeight.w700),
                    )
                  : InkWell(
                      key: ValueKey('prev-${widget.entryIndex}-${widget.setIndex}'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _copy(s, prev),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          prev.kg > 0 ? '${formatKg(prev.kg)}×${prev.reps}' : '${prev.reps} reps',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Peach.muted, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _NumField(
                controller: _kg,
                decimal: true,
                label: 'Charge série ${widget.setIndex + 1}',
                onChanged: (v) =>
                    s.updateSet(widget.entryIndex, widget.setIndex, kg: double.tryParse(v.replaceAll(',', '.')) ?? 0),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _NumField(
                controller: _reps,
                label: 'Répétitions série ${widget.setIndex + 1}',
                onChanged: (v) => s.updateSet(widget.entryIndex, widget.setIndex, reps: int.tryParse(v) ?? 0),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: set.done
                  ? 'Série ${widget.setIndex + 1} validée, annuler'
                  : 'Valider la série ${widget.setIndex + 1}',
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('check-${widget.entryIndex}-${widget.setIndex}'),
                onTap: () {
                  HapticFeedback.lightImpact();
                  FocusScope.of(context).unfocus();
                  s.toggleSet(widget.entryIndex, widget.setIndex);
                },
                child: AnimatedContainer(
                  key: ValueKey(set.done),
                  duration: const Duration(milliseconds: 200),
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: set.done ? Peach.accent : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: set.done ? Peach.accent : Peach.border, width: 2),
                  ),
                  child: set.done
                      ? const PopIn(child: Icon(Icons.check_rounded, color: Peach.ink))
                      : const Icon(Icons.check_rounded, color: Peach.border),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumField extends StatelessWidget {
  const _NumField({required this.controller, required this.onChanged, required this.label, this.decimal = false});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String label;
  final bool decimal;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    textField: true,
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.,]' : r'[0-9]'))],
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      decoration: InputDecoration(
        isDense: true,
        hintText: '—',
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        fillColor: Peach.cream,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    ),
  );
}

/// Noter les réglages d'une machine (siège, dossier, butée…), gardés pour la prochaine fois.
Future<void> editMachineSetting(BuildContext context, String exerciseId, String name) async {
  final s = context.read<AppState>();
  final c = TextEditingController(text: s.machineSettings[exerciseId] ?? '');
  final res = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text('Réglages · $name'),
      content: TextField(
        controller: c,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Ex. siège 4, dossier 2, butée 3'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
        TextButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Enregistrer')),
      ],
    ),
  );
  if (res != null) await s.setMachineSetting(exerciseId, res);
}
