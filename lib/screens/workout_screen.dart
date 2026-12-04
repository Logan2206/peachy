import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../state/exercise_library.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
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
    final last = s.lastKg(ex.id);
    return PeachCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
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
                          last == null ? 'première fois' : 'dernière fois ${formatKg(last)} kg',
                        ].join(' · '),
                        style: PeachText.label(size: 12),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Retirer l’exercice',
                onPressed: () => s.removeExercise(index),
                icon: const Icon(Icons.close_rounded, color: Peach.muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                SizedBox(width: 34, child: Text('Série', style: PeachText.label(size: 11))),
                const SizedBox(width: 8),
                Expanded(child: Text('Charge (kg)', style: PeachText.label(size: 11))),
                const SizedBox(width: 8),
                Expanded(child: Text('Reps', style: PeachText.label(size: 11))),
                const SizedBox(width: 56),
              ],
            ),
          ),
          for (var j = 0; j < entry.sets.length; j++)
            _SetRow(key: ValueKey('${entry.exerciseId}-$j-${entry.sets.length}'), entryIndex: index, setIndex: j),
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
  const _SetRow({super.key, required this.entryIndex, required this.setIndex});
  final int entryIndex;
  final int setIndex;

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

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final set = s.active!.entries[widget.entryIndex].sets[widget.setIndex];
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
          color: set.done ? Peach.blush : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                '${widget.setIndex + 1}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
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
