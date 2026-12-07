import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/health_service.dart';
import '../state/app_state.dart';
import '../theme/peach_theme.dart';
import '../widgets/common.dart';
import '../widgets/peach_icons.dart';

/// Configuration de la Huawei Watch Fit 4.
///
/// La Fit 4 ne fait pas tourner d'app tierce complète et Huawei Health n'écrit
/// pas directement dans Health Connect : on passe par Health Sync pour les
/// données, et par le relais de notifications de Huawei Health pour le poignet.
class WatchScreen extends StatelessWidget {
  const WatchScreen({super.key});

  static final _healthSync = Uri.parse('https://play.google.com/store/apps/details?id=nl.appyhapps.healthsync');

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile;
    return PeachPage(
      title: 'Ma montre',
      children: [
        PeachCard(
          color: Peach.ink,
          child: Row(
            children: [
              PeachIcon(PeachSvg.watch(Peach.accent), size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Huawei Watch Fit 4', style: PeachText.display(size: 20, color: Colors.white)),
                    Text(
                      p.watchLinked
                          ? 'Connectée${p.lastWatchSync == null ? '' : ' · dernière lecture ${DateFormat('d MMM HH:mm', 'fr_FR').format(p.lastWatchSync!)}'}'
                          : 'Pas encore connectée',
                      style: const TextStyle(color: Color(0xFFFFC9A8), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Ce que Peachy récupère'),
        const EmptyHint(
          'Après chaque séance : durée, fréquence cardiaque moyenne et max, calories. '
          'Les séries, reps et charges se notent dans l’app (la montre ne les compte pas). '
          'Les données arrivent après la synchro de la montre, pas en direct.',
        ),
        const SectionTitle('Configuration en 4 étapes'),
        _Step(
          n: 1,
          title: 'Synchronise ta montre',
          body: 'Dans Huawei Health, vérifie que la Watch Fit 4 est appairée. Lance tes séances sur la montre en mode « Musculation ».',
        ),
        _Step(
          n: 2,
          title: 'Installe Health Sync',
          body: 'Huawei Health n’envoie pas ses données à Health Connect tout seul. Dans Health Sync, choisis Huawei Health vers Health Connect et coche Entraînements, Fréquence cardiaque et Calories.',
          action: TextButton(
            onPressed: () => launchUrl(_healthSync, mode: LaunchMode.externalApplication),
            child: const Text('Ouvrir Health Sync sur le Play Store'),
          ),
        ),
        _Step(
          n: 3,
          title: 'Autorise Peachy dans Health Connect',
          body: 'Peachy lit seulement : entraînements, fréquence cardiaque, calories.',
          action: p.watchLinked
              ? TextButton(onPressed: s.unlinkWatch, child: const Text('Déconnecter'))
              : FilledButton(
                  onPressed: () => _connect(context, s),
                  style: FilledButton.styleFrom(backgroundColor: Peach.accent, foregroundColor: Peach.ink),
                  child: const Text('Connecter via Health Connect'),
                ),
        ),
        _Step(
          n: 4,
          title: 'Reçois les rappels au poignet',
          body: 'Dans Huawei Health › Appareils › Watch Fit 4 › Notifications, active Peachy. La fin du repos et les rappels de séance vibreront sur ta montre.',
          action: TextButton(
            onPressed: () async {
              await s.notifications.requestPermission();
              s.startRest(10, exerciseName: 'Test', next: 'Hip thrust · 90 kg × 8');
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Rappel de test dans 10 secondes : regarde ta montre !')));
              }
            },
            child: const Text('Tester un rappel de repos'),
          ),
        ),
      ],
    );
  }

  Future<void> _connect(BuildContext context, AppState s) async {
    final r = await s.linkWatch();
    if (!context.mounted) return;
    final msg = switch (r) {
      WatchLinkResult.connected => 'Montre connectée, bravo ma pêche !',
      WatchLinkResult.denied => 'Autorisation refusée. Tu peux réessayer quand tu veux.',
      WatchLinkResult.healthConnectMissing => 'Health Connect n’est pas disponible sur ce téléphone.',
      WatchLinkResult.unsupported => 'Health Connect n’est pas pris en charge ici.',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    if (r == WatchLinkResult.healthConnectMissing) await s.health.openHealthConnectInstall();
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.body, this.action});
  final int n;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => PeachCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Peach.accent, shape: BoxShape.circle),
          child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Text(body, style: const TextStyle(color: Peach.muted, height: 1.4)),
              if (action != null) ...[const SizedBox(height: 8), action!],
            ],
          ),
        ),
      ],
    ),
  );
}
