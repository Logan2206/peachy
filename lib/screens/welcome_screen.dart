import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/peach_theme.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';

/// Écran de bienvenue : prénom, objectifs et niveau.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();
  final _goals = <String>{'galber'};
  Level _level = Level.inter;

  static const goalLabels = {
    'galber': 'Une pêche bien galbée',
    'force': 'Prendre de la force',
    'tonus': 'Tonifier',
    'reprise': 'Reprendre le sport',
  };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PeachBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            children: [
              FadeSlideIn(
                child: Column(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Color(0x55FF8FAB), blurRadius: 24, offset: Offset(0, 8))],
                      ),
                      alignment: Alignment.center,
                      child: Jiggle(child: PeachIcon(PeachSvg.peach(), size: 78)),
                    ),
                    const SizedBox(height: 16),
                    Text('Peachy', style: PeachText.logo(size: 44)),
                    const SizedBox(height: 4),
                    Text(
                      'Ton coach booty, ta montre et toi.',
                      style: PeachText.label(size: 16, color: Peach.brick),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text('Comment je t’appelle ?', style: PeachText.display(size: 20)),
              const SizedBox(height: 10),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Ton prénom'),
              ),
              const SizedBox(height: 24),
              Text('Ton objectif', style: PeachText.display(size: 20)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in goalLabels.entries)
                    PeachChip(
                      label: g.value,
                      selected: _goals.contains(g.key),
                      onTap: () => setState(() => _goals.contains(g.key) ? _goals.remove(g.key) : _goals.add(g.key)),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Ton niveau', style: PeachText.display(size: 20)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in Level.values)
                    PeachChip(
                      label: l.label,
                      selected: _level == l,
                      selectedColor: Peach.accent,
                      selectedText: Peach.ink,
                      onTap: () => setState(() => _level = l),
                    ),
                ],
              ),
              const SizedBox(height: 36),
              PeachButton(
                label: 'C’est parti ma pêche',
                shine: true,
                icon: Icons.favorite_rounded,
                onPressed: () => context.read<AppState>().completeOnboarding(
                  firstName: _name.text,
                  goals: _goals.isEmpty ? {'galber'} : _goals,
                  level: _level,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
