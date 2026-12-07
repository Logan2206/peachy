import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/starting_loads.dart';
import '../state/app_state.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';
import 'content_screen.dart';
import 'watch_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(gradient: Peach.heroGradient, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Jiggle(child: PeachIcon(PeachSvg.peach(), size: 60)),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: InkWell(
            onTap: () => _editName(context, s),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(p.firstName.isEmpty ? '[Prénom]' : p.firstName, style: PeachText.display(size: 26)),
                const SizedBox(width: 6),
                const Icon(Icons.edit_rounded, size: 18, color: Peach.muted),
              ],
            ),
          ),
        ),
        Center(
          child: Text(
            '${p.level.label} · ${s.logs.length} séances · ${formatThousands(s.totalVolume)} kg soulevés',
            style: PeachText.label(),
          ),
        ),
        const SizedBox(height: 20),
        PeachCard(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WatchScreen())),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: p.watchLinked ? Peach.leafSoft : Peach.peachPale,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: PeachIcon(PeachSvg.watch(p.watchLinked ? Peach.leafDark : Peach.brick), size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Huawei Watch Fit 4', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(
                      p.watchLinked ? 'Connectée via Health Connect' : 'Non connectée · configurer',
                      style: PeachText.label(),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Peach.muted),
            ],
          ),
        ),
        if (!s.hasStartingLoads) ...[
          const SizedBox(height: 16),
          PeachCard(
            color: Peach.butter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tes charges de départ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  'Tes ${StartingLoads.all.length} machines (jambes et fessiers, abdos, dos et bras) avec tes charges '
                  'du 7 décembre. Le coach et la colonne « Avant » partiront de là.',
                  style: const TextStyle(color: Peach.muted, height: 1.4),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () async {
                    await s.addStartingLoads();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Charges ajoutées : retrouve tes machines dans « Tes habituels ».'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.download_done_rounded),
                  label: const Text('Ajouter mes charges'),
                  style: FilledButton.styleFrom(backgroundColor: Peach.accent, foregroundColor: Peach.ink),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        PeachCard(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContentScreen())),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: Peach.peachPale, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.video_library_rounded, color: Peach.brick),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ma base d’exercices', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(
                      'Jeton GitHub, vidéos, import',
                      style: TextStyle(color: Peach.muted, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Peach.muted),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PeachCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Rappels de séance', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ),
                  Switch(
                    value: p.remindersOn,
                    activeThumbColor: Colors.white,
                    activeTrackColor: Peach.accent,
                    onChanged: (v) => s.setReminders(on: v),
                  ),
                ],
              ),
              const Text('Sur le téléphone et sur ta montre.', style: TextStyle(color: Peach.muted)),
              if (p.remindersOn) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var d = 1; d <= 7; d++)
                      _DayToggle(
                        label: _days[d - 1],
                        on: p.reminderDays.contains(d),
                        onTap: () {
                          final days = {...p.reminderDays};
                          days.contains(d) ? days.remove(d) : days.add(d);
                          s.setReminders(days: days);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(hour: p.reminderHour, minute: p.reminderMinute),
                    );
                    if (t != null) await s.setReminders(hour: t.hour, minute: t.minute);
                  },
                  icon: const Icon(Icons.schedule_rounded),
                  label: Text(
                    'À ${p.reminderHour.toString().padLeft(2, '0')}:${p.reminderMinute.toString().padLeft(2, '0')}',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Peach.brick,
                    textStyle: const TextStyle(fontFamily: 'NunitoSans', fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        PeachCard(
          child: Column(
            children: [
              _Stepper(
                label: 'Objectif par semaine',
                value: '${p.weeklyTarget} séances',
                onMinus: p.weeklyTarget > 1 ? () => s.updateProfile((x) => x.weeklyTarget--) : null,
                onPlus: p.weeklyTarget < 7 ? () => s.updateProfile((x) => x.weeklyTarget++) : null,
              ),
              const Divider(color: Peach.lineSoft),
              _Stepper(
                label: 'Temps de repos',
                value: '${p.restSeconds ~/ 60}:${(p.restSeconds % 60).toString().padLeft(2, '0')}',
                onMinus: p.restSeconds > 30 ? () => s.updateProfile((x) => x.restSeconds -= 15) : null,
                onPlus: p.restSeconds < 300 ? () => s.updateProfile((x) => x.restSeconds += 15) : null,
              ),
              const Divider(color: Peach.lineSoft),
              Row(
                children: [
                  const Expanded(
                    child: Text('Séries d’échauffement', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Switch(
                    value: p.warmups,
                    activeThumbColor: Colors.white,
                    activeTrackColor: Peach.accent,
                    onChanged: (v) => s.updateProfile((x) => x.warmups = v),
                  ),
                ],
              ),
              const Divider(color: Peach.lineSoft),
              Row(
                children: [
                  const Expanded(
                    child: Text('Niveau', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  DropdownButton<Level>(
                    value: p.level,
                    underline: const SizedBox.shrink(),
                    items: [for (final l in Level.values) DropdownMenuItem(value: l, child: Text(l.label))],
                    onChanged: (l) => s.updateProfile((x) => x.level = l!),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text('Peachy · version 1.0', style: PeachText.label(size: 12))),
      ],
    );
  }

  Future<void> _editName(BuildContext context, AppState s) async {
    final c = TextEditingController(text: s.profile.firstName);
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Ton prénom'),
        content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('OK')),
        ],
      ),
    );
    if (name != null) await s.updateProfile((p) => p.firstName = name);
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? Peach.accent : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: on ? Peach.accent : Peach.line, width: 2),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, this.onMinus, this.onPlus});
  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      IconButton(onPressed: onMinus, tooltip: 'Moins', icon: const Icon(Icons.remove_circle_outline_rounded)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      IconButton(onPressed: onPlus, tooltip: 'Plus', icon: const Icon(Icons.add_circle_outline_rounded)),
    ],
  );
}
